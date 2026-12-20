FROM gentoo/portage:20261219 AS portage

FROM gentoo/stage3:20261214

LABEL maintainer="mail@sobolevn.me"
LABEL vendor="git-secret team"

# Gentoo's package definitions, needed to install anything:
COPY --from=portage /var/db/repos/gentoo /var/db/repos/gentoo

# Use Gentoo's prebuilt packages wherever they exist, instead of compiling.
# 'getuto' sets up the keys that verify those packages' signatures.
# The '--pretend' run prints which packages are prebuilt ('binary').
RUN getuto \
  && emerge --pretend --getbinpkg --binpkg-respect-use=n --noreplace \
    # Direct dependencies:
    app-crypt/gnupg \
    dev-vcs/git \
    sys-apps/gawk \
    # Assumed to be present:
    dev-build/make \
    sys-apps/diffutils \
    sys-apps/file \
    sys-process/procps \
  && emerge --getbinpkg --binpkg-respect-use=n --noreplace --quiet-build \
    app-crypt/gnupg \
    dev-vcs/git \
    sys-apps/gawk \
    dev-build/make \
    sys-apps/diffutils \
    sys-apps/file \
    sys-process/procps \
  && rm -rf /var/cache/binpkgs/* /var/cache/distfiles/*
