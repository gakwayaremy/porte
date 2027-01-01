# The test image plus what is needed to record the demo.
FROM porte-linux:amd64
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl ffmpeg xterm python3-pil fonts-inter fonts-noto-color-emoji fonts-jetbrains-mono \
    && curl -fsSLo /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb \
    && apt-get install -y --no-install-recommends /tmp/chrome.deb \
    && rm -rf /tmp/chrome.deb /var/lib/apt/lists/*
