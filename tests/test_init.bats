#!/usr/bin/env bats

load _test_base


function setup {
  set_state_initial
  set_state_git
}


function teardown {
  unset_current_state
}


function git_version_ge_2_28_0_for {
  # Runs is_git_version_ge_2_28_0 with 'git --version' faked to report "$1".
  # The subshell keeps the fake 'git' away from the rest of the test.
  local fake_version="$1"
  (
    # shellcheck disable=SC2329  # called by is_git_version_ge_2_28_0
    function git { echo "git version $fake_version"; }
    is_git_version_ge_2_28_0
  )
}


@test "is_git_version_ge_2_28_0 compares versions correctly" {
  [ "$(git_version_ge_2_28_0_for '2.28.0')" = 0 ]
  [ "$(git_version_ge_2_28_0_for '2.39.5 (Apple Git-154)')" = 0 ]
  [ "$(git_version_ge_2_28_0_for '2.41.0.windows.1')" = 0 ]
  [ "$(git_version_ge_2_28_0_for '3.0.0')" = 0 ]
  [ "$(git_version_ge_2_28_0_for '3.1')" = 0 ]
  [ "$(git_version_ge_2_28_0_for '2.27.9')" = 1 ]
  [ "$(git_version_ge_2_28_0_for '1.99.0')" = 1 ]
}


@test "secrets dir env var set as expected" {
  _TEST_SECRETS_DIR=${SECRETS_DIR:-".gitsecret"}
  [ "${_TEST_SECRETS_DIR}" = "${_SECRETS_DIR}" ]
}


@test "run 'init' without '.git'" {
  remove_git_repository

  run git secret init
  [ "$status" -eq 1 ]
}


@test "run 'init' normally" {
  run git secret init
  [ "$status" -eq 0 ]

  [[ -d "${_SECRETS_DIR}" ]]
}


@test "init ignores GnuPG backups and cache but keeps public keyrings" {
  # The paths are spelled out here, not taken from _SECRETS_DIR_KEYS_IGNORED,
  # so a change to that list must also change this test. See #566 and #705.
  local keys="${_SECRETS_DIR}/keys"
  printf '%s\n' '*.log' "$keys/pubring.gpg~" > .gitignore
  git secret init

  [ "$(grep -Fxc "$keys/pubring.gpg~" .gitignore)" -eq 1 ]
  git check-ignore -q example.log
  git check-ignore -q "$keys/random_seed"
  git check-ignore -q "$keys/pubring.gpg~"
  git check-ignore -q "$keys/pubring.kbx~"
  git check-ignore -q "$keys/crls.d/DIR.txt"

  run git check-ignore "$keys/pubring.gpg" "$keys/pubring.kbx" "example$SECRETS_EXTENSION"
  [ "$status" -eq 1 ]
}


@test "run 'init' with extra filename" {
  run git secret init extra_filename
  [ "$status" -ne 0 ]
}


@test "run 'init' with bad arg" {
  run git secret init -Z
  [ "$status" -ne 0 ]
}


@test "run 'init' in subfolder" {
  # This test covers this issue:
  # https://github.com/sobolevn/git-secret/issues/83

  if [[ "$BATS_RUNNING_FROM_GIT" -eq 1 ]]; then
    skip "this test is skipped while 'git commit'. See #334"
  fi

  # Preparations
  local test_dir='test_dir'
  local nested_dir="$test_dir/nested/dirs"
  local current_dir="$PWD"

  mkdir -p "$nested_dir"
  cd "$nested_dir"

  # Test:
  run git secret init
  [ "$status" -eq 0 ]

  # It should not be created in the current folder:
  [[ ! -d "${_SECRETS_DIR}" ]] || false

  # It should be created here:
  local secrets_dir
  secrets_dir=$(_get_secrets_dir)
  [[ -d "$secrets_dir" ]] || false

  # Cleaning up:
  cd "$current_dir"
  rm -r "$test_dir"
}


@test "run 'init' in directory with spaces in parent path" {
  # This test covers this issue:
  # https://github.com/sobolevn/git-secret/issues/135

  if [[ "$BATS_RUNNING_FROM_GIT" -eq 1 ]]; then
    skip "this test is skipped while 'git commit'. See #334"
  fi

  local test_dir="$BATS_TMPDIR/path with spaces"
  local current_dir="$PWD"

  mkdir -p "$test_dir"
  cd "$test_dir"

  local has_initial_branch_option
  has_initial_branch_option=$(is_git_version_ge_2_28_0)
  if [[ "$has_initial_branch_option" == 0 ]]; then
    git init --initial-branch=main >> "$TEST_OUTPUT_FILE" 2>&1
  else
    git init >> "$TEST_OUTPUT_FILE" 2>&1
  fi

  run git secret init
  [ "$status" -eq 0 ]

  local secrets_dir
  secrets_dir=$(_get_secrets_dir)
  [[ -d "$secrets_dir" ]] || false

  # Cleaning up:
  cd "$current_dir"
  rm -rf "$test_dir"
}


@test "run 'init' with '.gitsecret' already initialized" {
  local secrets_dir
  secrets_dir=$(_get_secrets_dir)

  mkdir "$secrets_dir"

  run git secret init
  [ "$output" = "git-secret: abort: already initialized." ]
  [ "$status" -eq 1 ]
}
