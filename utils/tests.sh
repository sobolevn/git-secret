#!/usr/bin/env bash

# `SECRETS_PROJECT_ROOT` must be set before running the script.

set -e

# A new directory for each run, so that runs can't interfere with each other.
# Keep it short: gpg-agent's socket paths inside it have a length limit.
RUN_DIR=$(mktemp -d /tmp/git-secret-test.XXXXXX)
trap 'rm -rf "${RUN_DIR}"' EXIT
TEST_DIR="${RUN_DIR}/this dir has spaces"

mkdir -p "${TEST_DIR}"
echo "# created dir: ${TEST_DIR}"

chmod 0700 "${TEST_DIR}"
(
    cd "$TEST_DIR"

    # test with non-standard SECRETS_DIR (normally .gitsecret)
    # and SECRETS_EXTENSION (normally .secret)
    export SECRETS_DIR='.gitsec'
    export SECRETS_EXTENSION='.sec'

    export TMPDIR="$TEST_DIR"
    echo "# TMPDIR is $TMPDIR"

    # bats expects diagnostic lines to be sent to fd 3, matching regex '^# '
    #  (IE, like: `echo '# message here' >&3`).
    # bats ... 3>&1 shows diagnostic output
    bats "${SECRETS_PROJECT_ROOT}/tests" 3>&1
)
