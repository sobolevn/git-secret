FROM archlinux:base-20261213.0.638843

LABEL maintainer="mail@sobolevn.me"
LABEL vendor="git-secret team"

# Update the keyring first, so packages signed by newer packager keys
# verify. Signature checking stays enabled. See #916.
RUN pacman -Sy --needed --noconfirm archlinux-keyring \
  && pacman -Su --needed --noconfirm \
    # Direct dependencies:
    bash \
    gawk \
    git \
    gnupg \
    # Assumed to be present:
    diffutils \
    file \
    make \
    procps \
    # Runs the test files in parallel:
    parallel \
  && pacman -Scc --noconfirm
