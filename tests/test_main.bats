#!/usr/bin/env bats

load _test_base


function setup {
  set_state_initial
  set_state_git
}


function teardown {
  unset_current_state
}


function gpg_ver_min_21_for {
  # Runs AWK_GPG_VER_CHECK on the first line of 'gpg --version' output.
  echo "$1" | gawk "$AWK_GPG_VER_CHECK"
}


@test "AWK_GPG_VER_CHECK detects gpg 2.1 or newer" {
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG) 2.1.0')" = 1 ]
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG) 2.5.24')" = 1 ]
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG/MacGPG2) 2.2.41')" = 1 ]
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG) 3.0.0')" = 1 ]
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG) 3.1')" = 1 ]
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG) 2.0.22')" = 0 ]
  [ "$(gpg_ver_min_21_for 'gpg (GnuPG) 1.4.23')" = 0 ]
}


@test "record helpers handle filenames that look like echo options" {
  [ "$(_get_record_filename '-e')" = '-e' ]
  [ "$(_get_record_filename '-n')" = '-n' ]
  [ "$(_get_record_filename '-e:abc123')" = '-e' ]
  [ "$(_get_record_hash '-e:abc123')" = 'abc123' ]
  [ "$(_get_record_hash '-n')" = '' ]
}


@test "run 'git secret' without command" {
  run git secret
  [ "$status" -eq 126 ]
}


@test "run 'git secret' with bad command" {
  run git secret notacommand
  [ "$status" -eq 126 ]
}


@test "run 'git secret --version'" {
  run git secret --version
  [ "$output" == "$GITSECRET_VERSION" ]
}


@test "run 'git secret --dry-run'" {
  # We will break things apart, so normally it won't run:
  rm -r "./.git"

  # test of 'git secret usage' here removed as it's duplicated in test_usage.bats

  # Dry run won't fail:
  run git secret --dry-run
  [ "$status" -eq 0 ]
}


@test "show git's error when git cannot find the repo (#891)" {
  run env GIT_DIR=/nonexistent-git-dir git secret list
  [ "$status" -ne 0 ] || false
  [[ "$output" == *"git cannot locate repo"* ]] || false
  [[ "$output" == *"not a git repository"* ]]
}


@test "show git's error when the repo has another owner (#874, #891)" {
  # git 2.35.2 and newer refuse repos owned by someone else.
  # GIT_TEST_ASSUME_DIFFERENT_OWNER makes git act as if this one is.
  if GIT_TEST_ASSUME_DIFFERENT_OWNER=1 git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    skip "this git doesn't check the repo's owner"
  fi

  run env GIT_TEST_ASSUME_DIFFERENT_OWNER=1 git secret list
  [ "$status" -ne 0 ] || false
  [[ "$output" == *"safe.directory"* ]]
}
