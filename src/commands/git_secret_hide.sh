#!/usr/bin/env bash

# shellcheck disable=SC2016
AWK_FSDB_UPDATE_HASH='
# Records whose name has a ":", which older versions of add accepted,
# are copied unchanged (#1491). A hash is empty or 64 hex digits.
BEGIN { FS=":"; OFS=":"; }
{
  if ( key == $1 && ( NF == 1 || ( NF == 2 && ( $2 == "" || ( length($2) == 64 && $2 ~ /^[0-9a-f]+$/ ) ) ) ) )
  {
    print key,hash;
  }
  else
  {
    print;
  }
}
'


function _get_file_hash {
  local input_path="$1" # Required

  $SECRETS_CHECKSUM_COMMAND "$input_path" | gawk '{print $1}'
}

function _fsdb_update_hash {
  local key="$1"
  local hash="$2"
  local fsdb          # path_mappings

  fsdb=$(_get_secrets_dir_paths_mapping)

  _gawk_inplace -v "key=$key" -v "hash=$hash" "$AWK_FSDB_UPDATE_HASH" "$fsdb"
}


# Stage on the destination filesystem so mv replaces the ciphertext atomically.
# The subshell keeps this cleanup separate from the mapping file's EXIT trap.
_encrypt_and_replace() (
  local input="$1" output="$2" preserve_mode="$3"
  shift 3
  local perms
  # Bash 3.2 can unset function locals before the EXIT trap on failure.
  stage=$(mktemp -d "${output%/*}/.git-secret-hide.XXXXXX") || exit 1
  trap 'rm -f "${stage:?}/ciphertext"; rmdir "$stage"' EXIT

  $SECRETS_GPG_COMMAND "$@" -o "$stage/ciphertext" "$input" || exit $?
  [[ -f "$stage/ciphertext" && -s "$stage/ciphertext" ]] || exit 1
  if [[ "$preserve_mode" == 1 ]]; then
    perms=$($SECRETS_OCTAL_PERMS_COMMAND "$input") || exit 1
    chmod "$perms" "$stage/ciphertext" || exit 1
  fi
  # mv would otherwise put the file inside a directory and report success.
  [[ ! -d "$output" ]] || exit 1
  mv -f "$stage/ciphertext" "$output"
)


function hide {
  local clean=0
  local preserve=0
  local delete=0
  local update_only_modified=0
  local force_continue=0

  OPTIND=1

  while getopts 'cFPdmvh' opt; do
    case "$opt" in
      c) clean=1;;

      F) force_continue=1;;

      P) preserve=1;;

      d) delete=1;;

      m) update_only_modified=1;;

      v) _SECRETS_VERBOSE=1;;

      h) _show_manual_for 'hide';;

      *) _invalid_option_for 'hide';;
    esac
  done

  shift $((OPTIND-1))
  [[ "$1" = '--' ]] && shift

  if [[ $# -ne 0 ]]; then
    _abort "hide does not understand params: $*"
  fi

  # We need user to continue:
  _user_required

  # Encrypting files:

  local path_mappings
  path_mappings=$(_get_secrets_dir_paths_mapping)
  local num_mappings
  num_mappings=$(gawk 'END{print NR}' "$path_mappings")

  # make sure all the unencrypted files needed are present
  local to_hide=()
  while IFS= read -r record; do
    to_hide+=("$record")  # add record to array
  done < "$path_mappings"

  local recipients
  recipients=$(_get_recipients)

  local secrets_dir_keys
  secrets_dir_keys=$(_get_secrets_dir_keys)

  local counter=0
  local to_delete=()
  for record in "${to_hide[@]}"; do
    local filename
    local fsdb_file_hash
    local encrypted_filename
    filename=$(_get_record_filename "$record")
    fsdb_file_hash=$(_get_record_hash "$record")
    encrypted_filename=$(_get_encrypted_filename "$filename")

    local input_path
    local output_path
    input_path=$(_prepend_root_path "$filename")
    output_path=$(_prepend_root_path "$encrypted_filename")

    # Checking that file is valid:
    if [[ ! -e "$input_path" ]] && [[ ! -L "$input_path" ]]; then
      # this catches the case where some decrypted files don't exist
      _warn_or_abort "file not found: $input_path" "1" "$force_continue"
    elif ! _is_regular_file_in_repo "$input_path" || [[ -L "$output_path" ]]; then
      _warn_or_abort "not a regular file inside the repo: $filename" "1" "$force_continue"
    else
      file_hash=$(_get_file_hash "$input_path")

      # encrypt file only if required
      if [[ "$clean" -eq 1 || "$update_only_modified" -eq 0 ]] ||
         [[ ! -f "$output_path" || ! -s "$output_path" ]] ||
         [[ "$fsdb_file_hash" != "$file_hash" ]]; then

        # we no longer use --no-permission-warning here, for #811
        local args=( --homedir "$secrets_dir_keys" --use-agent --yes '--trust-model=always' --encrypt )

        # SECRETS_GPG_ARMOR is expected to be empty, '0' or '1'.
        # Empty or '0' means 'off', any other value means 'on'.
        # Compared as a string, so the value is never evaluated as arithmetic.
        # See: https://github.com/sobolevn/git-secret/pull/661
        # shellcheck disable=SC2153
        if [[ -n "$SECRETS_GPG_ARMOR" && "$SECRETS_GPG_ARMOR" != 0 ]]; then
          args+=( '--armor' )
        fi

        if [[ -n "$_SECRETS_VERBOSE" ]]; then
          args+=( '--verbose' )
        fi

        # we depend on $recipients being split on whitespace
        # shellcheck disable=SC2206
        args+=( $recipients )

        # Close fd 3 so a GPG agent cannot keep the Bats output pipe open.
        local gpg_output exit_code=0
        gpg_output=$(_encrypt_and_replace "$input_path" "$output_path" "$preserve" "${args[@]}" 3>&-) || exit_code=$?
        if [[ -n "$gpg_output" && ( "$exit_code" -ne 0 || -n "$_SECRETS_VERBOSE" ) ]]; then
          echo "$gpg_output"
        fi
        if [[ "$exit_code" -ne 0 ]]; then
          _warn_or_abort "problem encrypting file with gpg: exit code $exit_code: $filename" "$exit_code" "$force_continue"
          continue
        fi

        counter=$((counter+1))
        if [[ "$clean" -eq 1 ]]; then
          _verbose_message "replaced: $encrypted_filename"
        fi

        # Update file hash for future use of -m
        _fsdb_update_hash "$filename" "$file_hash"
      fi

      # Defer deletion until the whole run finishes. Never include files
      # skipped by -F after a validation or encryption error.
      to_delete+=("$input_path")
    fi
  done

  if [[ "$delete" -eq 1 ]]; then
    _verbose_message 'removing unencrypted files'
    for input_path in "${to_delete[@]}"; do
      rm -- "$input_path"
      _verbose_message "deleted: $input_path"
    done
  fi

  _message "done. $counter of $num_mappings files are hidden."
}
