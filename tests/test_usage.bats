#!/usr/bin/env bats

load _test_base


function setup {
  set_state_initial
  set_state_git
}


function teardown {
  unset_current_state
}


@test "run 'usage'" {
  run git secret usage
  [ "$status" -eq 0 ]
}


@test "run 'usage' without '.git'" {
  remove_git_repository

  # It's ok for 'usage' to succeed when there's no .git directory, but it doesn't
  run git secret usage
  [ "$status" -eq 1 ]
}


#_SECRETS_DIR=${SECRETS_DIR:-".gitsecret"}
@test "run 'usage' with ignored '${_SECRETS_DIR}'" {
  echo "${_SECRETS_DIR}" >> ".gitignore"

  # below shows how to send 'diagnostic' messages to bats-core.
  # echo "# clear-line-output" >&3
  # echo "# SECRETS_DIR is ${_SECRETS_DIR}" >&3

  # It's ok for 'usage' to succeed when the .gitsecret directory is ignored, but it doesn't
  run git secret usage
  # echo "# git secret usage -> status $status" >&3

  [ "$status" -eq 1 ]
}


# Keep the commands needed for setup, but deliberately leave man off PATH.
function setup_manual_path {
  local binary
  local manual_path="$BATS_TEST_TMPDIR/manual-path"
  mkdir "$manual_path"
  for binary in git gawk sed; do
    ln -s "$(command -v "$binary")" "$manual_path/$binary"
  done
  echo "$manual_path"
}


@test "help and invalid options work without man" {
  local manual_path
  manual_path=$(setup_manual_path)
  local gpg_command
  gpg_command=$(command -v "$SECRETS_GPG_COMMAND")
  local secret_command="$SECRETS_PROJECT_ROOT/git-secret"

  run env PATH="$manual_path" SECRETS_GPG_COMMAND="$gpg_command" "$BASH" "$secret_command" hide -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"man is not installed"* ]]
  [[ "$output" == *"https://sobolevn.me/git-secret/git-secret-hide"* ]]

  run env PATH="$manual_path" SECRETS_GPG_COMMAND="$gpg_command" "$BASH" "$secret_command" hide -e
  [ "$status" -eq 1 ]
  [[ "$output" == *"option -- e"* ]]
  [[ "$output" == *"https://sobolevn.me/git-secret/git-secret-hide"* ]]
}


@test "help and invalid options still use man when available" {
  local manual_path
  manual_path=$(setup_manual_path)
  local gpg_command
  gpg_command=$(command -v "$SECRETS_GPG_COMMAND")
  local secret_command="$SECRETS_PROJECT_ROOT/git-secret"
  cat > "$manual_path/man" <<'EOF'
#!/bin/sh
printf 'manual: %s\n' "$1"
EOF
  chmod +x "$manual_path/man"

  run env PATH="$manual_path" SECRETS_GPG_COMMAND="$gpg_command" "$BASH" "$secret_command" hide -h
  [ "$status" -eq 0 ]
  [ "$output" = "manual: git-secret-hide" ]

  run env PATH="$manual_path" SECRETS_GPG_COMMAND="$gpg_command" "$BASH" "$secret_command" hide -e
  [ "$status" -eq 1 ]
  [[ "$output" == *"manual: git-secret-hide"* ]]
}
