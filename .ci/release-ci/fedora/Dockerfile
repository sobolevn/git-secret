FROM fedora:43

LABEL maintainer="mail@sobolevn.me"
LABEL vendor="git-secret team"

RUN dnf -y update \
  && dnf install -y \
    # Required for our install script:
    wget \
    sudo \
  && dnf clean all \
  && rm -rf /var/cache/yum \
  && adduser --uid 10001 --password='' -m nonroot \
  && echo 'nonroot ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
# Use a consistent non-root UID across test images (hadolint DL3066).
USER 10001
WORKDIR /home/nonroot
