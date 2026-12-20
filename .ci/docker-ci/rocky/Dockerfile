FROM rockylinux:8

LABEL maintainer="mail@sobolevn.me"
LABEL vendor="git-secret team"

RUN dnf -y update \
  # GNU parallel, which runs the test files in parallel, is in EPEL:
  && dnf install -y epel-release \
  && dnf install -y \
    # Direct dependencies:
    bash \
    gawk \
    git \
    gnupg \
    # Assumed to be present:
    diffutils \
    file \
    findutils \
    procps \
    make \
    # Runs the test files in parallel:
    parallel \
  && dnf clean all \
  && rm -rf /var/cache/yum
