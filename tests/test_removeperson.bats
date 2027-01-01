#!/usr/bin/env bats

load _test_base


function setup {
  install_fixture_key "$TEST_DEFAULT_USER"

  set_state_initial
  set_state_git
  set_state_secret_init
  set_state_secret_tell "$TEST_DEFAULT_USER"
}


function teardown {
  uninstall_fixture_key "$TEST_DEFAULT_USER"
  unset_current_state
}


@test "run 'removeperson' without arguments" {
  run git secret removeperson
  [ "$status" -eq 1 ]
}


@test "run 'removeperson' with short name" {
  local name
  # don't complain about sed
  # shellcheck disable=SC2001 
  name=$(echo "$TEST_DEFAULT_USER" | sed -e 's/@.*//')

  # removeperson must use full email, not short name
  run git secret removeperson "$name"
  [ "$status" -eq 1 ]

  # Then whoknows will be ok because user3@gitsecret.io still knows
  run git secret whoknows
  [ "$status" -eq 0 ]

  # Testing output:
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]]
}


@test "run 'removeperson' with email" {
  local email="$TEST_DEFAULT_USER"

  run git secret removeperson "$email"
  [ "$status" -eq 0 ]

  # Testing output:
  [[ "$output" == *"$email"* ]] || false

  # Then whoknows must return an error with status code 1:
  run git secret whoknows
  [ "$status" -eq 1 ]
}


@test "run 'removeperson' with multiple arguments" {
  # Adding second user:
  install_fixture_key "$TEST_SECOND_USER"
  set_state_secret_tell "$TEST_SECOND_USER"

  local default_email="$TEST_DEFAULT_USER"
  local second_email="$TEST_SECOND_USER"

  run git secret removeperson "$default_email" "$second_email"
  [ "$status" -eq 0 ]

  # Testing output:
  [[ "$output" == *"$default_email"* ]] || false
  [[ "$output" == *"$second_email"* ]] || false

  # Nothing to show:
  run git secret whoknows
  [ "$status" -eq 1 ]
}


@test "run 'removeperson' with an unknown email as the second argument" {
  run git secret removeperson "$TEST_DEFAULT_USER" "nobody@gitsecret.io"
  [ "$status" -ne 0 ]
  [[ "$output" == *"no key found in gpg git-secret keyring for: nobody@gitsecret.io"* ]] || false

  # the first email must not have been removed:
  run git secret whoknows
  [ "$status" -eq 0 ]
  [[ "$output" == *"$TEST_DEFAULT_USER"* ]] || false
}


@test "run 'removeperson' when gpg fails to delete the key" {
  local fake_gpg
  fake_gpg=$(make_gpg_failing_on '--delete-key')

  SECRETS_GPG_COMMAND="$fake_gpg" run git secret removeperson "$TEST_DEFAULT_USER"
  rm -rf "$(dirname "$fake_gpg")"

  [ "$status" -ne 0 ]
  [[ "$output" == *"problem deleting key for '$TEST_DEFAULT_USER' with gpg: exit code 2"* ]] || false
}


@test "run 'removeperson' with bad arg" {
  local email="$TEST_DEFAULT_USER"
  run git secret removeperson -Z "$email"
  [ "$status" -ne 0 ]
}


@test "run the 'killperson' alias" {
  run git secret killperson
  [ "$status" -eq 1 ]
}

@test "run 'removeperson' with email added twice" {
  local email="$TEST_DEFAULT_USER"

  # This should fail because you can't add the same email twice
  run git secret tell "$email"
  [ "$status" -ne 0 ]

  # Then test that the normal remove test runs
  run git secret removeperson "$email"
  [ "$status" -eq 0 ]

  # Testing output:
  [[ "$output" == *"$email"* ]] || false

  # Then whoknows must return an error with status code 1, because no one is in list
  run git secret whoknows
  [ "$status" -eq 1 ]
}


@test "run 'removeperson' with fingerprint" {
  local fingerprint
  fingerprint=$(get_gpg_public_fingerprint_by_email "$TEST_DEFAULT_USER")

  run git secret removeperson "$fingerprint"
  [ "$status" -eq 0 ]

  # Testing output:
  [[ "$output" == *"removed keys"* ]] || false

  # Then whoknows must return an error with status code 1:
  run git secret whoknows
  [ "$status" -eq 1 ]
}

