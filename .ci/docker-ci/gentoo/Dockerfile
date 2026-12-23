FROM gentoo/portage:20261220 AS portage

FROM gentoo/stage3:20261214

LABEL maintainer="mail@sobolevn.me"
LABEL vendor="git-secret team"

# Gentoo's package definitions, needed to install anything:
COPY --from=portage /var/db/repos/gentoo /var/db/repos/gentoo

# Portage's process sandboxes don't work inside 'docker build':
ENV FEATURES="-ipc-sandbox -network-sandbox -pid-sandbox"

# git's default 'keyring' option pulls in a desktop (GTK, X11), and the
# others aren't needed by the tests. git is then compiled from source.
RUN echo 'dev-vcs/git -keyring -perl -rust -webdav' \
    > /etc/portage/package.use/git-secret

# Use Gentoo's prebuilt packages wherever they match, instead of compiling.
# 'getuto' sets up the keys that verify those packages' signatures.
# The '--pretend' run prints which packages are prebuilt ('binary').
RUN getuto \
  && emerge --pretend --getbinpkg --noreplace \
    # Direct dependencies:
    app-crypt/gnupg \
    dev-vcs/git \
    sys-apps/gawk \
    # Assumed to be present:
    dev-build/make \
    sys-apps/diffutils \
    sys-apps/file \
    sys-process/procps \
    # Runs the test files in parallel:
    sys-process/parallel \
  && emerge --getbinpkg --noreplace --quiet-build \
    app-crypt/gnupg \
    dev-vcs/git \
    sys-apps/gawk \
    dev-build/make \
    sys-apps/diffutils \
    sys-apps/file \
    sys-process/procps \
    sys-process/parallel \
  && rm -rf /var/cache/binpkgs/* /var/cache/distfiles/*
