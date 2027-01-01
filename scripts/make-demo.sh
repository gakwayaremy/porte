#!/bin/bash
# Records the demo in docs/media from invented screens, in Docker. Run
# scripts/make-linux.sh first; it builds the app this records.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -x dist/linux/porte ] || { echo "run scripts/make-linux.sh first"; exit 1; }
rm -rf dist/demo
mkdir -p docs/media dist/demo
docker build -q -t porte-demo packaging/demo
docker run --rm --init --shm-size=1g \
    -v "$PWD/packaging/demo:/demo:ro" \
    -v "$PWD/dist/linux/porte:/usr/local/lib/porte-run:ro" \
    -v "$PWD/assets/icons/png/256x256.png:/demo-icon.png:ro" \
    -v "$PWD/dist/demo:/out" porte-demo bash -c '
        bash /demo/record.sh
        PYTHONDONTWRITEBYTECODE=1 python3 /demo/compose.py /out
        # The README cannot play video, so it gets a smaller moving picture.
        ffmpeg -loglevel error -y -i /out/porte-demo.mp4 -vf "fps=8,scale=760:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=160:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" /out/porte-demo.gif'
cp dist/demo/porte-demo.mp4 dist/demo/porte-demo.gif dist/demo/porte.png docs/media/
ls -l docs/media
