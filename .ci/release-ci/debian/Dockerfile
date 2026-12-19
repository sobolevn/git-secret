FROM debian:13.3-slim

LABEL maintainer="mail@sobolevn.me"
LABEL vendor="git-secret team"

ENV DEBIAN_FRONTEND='noninteractive'

RUN apt-get update \
  && apt-get install --no-install-recommends -y \
    # Required to work with https-based repos and custom signed packages:
    apt-transport-https \
    ca-certificates \
    # Required for our install script:
    gnupg \
    sudo \
    wget \
  # Cleaning cache:
  && apt-get purge -y --auto-remove -o APT::AutoRemove::RecommendsImportant=false \
  && apt-get clean -y && rm -rf /var/lib/apt/lists/* \
  && useradd --uid 10001 --create-home --groups sudo nonroot \
  && echo '%sudo ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
# Use a consistent non-root UID across test images (hadolint DL3066).
USER 10001
