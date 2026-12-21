#!/usr/bin/env bats

load _test_base

# File names that path mappings used to read back wrongly (#1491).
# Checks use `|| false`: see #1459.
SPACE_FILES=( ' lead' 'trail ' ' ' )

# A hash as 'hide' writes it, for records added by hand.
FAKE_HASH=$(printf '%064d' 0)

FINGERPRINT=""


function setup {
  FINGERPRINT=$(install_fixture_full_key "$TEST_DEFAULT_USER")

  set_state_initial
  set_state_git
  set_state_secret_init
  set_state_secret_tell "$TEST_DEFAULT_USER"

  local f
  for f in "${SPACE_FILES[@]}"; do
    echo "content of $f" > "./$f"
  done
  git secret add -- "${SPACE_FILES[@]}" >> "$TEST_OUTPUT_FILE" 2>&1
}


function teardown {
  rm -f -- "${SPACE_FILES[@]}" 'a:b' 'c:d'

  uninstall_fixture_full_key "$TEST_DEFAULT_USER" "$FINGERPRINT"
  unset_current_state
}


function _add_raw_record {
  # Adds a record as older versions of 'add' did, without checking it.
  printf '%s\n' "$1" >> "$(_get_secrets_dir_paths_mapping)"
}


@test "run 'list' on files with leading and trailing spaces" {
  run git secret list
  [ "$status" -eq 0 ] || false
  [ "$output" = "$(printf '%s\n' "${SPACE_FILES[@]}")" ] || false
}


@test "run 'hide' and 'reveal' on files with leading and trailing spaces" {
  run git secret hide
  [ "$status" -eq 0 ] || false

  local f
  for f in "${SPACE_FILES[@]}"; do
    [ -f "./$f$SECRETS_EXTENSION" ] || false
    rm -f -- "$f"
  done

  local password
  password=$(test_user_password "$TEST_DEFAULT_USER")
  run git secret reveal -d "$TEST_GPG_HOMEDIR" -p "$password"
  [ "$status" -eq 0 ] || false

  for f in "${SPACE_FILES[@]}"; do
    [ "$(cat -- "$f")" = "content of $f" ] || false
  done
}


@test "run 'add' on a file name with a colon" {
  local mapping
  mapping=$(_get_secrets_dir_paths_mapping)
  local before
  before=$(cat "$mapping")
  echo "content" > 'a:b'

  run git secret add -- 'a:b'
  [ "$status" -eq 1 ] || false
  [[ "$output" == *"git-secret: abort: file names with ':' are not supported: a:b"* ]] || false
  [ "$(cat "$mapping")" = "$before" ] || false
}


@test "run 'remove' on records with a colon added by older versions" {
  echo "content" > 'a:b'
  echo "content" > 'c:d'
  _add_raw_record 'a:b'
  _add_raw_record "c:d:$FAKE_HASH"

  run git secret remove -- 'a:b' 'c:d'
  [ "$status" -eq 0 ] || false

  run git secret list
  [ "$output" = "$(printf '%s\n' "${SPACE_FILES[@]}")" ] || false
}


@test "run 'remove' leaves other records unchanged" {
  _add_raw_record 'x::y'
  _add_raw_record 'a:b'

  run git secret remove -- ' lead'
  [ "$status" -eq 0 ] || false

  grep -Fxq -- 'x::y' "$(_get_secrets_dir_paths_mapping)" || false
  grep -Fxq -- 'a:b' "$(_get_secrets_dir_paths_mapping)" || false
}


@test "run 'hide -F' leaves records with a colon unchanged" {
  _add_raw_record 'x::y'
  _add_raw_record 'a:b'

  run git secret hide -F
  [ "$status" -eq 0 ] || false

  grep -Fxq -- 'x::y' "$(_get_secrets_dir_paths_mapping)" || false
  grep -Fxq -- 'a:b' "$(_get_secrets_dir_paths_mapping)" || false
}


@test "run 'tell' leaves records with a colon unchanged" {
  _add_raw_record 'x::y'
  _add_raw_record 'a:b'
  install_fixture_key "$TEST_SECOND_USER"

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_SECOND_USER"
  uninstall_fixture_key "$TEST_SECOND_USER"
  [ "$status" -eq 0 ] || false

  grep -Fxq -- 'x::y' "$(_get_secrets_dir_paths_mapping)" || false
  grep -Fxq -- 'a:b' "$(_get_secrets_dir_paths_mapping)" || false
}
