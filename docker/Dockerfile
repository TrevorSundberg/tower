# The complete Linux recipe (internal.sh, .githooks/pre-commit) runs in this image.
FROM node:22-bookworm-slim AS node
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates clang-19 cmake curl gcc g++ git jq libclang-rt-19-dev make \
    llvm-19-dev lld-19 gcc-aarch64-linux-gnu libc6-dev-arm64-cross ninja-build python3 qemu-user spirv-cross spirv-tools wine wine64 xz-utils \
    && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/ /usr/local/
RUN npx --yes playwright@1.65.1 install-deps chromium \
    && rm -rf /var/lib/apt/lists/* /root/.npm
ENV PATH="/usr/lib/llvm-19/bin:${PATH}"

# The commit hook keeps verified build inputs with rsync and checks receipts with ssh-keygen.
RUN apt-get update && apt-get install -y --no-install-recommends openssh-client rsync \
    && rm -rf /var/lib/apt/lists/*
# Jenkins' Node for the editor checks, at the path the hook requires.
ARG EDITOR_NODE=node-v22.23.5-linux-x64
RUN curl -fsSL "https://nodejs.org/dist/v22.23.5/${EDITOR_NODE}.tar.xz" -o /tmp/node.tar.xz \
    && echo "cdeb8670a0c81f51b4dc4ac61919f9b1ad917b304bf8221eb939570663d240f8  /tmp/node.tar.xz" | sha256sum -c - \
    && tar -xJf /tmp/node.tar.xz -C /opt && rm /tmp/node.tar.xz && "/opt/${EDITOR_NODE}/bin/node" --version
# An ordinary account with a cache that a new volume can take over, and the machine ID that the hook records.
RUN useradd --create-home --uid 1001 --shell /bin/bash tower \
    && install -d -o tower -g tower /home/tower/.cache \
    && od -An -N16 -tx1 /dev/urandom | tr -d ' \n' > /etc/machine-id
USER tower
ENV HOME=/home/tower npm_config_cache=/home/tower/.cache/npm
WORKDIR /home/tower
