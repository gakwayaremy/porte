#!/bin/bash
# Records the demo in docs/media from invented screens, in Docker. Run
# scripts/make-linux.sh first; it builds the app this records.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -x dist/linux/porte ] || { echo "run scripts/make-linux.sh first"; exit 1; }
mkdir -p docs/media dist/demo
docker build -q -t porte-demo packaging/demo
docker run --rm --init -v "$PWD/packaging/demo:/demo:ro" -v "$PWD/dist/linux/porte:/usr/local/lib/porte:ro" -v "$PWD/dist/demo:/out" porte-demo \
    bash -c 'cp /usr/local/lib/porte /out/porte && bash /demo/record.sh'
cp dist/demo/porte-demo.mp4 dist/demo/porte-demo.gif dist/demo/porte.png docs/media/
ls -l docs/media
