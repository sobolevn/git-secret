#!/usr/bin/env bats

load _test_base


function setup {
  install_fixture_key "$TEST_DEFAULT_USER"

  set_state_initial
  set_state_git
  set_state_secret_init
}


function teardown {
  uninstall_fixture_key "$TEST_DEFAULT_USER"
  unset_current_state
}


@test "run 'tell' with '-v'" {
  run git secret tell -d "$TEST_GPG_HOMEDIR" -v "$TEST_DEFAULT_USER"
  # echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3

  [[ "$output" == *"created"* ]] || false
  [[ "$output" == *"gpg:"* ]] || false
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]] || false
  [ "$status" -eq 0 ]
}


@test "run 'tell' without '-v'" {
  run git secret tell -d "$TEST_GPG_HOMEDIR"  "$TEST_DEFAULT_USER"
  # echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3

  [[ "$output" != *"imported:"* ]] || false
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]] || false
  [ "$status" -eq 0 ]
}


@test "run 'tell' on substring of emails" {
  run git secret tell -d "$TEST_GPG_HOMEDIR" user
  # this should give an error because there is no user named 'user',
  # even though there are users with the substring 'user'.
  # See issue https://github.com/sobolevn/git-secret/issues/176
  [ "$status" -eq 1 ]

  run git secret whoknows
  [ "$status" -eq 1 ]   # should error when there are no users told

}


@test "run 'tell' on the same email twice" {
  # first time should succeed
  git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"

  # second time should fail because there's already a key for that email. See #634
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -ne 0 ]
}


@test "run 'tell' with an already-added email as the second argument" {
  install_fixture_key "$TEST_SECOND_USER"
  git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"

  # every argument is checked, not only the first:
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_SECOND_USER" "$TEST_DEFAULT_USER"
  [ "$status" -ne 0 ]

  # and nothing is imported when a check fails:
  run git secret whoknows
  [[ "$output" != *"$TEST_SECOND_USER"* ]] || false

  uninstall_fixture_key "$TEST_SECOND_USER"
}


@test "run 'tell' with an unknown email as the second argument" {
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER" "nobody@gitsecret.io"
  [ "$status" -ne 0 ]
  [[ "$output" == *"no key found in gpg user keyring for: nobody@gitsecret.io"* ]] || false

  # the first email must not have been added:
  run git secret whoknows
  [[ "$output" != *"$TEST_DEFAULT_USER"* ]] || false
}


@test "fail on no users" {
  run _user_required
  [ "$status" -eq 1 ]
}


@test "constantly fail on no users" {
  # We had a serious bug with _user_required,
  # see this link for the details:
  # https://github.com/sobolevn/git-secret/issues/74

  # Preparations:
  git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  git secret removeperson "$TEST_DEFAULT_USER"

  # It was showing something like `tru::1:1289775241:0:2:1:6`
  # after the preparations done and the error was not generated.
  run _user_required
  [ "$status" -eq 1 ]
}


@test "run 'tell' with secret-key imported" {
  local secrets_dir_keys
  secrets_dir_keys=$(_get_secrets_dir_keys)

  local private_key="$secrets_dir_keys/secring.gpg"
  echo "private key" > "$private_key"
  [ -s "$private_key" ]

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 1 ]
}


@test "run 'tell' with a private key imported into the git-secret keyring" {
  local secrets_dir_keys
  secrets_dir_keys=$(_get_secrets_dir_keys)

  # gpg 2.1+ stores private keys in private-keys-v1.d/, gpg 1.x in secring.gpg:
  "$SECRETS_GPG_COMMAND" --homedir "$secrets_dir_keys" --no-permission-warning --batch \
    --import "$FIXTURES_DIR/gpg/$TEST_DEFAULT_USER/private.key" >> "$TEST_OUTPUT_FILE" 2>&1

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 1 ]
  [[ "$output" == *"imported a secret key"* ]] || false
}


@test "run 'tell' with an empty private-keys-v1.d in the git-secret keyring" {
  mkdir -p "$(_get_secrets_dir_keys)/private-keys-v1.d"

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 0 ]
}


@test "run 'tell' without '.gitsecret'" {
  local secrets_dir
  secrets_dir=$(_get_secrets_dir)

  rm -r "$secrets_dir"

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 1 ]
}


@test "run 'tell' without arguments" {
  run git secret tell
  [ "$status" -eq 1 ]
}


@test "run 'init' with bad arg" {
  run git secret tell -Z -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -ne 0 ]
}


@test "run 'tell' normally" {
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 0 ]

  # Testing that now user is found:
  run _user_required
  [ "$status" -eq 0 ]

  # Testing that now user is in the list of people who knows the secret:
  run git secret whoknows
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]]
}


@test "run 'tell' with '-m'" {
  local email="$TEST_DEFAULT_USER"

  git_set_config_email "$email"
  run git secret tell -d "$TEST_GPG_HOMEDIR" -m
  [ "$status" -eq 0 ]
}


@test "run 'tell' with '-m' (empty email)" {
  # Preparations:
  git_set_config_email "" # now it should not allow to add yourself

  run git secret tell -d "$TEST_GPG_HOMEDIR" -m
  [ "$status" -eq 1 ]
}


@test "run 'tell' with multiple emails" {
  # Preparations:
  install_fixture_key "$TEST_SECOND_USER"

  # Testing the command itself:
  run git secret tell -d "$TEST_GPG_HOMEDIR" \
    "$TEST_DEFAULT_USER" "$TEST_SECOND_USER"

  [ "$status" -eq 0 ]

  # Testing that these users are presented in the
  # list of people who knows secret:
  run git secret whoknows

  [[ "$output" == *"$TEST_DEFAULT_USER"* ]] || false
  [[ "$output" == *"$TEST_SECOND_USER"* ]] || false

  # Cleaning up:
  uninstall_fixture_key "$TEST_SECOND_USER"
}


@test "run 'tell' with key without email and with comment" {
  # install works because it works on filename, not contents of keyring
  install_fixture_key "$TEST_NOEMAIL_COMMENT_USER"

  # Testing the command itself fails because you have to use an email address
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_NOEMAIL_COMMENT_USER"

  # this should not succeed because we only support addressing users by email
  [ "$status" -ne 0 ]

  # Testing that these users are presented in the
  # list of people who knows secret:
  run git secret whoknows

  [[ "$output" != *"$TEST_NOEMAIL_COMMENT_USER"* ]]

  # Cleaning up: can't clean up by email
  # uninstall_fixture_key "$TEST_NOEMAIL_COMMENT_USER"
}


@test "run 'tell' on non-email" {
  install_fixture_key "$TEST_NOEMAIL_COMMENT_USER"

  local name
  # don't complain about sed
  # shellcheck disable=SC2001 
  name=$(echo "$TEST_NOEMAIL_COMMENT_USER" | sed -e 's/@.*//')
  # echo "$name" | sed "s/^/# '$BATS_TEST_DESCRIPTION' name is: /" >&3

  # Testing the command itself, should fail because you must use email
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$name"

  # this should not succeed because we only support addressing users by email
  [ "$status" -ne 0 ]

  # Testing that these users are presented in the
  # list of people who knows secret:
  run git secret whoknows

  [[ "$output" != *"$name"* ]]

  # Cleaning up: can't clean up by email because key doesn't hold it
  # uninstall_fixture_key "$TEST_NOEMAIL_COMMENT_USER"
}

@test "run 'tell' in subfolder" {
  if [[ "$BATS_RUNNING_FROM_GIT" -eq 1 ]]; then
    skip "this test is skipped while 'git commit'. See #334"
  fi

  # Preparations
  local root_dir='test_dir'
  local test_dir="$root_dir/telling"
  local current_dir="$PWD"

  mkdir -p "$test_dir"
  cd "$test_dir"

  # Test:
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  [ "$status" -eq 0 ]

  # Testing that now user is found:
  run _user_required
  [ "$status" -eq 0 ]

  # Testing that now user is in the list of people who knows the secret:
  run git secret whoknows
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]] || false

  # Cleaning up:
  cd "$current_dir"
  rm -r "$root_dir"
}


@test "run 'tell' with fingerprint" {
  local fingerprint
  fingerprint=$(get_gpg_public_fingerprint_by_email "$TEST_DEFAULT_USER")

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint"
  [ "$status" -eq 0 ]

  # Testing that now user is found:
  run _user_required
  [ "$status" -eq 0 ]

  # Testing that now user is in the list of people who knows the secret:
  run git secret whoknows
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]]
}


@test "run 'tell' with fingerprint on the same key twice" {
  local fingerprint
  fingerprint=$(get_gpg_public_fingerprint_by_email "$TEST_DEFAULT_USER")

  # first time should succeed
  git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint"

  # second time should fail because the key is already in the keyring
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint"
  [ "$status" -ne 0 ]
}


@test "run 'tell' with an email that has more than one key" {
  install_fixture_key "$TEST_SECOND_USER"
  local fingerprint1
  fingerprint1=$(get_gpg_public_fingerprint_by_email "$TEST_SECOND_USER")

  # a second key with the same email:
  install_fixture_key "user2-duplicate"
  local fingerprint2='3414F37B0CD0C255CAFA50A92A021D97AB9C6AE7'

  run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_SECOND_USER"
  [ "$status" -ne 0 ]
  [[ "$output" == *"2 keys found in gpg user keyring for: $TEST_SECOND_USER"* ]] || false
  [[ "$output" == *"use the fingerprint of the key you want"* ]] || false
  [[ "$output" == *"$fingerprint1"* ]] || false
  [[ "$output" == *"$fingerprint2"* ]] || false

  # and using one of those fingerprints works:
  run git secret tell -d "$TEST_GPG_HOMEDIR" "$fingerprint2"
  [ "$status" -eq 0 ]

  # Cleaning up: by fingerprint, since the email matches two keys
  _gpgtest --yes --delete-key "$fingerprint1" >> "$TEST_OUTPUT_FILE" 2>&1
  _gpgtest --yes --delete-key "$fingerprint2" >> "$TEST_OUTPUT_FILE" 2>&1
}


@test "run 'tell' when gpg fails to import the key" {
  local fake_gpg
  fake_gpg=$(make_gpg_failing_on '--import')

  SECRETS_GPG_COMMAND="$fake_gpg" run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  rm -rf "$(dirname "$fake_gpg")"

  [ "$status" -ne 0 ]
  [[ "$output" == *"problem importing public key for '$TEST_DEFAULT_USER' with gpg: exit code 2"* ]] || false
}


@test "run 'tell' when gpg fails to export the key" {
  local fake_gpg
  fake_gpg=$(make_gpg_failing_on '--export')

  SECRETS_GPG_COMMAND="$fake_gpg" run git secret tell -d "$TEST_GPG_HOMEDIR" "$TEST_DEFAULT_USER"
  rm -rf "$(dirname "$fake_gpg")"

  [ "$status" -ne 0 ]
  [[ "$output" == *"problem exporting public key for '$TEST_DEFAULT_USER' with gpg: exit code 2"* ]] || false
}


@test "run 'tell' with invalid fingerprint" {
  # A hex string that doesn't match any key
  run git secret tell -d "$TEST_GPG_HOMEDIR" "DEADBEEFDEADBEEFDEADBEEFDEADBEEFDEADBEEF"
  [ "$status" -eq 1 ]
}
