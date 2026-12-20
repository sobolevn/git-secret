#!/usr/bin/env bats

load _test_base

# Files whose names look like command-line options.
# Checks use `|| false`: see #1459.
DASH_FILES=( '-e' '--x' )

FINGERPRINT=""


function setup {
  FINGERPRINT=$(install_fixture_full_key "$TEST_DEFAULT_USER")

  set_state_initial
  set_state_git
  set_state_secret_init
  set_state_secret_tell "$TEST_DEFAULT_USER"

  local f
  for f in "${DASH_FILES[@]}"; do
    echo "content of $f" > "./$f"
  done
  git secret add -- "${DASH_FILES[@]}" >> "$TEST_OUTPUT_FILE" 2>&1
}


function teardown {
  rm -f -- "${DASH_FILES[@]}"

  uninstall_fixture_full_key "$TEST_DEFAULT_USER" "$FINGERPRINT"
  unset_current_state
}


@test "run 'hide' and 'reveal' on files named like options" {
  run git secret hide
  [ "$status" -eq 0 ] || false

  local f
  for f in "${DASH_FILES[@]}"; do
    [ -f "./$f$SECRETS_EXTENSION" ] || false
    rm -f -- "$f"
  done

  local password
  password=$(test_user_password "$TEST_DEFAULT_USER")
  run git secret reveal -d "$TEST_GPG_HOMEDIR" -p "$password"
  [ "$status" -eq 0 ] || false

  for f in "${DASH_FILES[@]}"; do
    [ "$(cat -- "$f")" = "content of $f" ] || false
  done
}


@test "run 'cat' on files named like options" {
  git secret hide >> "$TEST_OUTPUT_FILE" 2>&1

  local password
  password=$(test_user_password "$TEST_DEFAULT_USER")

  local f
  for f in "${DASH_FILES[@]}"; do
    run git secret cat -d "$TEST_GPG_HOMEDIR" -p "$password" -- "$f"
    [ "$status" -eq 0 ] || false
    [ "$output" = "content of $f" ] || false
  done
}


@test "run 'changes' on files named like options" {
  git secret hide >> "$TEST_OUTPUT_FILE" 2>&1
  echo "changed" >> "./-e"

  local password
  password=$(test_user_password "$TEST_DEFAULT_USER")
  run git secret changes -d "$TEST_GPG_HOMEDIR" -p "$password"
  [ "$status" -eq 0 ] || false
  grep -Fxq -- "+changed" <<< "$output"
}


@test "run 'list' on files named like options" {
  run git secret list
  [ "$status" -eq 0 ] || false
  [ "$output" = "$(printf '%s\n' "${DASH_FILES[@]}")" ]
}


@test "run 'clean' on files named like options" {
  git secret hide >> "$TEST_OUTPUT_FILE" 2>&1

  run git secret clean
  [ "$status" -eq 0 ] || false

  local f
  for f in "${DASH_FILES[@]}"; do
    [ ! -f "./$f$SECRETS_EXTENSION" ] || false
  done
}


@test "run 'remove -c' on files named like options" {
  git secret hide >> "$TEST_OUTPUT_FILE" 2>&1

  run git secret remove -c -- "${DASH_FILES[@]}"
  [ "$status" -eq 0 ] || false

  local f
  for f in "${DASH_FILES[@]}"; do
    [ ! -f "./$f$SECRETS_EXTENSION" ] || false
  done
  [ ! -s "$(_get_secrets_dir_paths_mapping)" ]
}


@test "run 'hide -d' on files named like options" {
  run git secret hide -d
  [ "$status" -eq 0 ] || false

  local f
  for f in "${DASH_FILES[@]}"; do
    [ -f "./$f$SECRETS_EXTENSION" ] || false
    [ ! -f "./$f" ] || false
  done
}
