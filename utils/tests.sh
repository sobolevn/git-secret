#!/usr/bin/env bash

# `SECRETS_PROJECT_ROOT` must be set before running the script.
# If GNU parallel is installed, test files run at the same time, each in a
# directory of its own; `TEST_JOBS` sets how many (default: one per CPU).
# Without GNU parallel, or with `TEST_JOBS=1`, all files run in one bats run.
# With arguments, runs bats on those test files only.

set -e

function run_tests {
  # Runs bats on the given test files in a new directory of their own,
  # so that runs at the same time can't interfere with each other.
  # Keep it short: gpg-agent's socket paths inside it have a length limit.
  local run_dir
  run_dir=$(mktemp -d /tmp/git-secret-test.XXXXXX)
  # shellcheck disable=SC2064
  trap "rm -rf '${run_dir}'" EXIT
  local test_dir="${run_dir}/this dir has spaces"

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
}

if [[ $# -gt 0 ]]; then
  ( run_tests "$@" )
  exit
fi

if [[ "${TEST_JOBS:-}" == 1 ]] ||
   ! parallel --version 2>/dev/null | grep -q 'GNU parallel'; then
  ( run_tests "${SECRETS_PROJECT_ROOT}/tests" )
  exit
fi

echo "# running test files with GNU parallel"
# Largest files first, so that the last ones to start are short.
# parallel prints each file's output when it is done,
# and exits non-zero if any file fails.
for file in "${SECRETS_PROJECT_ROOT}"/tests/*.bats; do
  echo "$(grep -c '^@test' "$file") $file"
done | sort -rn | cut -d' ' -f2- | \
  parallel --will-cite --jobs "${TEST_JOBS:-100%}" "${BASH:-bash}" "$0" {}
