#!/usr/bin/env bash


function add {
  OPTIND=1

  while getopts "ihv" opt; do
    case "$opt" in
      i) ;;    # this doesn't change anything

      h) _show_manual_for "add";;

      v) _SECRETS_VERBOSE=1;;

      *) _invalid_option_for "add";;
    esac
  done

  shift $((OPTIND-1))
  [[ "$1" = "--" ]] && shift

  _user_required

  # Checking if all files are correct (ignored and inside the repo):

  local not_ignored=()
  local items=( "$@" )

  # Checking if all files in options are ignored:
  for item in "${items[@]}"; do
    local path # absolute path
    local normalized_path # relative to the .git dir
    normalized_path=$(_git_normalize_filename "$item")
    path=$(_prepend_root_path "$normalized_path")

    # Path mappings use ':' to separate the name from its hash (#1491).
    if [[ "$normalized_path" == *:* ]]; then
      _abort "file names with ':' are not supported: $item"
    fi

    # check that the file is not tracked
    if _is_tracked_in_git "$item"; then
       _abort "file tracked in git, consider using 'git rm --cached $item'"
    fi

    # Checking that file is valid:
    if [[ ! -e "$path" ]] && [[ ! -L "$path" ]]; then
      _abort "file not found: $item"
    fi
    if ! _is_regular_file_in_repo "$path"; then
      _abort "not a regular file inside the repo: $item"
    fi

    # Collect files that are not ignored yet:
    if ! _check_ignore "$path"; then
      not_ignored+=("$normalized_path")
    fi
  done

  # Add these files to `.gitignore` automatically:
  # see https://github.com/sobolevn/git-secret/issues/18 for more.
  for item in "${not_ignored[@]}"; do
    _message "file not in .gitignore, adding: $item"
    _add_ignored_file "$item"
  done

  # Adding files to path mappings:

  local fsdb
  fsdb=$(_get_secrets_dir_paths_mapping)
  local count=0

  for item in "${items[@]}"; do
    local key
    key=$(_git_normalize_filename "$item")

    # Adding files into system, skipping duplicates.
    local record_status
    record_status=0
    _fsdb_has_record "$key" "$fsdb" || record_status=$?
    if [[ "$record_status" -gt 1 ]]; then
      _abort "unable to read path mappings: $fsdb" "$record_status"
    fi
    if [[ "$record_status" -eq 1 ]]; then
      printf '%s\n' "$key" >> "$fsdb"
      _verbose_message "adding file: $key"

      ((count=count+1))
    fi
  done

  _message "$count item(s) added."
}
