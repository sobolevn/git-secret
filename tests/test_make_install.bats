#!/usr/bin/env bats

@test "install from clean sources and uninstall from DESTDIR" {
  local source_dir="$BATS_TEST_TMPDIR/source"
  local stage="$BATS_TEST_TMPDIR/stage"
  mkdir "$source_dir"
  cd "$SECRETS_PROJECT_ROOT"
  cp -R Makefile src man utils "$source_dir/"
  cd "$source_dir"

  make install DESTDIR="$stage" PREFIX=/usr
  [ -x "$stage/usr/bin/git-secret" ]
  cmp git-secret "$stage/usr/bin/git-secret"
  for page in man/man1/*.1 man/man7/*.7; do
    cmp "$page" "$stage/usr/share/$page"
  done

  make uninstall DESTDIR="$stage" PREFIX=/usr
  [ -z "$(find "$stage" -type f)" ]
}


@test "parallel 'make clean build' produces a complete git-secret" {
  # See #970: with 'make -j', 'clean' could delete the file between
  # 'build' steps, leaving a git-secret without GITSECRET_VERSION.
  local source_dir="$BATS_TEST_TMPDIR/source"
  mkdir "$source_dir"
  cd "$SECRETS_PROJECT_ROOT"
  cp -R Makefile src "$source_dir/"
  cd "$source_dir"

  local expected
  expected=$(bash -c 'source src/version.sh; echo "$GITSECRET_VERSION"')

  local i
  for i in 1 2 3 4 5; do
    make -j4 clean build
    [ "$(./git-secret --version)" = "$expected" ]
  done
}
