# syntax=docker/dockerfile:1
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS base

ARG TARGETARCH

SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ARG LLVM_VERSION=20
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build git gcovr cppcheck python3 \
        clang-${LLVM_VERSION} clang-tidy-${LLVM_VERSION} clang-format-${LLVM_VERSION} \
        lld-${LLVM_VERSION} libclang-rt-${LLVM_VERSION}-dev \
        openocd gdb-multiarch ca-certificates curl xz-utils \
 && rm -rf /var/lib/apt/lists/* \
 && for tool in clang clang++ clang-tidy clang-format ld.lld; do \
        ln -s "/usr/bin/${tool}-${LLVM_VERSION}" "/usr/local/bin/${tool}"; \
    done

ARG ARM_TC_VERSION=15.2.rel1
ARG ARM_TC_SHA256_amd64=597893282ac8c6ab1a4073977f2362990184599643b4c5ee34870a8215783a16
ARG ARM_TC_SHA256_arm64=d061559d814b205ed30c5b7c577c03317ec447ca51cd5a159d26b12a5bbeb20c
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) host=x86_64;  sum="${ARM_TC_SHA256_amd64}" ;; \
      arm64) host=aarch64; sum="${ARM_TC_SHA256_arm64}" ;; \
      *) echo "architecture non supportée : ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    url="https://developer.arm.com/-/media/Files/downloads/gnu/${ARM_TC_VERSION}/binrel/arm-gnu-toolchain-${ARM_TC_VERSION}-${host}-arm-none-eabi.tar.xz"; \
    curl -fsSL -o /tmp/tc.tar.xz "${url}"; \
    echo "${sum}  /tmp/tc.tar.xz" | sha256sum -c -; \
    mkdir -p /opt/arm-toolchain; \
    tar -xJf /tmp/tc.tar.xz -C /opt/arm-toolchain --strip-components=1; \
    rm /tmp/tc.tar.xz
ENV PATH="/opt/arm-toolchain/bin:${PATH}"

RUN useradd --create-home --uid 1001 builder
USER 1001
WORKDIR /src