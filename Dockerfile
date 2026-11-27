FROM ubuntu:22.04

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    bc build-essential ca-certificates cmake curl file git less locales \
    ninja-build openssh-client pkg-config python3 rsync sudo unzip vim-tiny wget zip \
    && rm -rf /var/lib/apt/lists/* \
    && locale-gen en_US.UTF-8

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8

ARG USER_NAME=dev
ARG USER_ID=1000
ARG GROUP_ID=1000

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
