#!/usr/bin/env bash

# `SECRETS_PROJECT_ROOT` must be set before running the script.
# If GNU parallel is installed, test files run at the same time, each in a
# directory of its own. The environment variable `SECRETS_TEST_JOBS` sets
# how many files run at once; it is passed to GNU parallel's `--jobs`:
#   unset  one per CPU (`100%`)
#   4      four at a time
#   50%    half as many as there are CPUs
#   +2     two more than there are CPUs (`-2`: two fewer)
#   1      no GNU parallel: all files run in one bats run, as when
#          GNU parallel is not installed
# With arguments, runs bats on those test files only.

set -e

run_tests() (
  # Runs bats on the given test files in a new directory of their own,
  # so that runs at the same time can't interfere with each other.
  # Keep it short: gpg-agent's socket paths inside it have a length limit.
  run_dir=$(mktemp -d /tmp/git-secret-test.XXXXXX)
  trap 'rm -rf "${run_dir}"' EXIT
  test_dir="${run_dir}/this dir has spaces"

  mkdir -p "${test_dir}"
  echo "# created dir: ${test_dir}"

  chmod 0700 "${test_dir}"
  cd "$test_dir"

  # test with non-standard SECRETS_DIR (normally .gitsecret)
  # and SECRETS_EXTENSION (normally .secret)
  export SECRETS_DIR='.gitsec'
  export SECRETS_EXTENSION='.sec'

  export TMPDIR="$test_dir"
  echo "# TMPDIR is $TMPDIR"

  # bats expects diagnostic lines to be sent to fd 3, matching regex '^# '
  #  (IE, like: `echo '# message here' >&3`).
  # bats ... 3>&1 shows diagnostic output
  bats "$@" 3>&1
)

if [[ $# -eq 0 && "${SECRETS_TEST_JOBS:-}" != 1 ]] &&
   parallel --version 2>/dev/null | grep -q 'GNU parallel'; then
  echo "# running test files with GNU parallel"
  # Largest files first, so that the last ones to start are short.
  # parallel prints each file's output when it is done,
  # and exits non-zero if any file fails.
  grep -c '^@test' "${SECRETS_PROJECT_ROOT}"/tests/*.bats |
    sort -t: -k2 -rn | sed 's/:[0-9]*$//' |
    parallel --will-cite --jobs "${SECRETS_TEST_JOBS:-100%}" "${BASH:-bash}" "$0" {}
  exit
fi

run_tests "${@:-${SECRETS_PROJECT_ROOT}/tests}"
