# Ferrocene needs glibc 2.39, so 24.04 or newer
FROM ubuntu:24.04

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    bc build-essential ca-certificates cmake curl file git less locales \
    ninja-build openssh-client pkg-config python3 rsync sudo unzip vim-tiny wget zip \
    && rm -rf /var/lib/apt/lists/* \
    && locale-gen en_US.UTF-8

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8

# same archives and checksums as eclipse-score/toolchains_rust v0.10.1.
# The QNX archives repeat the host tools, so only their standard library is taken.
RUN set -eu; \
    release=https://github.com/eclipse-score/ferrocene_toolchain_builder/releases/download/1.3.1; \
    commit=779fbed05ae9e9fe2a04137929d99cc9b3d516fd; \
    mkdir -p /opt/ferrocene; \
    for entry in \
        x86_64-unknown-linux-gnu:6fd7c7053a80463b2bfd24202de02e16959b18ed185c55b738148e9caac42eff \
        aarch64-unknown-nto-qnx800:a8e80da21c6abebfb31063f3815cd3a4bbb5a1466855a12043d7c243ef152715 \
        x86_64-pc-nto-qnx800:655ad0d212baf63f4dd03065735ca55cddadc86cf6bd005aeb19689e348a0023; \
    do \
        target=${entry%:*}; \
        curl -sSfL --retry 3 -o /tmp/ferrocene.tar.gz "$release/ferrocene-$commit-$target.tar.gz"; \
        echo "${entry#*:}  /tmp/ferrocene.tar.gz" | sha256sum -c -; \
        case $target in *qnx*) member=./lib/rustlib/$target ;; *) member=. ;; esac; \
        tar -xzf /tmp/ferrocene.tar.gz -C /opt/ferrocene --no-same-owner "$member"; \
        rm /tmp/ferrocene.tar.gz; \
    done
ENV PATH=/opt/ferrocene/bin:$PATH

# Bazelisk picks the Bazel version from the project's .bazelversion and caches it in /home/qnx
RUN curl -sSfL --retry 3 -o /usr/local/bin/bazel \
        https://github.com/bazelbuild/bazelisk/releases/download/v1.31.0/bazelisk-linux-amd64 \
    && echo "37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1  /usr/local/bin/bazel" | sha256sum -c - \
    && chmod 755 /usr/local/bin/bazel

ARG USER_NAME=dev
ARG USER_ID=1000
ARG GROUP_ID=1000

# the 24.04 image ships a user with uid 1000
RUN userdel --remove ubuntu

# macOS gid 20 (staff) already exists in Ubuntu, so only create missing groups
RUN (getent group "${GROUP_ID}" || groupadd --gid "${GROUP_ID}" "${USER_NAME}") \
    && useradd --uid "${USER_ID}" --gid "${GROUP_ID}" --no-log-init --create-home \
       --home-dir /home/qnx --shell /bin/bash "${USER_NAME}"

COPY --chmod=755 qnx-setup.run /opt/qnx-setup.run
COPY --chmod=755 setup-sdp.sh /usr/local/bin/setup-sdp
COPY --chmod=755 entrypoint.sh /usr/local/bin/qnx-entrypoint
COPY qnx-env.sh /etc/qnx-env.sh
RUN echo '. /etc/qnx-env.sh' >> /etc/bash.bashrc

USER ${USER_NAME}
WORKDIR /home/qnx
ENTRYPOINT ["/usr/local/bin/qnx-entrypoint"]
CMD ["bash"]
