#!/usr/bin/env bats

load _test_base

# TEST_OVERLAP_USER's email ends with TEST_DEFAULT_USER's, so a plain gpg
# search for TEST_DEFAULT_USER finds both keys (#1020).
# Checks use `|| false`: see #1459.

FILE_TO_HIDE="$TEST_DEFAULT_FILENAME"
FILE_CONTENTS="hidden content"

FINGERPRINT=""


function setup {
  FINGERPRINT=$(install_fixture_full_key "$TEST_DEFAULT_USER")
  install_fixture_key "$TEST_OVERLAP_USER"

  set_state_initial
  set_state_git
  set_state_secret_init
}


function teardown {
  rm -f "$FILE_TO_HIDE"

  uninstall_fixture_key "$TEST_OVERLAP_USER"
  uninstall_fixture_full_key "$TEST_DEFAULT_USER" "$FINGERPRINT"
  unset_current_state
}


@test "run 'tell' for an email contained in another key's email" {
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 0 ] || false

  run git secret whoknows
  [ "$status" -eq 0 ] || false
  [ "$output" = "$TEST_DEFAULT_USER" ]
}


@test "run 'removeperson' for an email contained in another key's email" {
  set_state_secret_tell "$TEST_OVERLAP_USER"
  git secret tell -d "$TEST_GPG_HOMEDIR" "$FINGERPRINT" >> "$TEST_OUTPUT_FILE" 2>&1

  run git secret removeperson "$TEST_DEFAULT_USER"
  [ "$status" -eq 0 ] || false

  run git secret whoknows
  [ "$status" -eq 0 ] || false
  [ "$output" = "$TEST_OVERLAP_USER" ]
}


function encrypted_to {
  # Prints the IDs of the keys a file is encrypted to, sorted.
  _gpgtest --list-packets "$1" 2>/dev/null | \
    gawk '/pubkey enc packet/ { for (i = 1; i < NF; i++) if ($i == "keyid") print $(i + 1) }' | sort
}


function encryption_key_id {
  # Prints the ID of the encryption subkey of the key with this fingerprint.
  _gpgtest --list-keys --with-colons --fixed-list-mode "$1" | \
    gawk -F: '$1 == "sub" && $12 ~ /e/ { print $5 }'
}


@test "run 'hide' when one user's email contains another's" {
  # The other key comes first in the keyring:
  set_state_secret_tell "$TEST_OVERLAP_USER"
  git secret tell -d "$TEST_GPG_HOMEDIR" "$FINGERPRINT" >> "$TEST_OUTPUT_FILE" 2>&1
  set_state_secret_add "$FILE_TO_HIDE" "$FILE_CONTENTS"

  run git secret hide
  [ "$status" -eq 0 ] || false

  local expected
  expected=$( { encryption_key_id "$FINGERPRINT"
    encryption_key_id "$(get_gpg_public_fingerprint_by_email "$TEST_OVERLAP_USER")"; } | sort)
  [ "$(encrypted_to "$FILE_TO_HIDE$SECRETS_EXTENSION")" = "$expected" ] || false

  rm -f "$FILE_TO_HIDE"
  local password
  password=$(test_user_password "$TEST_DEFAULT_USER")
  run git secret reveal -d "$TEST_GPG_HOMEDIR" -p "$password"
  [ "$status" -eq 0 ] || false
  [ "$(cat "$FILE_TO_HIDE")" = "$FILE_CONTENTS" ]
}


@test "run 'hide' when one email has two keys" {
  install_fixture_key "$TEST_SECOND_USER"
  local fingerprint1
  fingerprint1=$(get_gpg_public_fingerprint_by_email "$TEST_SECOND_USER")
  install_fixture_key "user2-duplicate"
  local fingerprint2='3414F37B0CD0C255CAFA50A92A021D97AB9C6AE7'

  git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint1" >> "$TEST_OUTPUT_FILE" 2>&1
  git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint2" >> "$TEST_OUTPUT_FILE" 2>&1
  set_state_secret_add "$FILE_TO_HIDE" "$FILE_CONTENTS"

  run git secret hide
  [ "$status" -eq 0 ] || false

  local expected
  expected=$( { encryption_key_id "$fingerprint1"; encryption_key_id "$fingerprint2"; } | sort)
  [ "$(encrypted_to "$FILE_TO_HIDE$SECRETS_EXTENSION")" = "$expected" ] || false

  _gpgtest --yes --delete-key "$fingerprint1" >> "$TEST_OUTPUT_FILE" 2>&1
  _gpgtest --yes --delete-key "$fingerprint2" >> "$TEST_OUTPUT_FILE" 2>&1
}


@test "run 'removeperson' when one email has two keys" {
  install_fixture_key "$TEST_SECOND_USER"
  local fingerprint1
  fingerprint1=$(get_gpg_public_fingerprint_by_email "$TEST_SECOND_USER")
  install_fixture_key "user2-duplicate"
  local fingerprint2='3414F37B0CD0C255CAFA50A92A021D97AB9C6AE7'

  {
    git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint1"
    git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint2"
    git secret tell -d "$TEST_GPG_HOMEDIR" "$FINGERPRINT"
  } >> "$TEST_OUTPUT_FILE" 2>&1

  # A fingerprint removes only that key:
  run git secret removeperson "$fingerprint2"
  [ "$status" -eq 0 ] || false
  [ "$(_get_all_fingerprints "$(_get_secrets_dir_keys)" | sort)" = "$(printf '%s\n' "$fingerprint1" "$FINGERPRINT" | sort)" ] || false

  # The email removes every key it has:
  git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint2" >> "$TEST_OUTPUT_FILE" 2>&1
  run git secret removeperson "$TEST_SECOND_USER"
  [ "$status" -eq 0 ] || false
  [ "$(_get_all_fingerprints "$(_get_secrets_dir_keys)")" = "$FINGERPRINT" ]

  _gpgtest --yes --delete-key "$fingerprint1" >> "$TEST_OUTPUT_FILE" 2>&1
  _gpgtest --yes --delete-key "$fingerprint2" >> "$TEST_OUTPUT_FILE" 2>&1
}
