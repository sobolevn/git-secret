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
