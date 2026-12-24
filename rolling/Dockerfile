# Dockerizing a base images with:
#
#   - Ubuntu rolling
#
# Build:    docker build -t exoplatform/ubuntu:rolling -f rolling/Dockerfile .   (from the repository root)
#
# Run:      docker run -ti exoplatform/ubuntu:rolling

FROM  ubuntu:rolling
LABEL maintainer="eXo Platform <docker@exoplatform.com>"

ENV TINI_VERSION=v0.19.0
ENV TINI_GPG_KEY=595E85A6B1B4779EA4DAAEC70B588DFF0527A9B7
ENV GOSU_VERSION=1.19-go1.27.5
# SHA-256 of the questdb/gosu release binaries: the fork publishes no signature
ENV GOSU_SHA256_AMD64=257596f563a3c6f83fc108f274c6634f68287248c42a2c086c79d7dda5c2acca
ENV GOSU_SHA256_ARM64=a2e1ab57af8879356040207df3e03125d60fa9af885d236d67cf27bb0e9810ef

ENV TERM=xterm \
    DEBIAN_FRONTEND=noninteractive

WORKDIR /tmp

# Install base packages
# --force-confold: do not modify the current configuration file, the new version is installed with a .dpkg-dist suffix. With this option alone, even configuration
#   files that you have not modified are left untouched. You need to combine it with
# --force-confdef to let dpkg overwrite configuration files that you have not modified.
ENV _APT_OPTIONS="-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
RUN apt-get -qq update \
  && apt-get -qq -y install ${_APT_OPTIONS} lsb-release \
  && apt-get -qq update \
  && apt-get -qq -y upgrade ${_APT_OPTIONS} \
  && apt-get -qq -y install ${_APT_OPTIONS} \
    wget \
    curl \
    netcat-traditional \
    unzip \
    gpg \
    gnupg2 \
    apt-transport-https \
    locales \
    expect \
    htop \
  && locale-gen en_US.UTF-8 \
  && apt-get -qq -y autoremove \
  && apt-get -qq -y clean \
  && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8

# GPG settings
RUN mkdir ~/.gnupg && chmod 700 ~/.gnupg && echo "disable-ipv6" >> ~/.gnupg/dirmngr.conf

# Installing Tini
RUN set -ex \
    && ( \
        gpg2 --keyserver hkp://pool.sks-keyservers.net --recv-keys ${TINI_GPG_KEY} \
        || gpg2 --keyserver keyserver.ubuntu.com          --recv-keys ${TINI_GPG_KEY} \
    )

RUN set -ex \
    && wget -nv -O /usr/local/bin/tini https://github.com/krallin/tini/releases/download/${TINI_VERSION}/tini-$(dpkg --print-architecture) \
    && wget -nv -O /usr/local/bin/tini.asc https://github.com/krallin/tini/releases/download/${TINI_VERSION}/tini-$(dpkg --print-architecture).asc \
    && gpg --verify /usr/local/bin/tini.asc \
    && chmod +x /usr/local/bin/tini

# Installing Gosu, its checksum verified against the pinned value of its architecture
RUN set -ex \
    && GOSU_ARCH=$(dpkg --print-architecture) \
    && case "${GOSU_ARCH}" in \
         amd64) GOSU_SHA256="${GOSU_SHA256_AMD64}" ;; \
         arm64) GOSU_SHA256="${GOSU_SHA256_ARM64}" ;; \
         *) echo "Unsupported architecture: ${GOSU_ARCH}"; exit 1 ;; \
       esac \
    && curl -fsS -o /usr/local/bin/gosu -L "https://github.com/questdb/gosu/releases/download/${GOSU_VERSION}/gosu-${GOSU_ARCH}" \
    && echo "${GOSU_SHA256}  /usr/local/bin/gosu" | sha256sum -c - \
    && chmod +x /usr/local/bin/gosu \
    && gosu --version \
    && gosu nobody true

# Installing wait-for-it.sh utility
COPY common/wait-for-it.sh /usr/local/bin/
RUN chown root:root /usr/local/bin/wait-for-it.sh \
    && chmod +x /usr/local/bin/wait-for-it.sh \
    && ln -s /usr/local/bin/wait-for-it.sh /usr/local/bin/wait-for.sh \
    && ln -s /usr/local/bin/wait-for-it.sh /usr/local/bin/wait-for

# Create needed directories
ENV DOWNLOAD_DIR=/srv/downloads
RUN mkdir -p "${DOWNLOAD_DIR}" && chmod -R 777 "${DOWNLOAD_DIR}"

# Add some aliases
RUN echo "alias ll='ls -al --color'" > /etc/profile.d/aliases.sh \
    echo "alias rm='rm -i'" >> /etc/profile.d/aliases.sh

# Configure htop for root user
RUN mkdir -p /root/.config/htop
COPY common/htoprc.conf /root/.config/htop/htoprc
RUN chown root:root /root/.config/htop/htoprc

ENTRYPOINT ["/usr/local/bin/tini", "--"]
CMD [ "bash" ]