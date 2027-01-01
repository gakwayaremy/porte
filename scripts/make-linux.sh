#!/bin/bash
# Tests, builds and runs the X11 end-to-end check in Docker. x86_64 only.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist/linux
docker build -q -t porte-linux:amd64 packaging/linux
docker run --rm --init -v "$PWD:/src:ro" -v "$PWD/dist/linux:/out" -v porte-blood-cache:/root/.cache/blood porte-linux:amd64 bash -euc '
    cp -r /src/. /work; cd /work
    blood test
    # A real sshd, so the remote check goes the way users do.
    mkdir -p /run/sshd ~/.ssh
    ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
    cp ~/.ssh/id_ed25519.pub ~/.ssh/authorized_keys
    printf "Host farbox\n HostName 127.0.0.1\n StrictHostKeyChecking no\n" > ~/.ssh/config
    /usr/sbin/sshd
    blood build porte.linux.main --release -o /out/porte
    blood build porte.e2e.main -o /tmp/porte-e2e
    PORTE=/out/porte xvfb-run -a -s "-screen 0 3840x1080x24 -noreset" /tmp/porte-e2e
'
