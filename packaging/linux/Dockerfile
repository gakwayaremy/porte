FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git clang lld llvm pkg-config file \
    libx11-dev libxrandr-dev libxrender-dev libxdamage-dev libxtst-dev libxfixes-dev xclip openssh-client openssh-server procps x11-utils \
    xvfb xauth openbox xdotool imagemagick x11-utils x11-xserver-utils feh \
    && rm -rf /var/lib/apt/lists/*
RUN set -eu; \
    curl -fsSL -o /tmp/blood.tar.gz https://github.com/anomalyco/blood/releases/download/v0.0.27/blood-0.0.27-linux-x86_64.tar.gz; \
    echo "cf8ed8424b7a6bf28425c3464ba9f4d4c005bd0a3c424a14df612ece0e28878a  /tmp/blood.tar.gz" | sha256sum -c; \
    mkdir -p /opt/blood; tar -xzf /tmp/blood.tar.gz -C /opt/blood; rm /tmp/blood.tar.gz; \
    ln -s "$(find /opt/blood -type f -name blood -perm -u+x | head -1)" /usr/local/bin/blood; blood --version
WORKDIR /work
