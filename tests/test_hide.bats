#!/usr/bin/env bats

load _test_base

FILE_TO_HIDE="$TEST_DEFAULT_FILENAME"
FILE_CONTENTS="hidden content юникод"


function setup {
  install_fixture_key "$TEST_DEFAULT_USER"

  set_state_initial
  set_state_git
  set_state_secret_init
  set_state_secret_tell "$TEST_DEFAULT_USER"
  set_state_secret_add "$FILE_TO_HIDE" "$FILE_CONTENTS"
}


function teardown {
  rm "$FILE_TO_HIDE"

  uninstall_fixture_key "$TEST_DEFAULT_USER"
  unset_current_state
}


@test "run 'hide' normally" {
  run git secret hide

  # echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3

  # Command must execute normally:
  [ "$status" -eq 0 ]
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]] || false

  # New file must be created:
  local new_file
  new_file="$(_get_encrypted_filename "$FILE_TO_HIDE")"
  [ -f "$new_file" ]

  # File must be a binary:
  run file --mime-type --mime-encoding "$new_file"
  [ "$status" -eq 0 ]
  [[ "$output" == *"charset=binary"* ]]
}


# A value like x[$(cmd)] runs cmd if bash evaluates it as arithmetic,
# as in [[ "$SECRETS_VERBOSE" -ne 0 ]].
function arithmetic_payload {
  local quoted
  printf -v quoted '%q' "$1"
  # Keep the command substitution literal when constructing the test value.
  # shellcheck disable=SC2016
  printf 'x[$(touch %s)]' "$quoted"
}


@test "run 'hide' with SECRETS_VERBOSE that bash would run as arithmetic" {
  local marker="$BATS_TMPDIR/verbose ran"
  rm -f "$marker"

  SECRETS_VERBOSE="$(arithmetic_payload "$marker")" run git secret hide

  [ "$status" -eq 0 ]
  [ ! -e "$marker" ]
  [[ "$output" != *"syntax error"* ]]
}


@test "run 'hide' with SECRETS_GPG_ARMOR that bash would run as arithmetic" {
  local marker="$BATS_TMPDIR/armor ran"
  rm -f "$marker"

  SECRETS_GPG_ARMOR="$(arithmetic_payload "$marker")" run git secret hide

  [ "$status" -eq 0 ]
  [ ! -e "$marker" ]
}


@test "run 'hide' with SECRETS_VERBOSE that isn't a number" {
  SECRETS_VERBOSE='a b' run git secret hide

  [ "$status" -eq 0 ]
  [[ "$output" != *"syntax error"* ]]
}


@test "run 'hide' with SECRETS_GPG_ARMOR=1" {
  SECRETS_GPG_ARMOR=1 run git secret hide

  # Command must execute normally:
  [ "$status" -eq 0 ]
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]] || false

  # New file must be created:
  local new_file
  new_file="$(_get_encrypted_filename "$FILE_TO_HIDE")"
  [ -f "$new_file" ]

  # File must be a text:
  run file --mime-type --mime-encoding "$new_file"
  [ "$status" -eq 0 ]
  [[ "$output" == *"charset=us-ascii"* ]]
}


@test "run 'hide' with extra filename" {
  run git secret hide extra_filename
  [ "$status" -ne 0 ]
}


@test "run 'hide' with bad arg" {
  run git secret hide -Z
  [ "$status" -ne 0 ]
}


@test "run 'hide' normally with SECRETS_VERBOSE=1" {
  SECRETS_VERBOSE=1 run git secret hide

  # Command must execute normally.
  [ "$status" -eq 0 ]
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]]
}


@test "run 'hide' with '-P'" {
  # attempt to alter permissions on input file
  chmod o-rwx "$FILE_TO_HIDE"

  run git secret hide -P

  # echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3

  # Command must execute normally:
  [ "$status" -eq 0 ]
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]] || false

  # New files should be created:
  local encrypted_file
  encrypted_file=$(_get_encrypted_filename "$FILE_TO_HIDE")
  [ -f "$encrypted_file" ]

  ## permissions should match.
  local secret_perm
  local file_perm
  file_perm=$($SECRETS_OCTAL_PERMS_COMMAND "$FILE_TO_HIDE")
  secret_perm=$($SECRETS_OCTAL_PERMS_COMMAND "$encrypted_file")
  # echo "# '$BATS_TEST_DESCRIPTION': $secret_perm, file_perm: $file_perm" >&3
  [ "$secret_perm" = "$file_perm" ]
}


@test "run 'hide' from inside subdirectory" {
  if [[ "$BATS_RUNNING_FROM_GIT" -eq 1 ]]; then
    # See #334 for more about this
    skip "this test is skipped while 'git commit'"
  fi

  # Preparations:
  local root_dir='test_sub_dir'
  mkdir -p "$root_dir"
  local second_file="$root_dir/second_file.txt"
  local second_content="some content"
  set_state_secret_add "$second_file" "$second_content"

  # Verify that the second file is there:
  [ -f "$second_file" ]

  ( # start subshell for following commands

    # cd into the subdir
    cd "$root_dir"

    # Now it should hide 2 files:
    run git secret hide
    [ "$status" -eq 0 ]
  ) # end subshell, return to ..

  # clean up
  rm -rf "$root_dir"
}


@test "run 'hide' with missing file" {
  # Preparations:
  local second_file="$TEST_SECOND_FILENAME"
  local second_content="some content"
  set_state_secret_add "$second_file" "$second_content"

  # now remove the second file to cause failure
  rm -f "$second_file"

  # Now it should return an error because one file can't be found
  run git secret hide
  [ "$status" -ne 0 ]
  [ "$output" != "git-secret: done. 2 of 2 files are hidden." ]
}


@test "run 'hide' with a symlink in place of the file" {
  local outside
  outside=$(mktemp -d /tmp/git-secret-outside.XXXXXX)
  echo "outside content" > "$outside/file"
  rm -f "$FILE_TO_HIDE"
  ln -s "$outside/file" "$FILE_TO_HIDE"

  run git secret hide
  rm -rf "$outside"
  [ "$status" -ne 0 ]
  [[ "$output" == *"not a regular file inside the repo"* ]] || false
  [ ! -f "$(_get_encrypted_filename "$FILE_TO_HIDE")" ]
}


@test "run 'hide' with a file in a symlinked directory" {
  mkdir subdir
  set_state_secret_add "subdir/file" "subdir content"

  local outside
  outside=$(mktemp -d /tmp/git-secret-outside.XXXXXX)
  echo "outside content" > "$outside/file"
  rm -rf subdir
  ln -s "$outside" subdir

  run git secret hide
  rm -f subdir
  rm -rf "$outside"
  [ "$status" -ne 0 ]
  [[ "$output" == *"not a regular file inside the repo"* ]] || false
}


@test "run 'hide' with '-F' and a symlink in place of a file" {
  set_state_secret_add "$TEST_SECOND_FILENAME" "second content"
  local outside
  outside=$(mktemp -d /tmp/git-secret-outside.XXXXXX)
  echo "outside content" > "$outside/file"
  rm -f "$FILE_TO_HIDE"
  ln -s "$outside/file" "$FILE_TO_HIDE"

  run git secret hide -F
  rm -rf "$outside"
  rm -f "$TEST_SECOND_FILENAME"
  [ "$status" -eq 0 ]
  [[ "$output" == *"not a regular file inside the repo"* ]] || false
  [[ "$output" == *"1 of 2 files are hidden"* ]] || false
  [ ! -f "$(_get_encrypted_filename "$FILE_TO_HIDE")" ]
}


@test "run 'hide' with a symlink in place of the encrypted file" {
  local outside
  outside=$(mktemp -d /tmp/git-secret-outside.XXXXXX)
  echo "outside content" > "$outside/file"
  ln -s "$outside/file" "$(_get_encrypted_filename "$FILE_TO_HIDE")"

  run git secret hide
  local outside_content
  outside_content=$(cat "$outside/file")
  rm -f "$(_get_encrypted_filename "$FILE_TO_HIDE")"
  rm -rf "$outside"
  [ "$status" -ne 0 ]
  [ "$outside_content" == "outside content" ]
}


@test "run 'hide' with multiple files" {
  # Preparations:
  local second_file="$TEST_SECOND_FILENAME"
  local second_content="some content"
  set_state_secret_add "$second_file" "$second_content"

  # Now it should hide 2 files:
  run git secret hide
  #echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3
  [ "$status" -eq 0 ]
  [[ "$output" == *"git-secret: done. 2 of 2 files are hidden."* ]] || false

  # Cleaning up:
  rm "$second_file"
}


@test "run 'hide' with '-m'" {
  run git secret hide -m

  # Command must execute normally:
  [ "$status" -eq 0 ]
  # git secret hide -m: uses temp file so cleaning should take place,
  # but we only show tmp file cleanup in VERBOSE mode
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]] || false

  # New files should be created:
  [ -f "$(_get_encrypted_filename "$FILE_TO_HIDE")" ]
}


@test "run 'hide' with '-m' twice" {
  local path_mappings
  path_mappings=$(_get_secrets_dir_paths_mapping)
  run git secret hide -m

  # echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3

  # Command must execute normally:
  [ "$status" -eq 0 ]
  # git secret hide -m: uses temp file so cleaning should take place,
  # but we only show tmp file cleanup in VERBOSE mode
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]] || false

  # back path mappings
  cp "${path_mappings}" "${path_mappings}.bak"
  # run hide again
  run git secret hide -m
  # compare
  [ "$status" -eq 0 ]
  [[ "${#lines[@]}" -eq 1 ]] || false

  # output says 0 of 1 files are hidden because checksum didn't change
  # and we didn't need to hide it again.
  [[ "$output" == *"git-secret: done. 0 of 1 files are hidden."* ]] || false
  # no changes should occur to path_mappings files
  cmp -s "${path_mappings}" "${path_mappings}.bak"

  # New files should be created:
  [ -f "$(_get_encrypted_filename "$FILE_TO_HIDE")" ]
}


@test "run 'hide' without then with '-m'" {
  local path_mappings
  path_mappings=$(_get_secrets_dir_paths_mapping)
  run git secret hide

  #echo "$output" | sed "s/^/# '$BATS_TEST_DESCRIPTION' output: /" >&3

  # Command must execute normally:
  [ "$status" -eq 0 ]
  # git secret hide -m: uses temp file so cleaning should take place,
  # but we only show tmp file cleanup in VERBOSE mode
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]] || false

  # back path mappings
  cp "${path_mappings}" "${path_mappings}.bak"
  # run hide again
  run git secret hide -m
  # compare
  [ "$status" -eq 0 ]
  [[ "${#lines[@]}" -eq 1 ]] || false

  # output says 0 of 1 files are hidden because checksum didn't change
  # and we didn't need to hide it again.
  [[ "$output" == *"git-secret: done. 0 of 1 files are hidden."* ]] || false
  # no changes should occur to path_mappings files
  cmp -s "${path_mappings}" "${path_mappings}.bak"

  # New files should be created:
  [ -f "$(_get_encrypted_filename "$FILE_TO_HIDE")" ]
}


@test "run 'hide' with '-c -m -v' to force replacement" {
  # Preparations:
  local encrypted_filename
  encrypted_filename=$(_get_encrypted_filename "$FILE_TO_HIDE")
  set_state_secret_hide # so it would be data to clean

  run git secret hide -v -c -m
  [ "$status" -eq 0 ]

  # File should be still there (it is not deletion):
  [ -f "$FILE_TO_HIDE" ]

  # Output should be verbose:
  grep -Fq "replaced: $encrypted_filename" <<< "$output"
  grep -Fq "1 of 1 files are hidden." <<< "$output"
}


@test "run 'hide' with '-d'" {
  run git secret hide -d
  [ "$status" -eq 0 ]

  # File must be removed:
  [ ! -f "$FILE_TO_HIDE" ]
}


@test "run 'hide' with '-d' and '-v'" {
  run git secret hide -v -d
  [ "$status" -eq 0 ]

  # File must be removed:
  [ ! -f "$FILE_TO_HIDE" ]

  # It should be verbose:
  [[ "$output" == *"removing unencrypted files"* ]] || false
  [[ "$output" == *"$FILE_TO_HIDE"* ]]
}


@test "run 'hide' with '-d' and '-v' and files in subdirectories" {
  # Preparations:
  local root_dir='test_sub_dir'
  mkdir -p "$root_dir"
  local second_file="$root_dir/$TEST_SECOND_FILENAME"
  local second_content="some content"
  set_state_secret_add "$second_file" "$second_content"

  # Verify that the second file is there:
  [ -f "$second_file" ]

  # Now it should hide 2 files:
  run git secret hide -v -d
  [ "$status" -eq 0 ]

  # File must be removed:
  [ ! -f "$FILE_TO_HIDE" ]
  [ ! -f "$second_file" ]

  # It should be verbose:
  [[ "$output" == *"removing unencrypted files"* ]] || false
  [[ "$output" == *"$FILE_TO_HIDE"* ]] || false
  [[ "$output" == *"$second_file"* ]] || false

  rm -rf "$root_dir"
}


@test "run 'hide' with multiple users" {
  install_fixture_key "$TEST_SECOND_USER"
  set_state_secret_tell "$TEST_SECOND_USER"

  run git secret hide
  [ "$status" -eq 0 ]
  [[ "$output" == *"git-secret: done. 1 of 1 files are hidden."* ]]
}


@test "hide safety: hide -c -F -d keeps plaintext and retries after encryption fails" {
  set_state_secret_hide
  echo changed > "$FILE_TO_HIDE"

  set_state_secret_add "$TEST_SECOND_FILENAME" "other content"

  local encrypted
  encrypted=$(_get_encrypted_filename "$FILE_TO_HIDE")
  cp "$encrypted" "$BATS_TEST_TMPDIR/original"

  # For FAIL_INPUT, write partial data to the -o path before returning an
  # error. This checks that hide preserves the previous ciphertext even
  # when GPG creates output. Delegate all other calls to the real GPG so
  # we can verify that -F continues with the second file.
  cat > "$BATS_TEST_TMPDIR/fail-gpg" <<'SCRIPT'
#!/usr/bin/env bash
args=("$@")
while [[ $# -gt 0 ]]; do
  if [[ "$1" == -o && "${!#}" == "$FAIL_INPUT" ]]; then
    echo partial > "$2"
    exit 2
  fi
  shift
done
exec "$REAL_GPG" "${args[@]}"
SCRIPT
  chmod +x "$BATS_TEST_TMPDIR/fail-gpg"
  run env FAIL_INPUT="$(_prepend_root_path "$FILE_TO_HIDE")" REAL_GPG="$SECRETS_GPG_COMMAND" \
    PATH="$BATS_TEST_TMPDIR:$PATH" SECRETS_GPG_COMMAND=fail-gpg git secret hide -c -F -d
  [ "$status" -eq 0 ]
  grep -Fq "problem encrypting file with gpg" <<< "$output"
  [ "$(cat "$FILE_TO_HIDE")" = changed ]
  cmp "$encrypted" "$BATS_TEST_TMPDIR/original"
  [ -z "$(find . -name '.git-secret-hide.*' -print)" ]
  [ ! -e "$TEST_SECOND_FILENAME" ]
  [ -s "$(_get_encrypted_filename "$TEST_SECOND_FILENAME")" ]

  run git secret hide -F -m
  [ "$status" -eq 0 ]
  grep -Fq "1 of 2 files are hidden." <<< "$output"
}


@test "hide safety: hide -c keeps ciphertext when plaintext is missing" {
  set_state_secret_hide
  local encrypted
  encrypted=$(_get_encrypted_filename "$FILE_TO_HIDE")
  cp "$encrypted" "$BATS_TEST_TMPDIR/original"
  rm "$FILE_TO_HIDE"

  run git secret hide -c
  [ "$status" -ne 0 ]
  cmp "$encrypted" "$BATS_TEST_TMPDIR/original"
}
