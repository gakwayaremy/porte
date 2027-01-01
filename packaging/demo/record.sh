#!/bin/bash
# Runs inside the container: invents the screens, drives Porte and records it.
# Nothing here comes from a real machine.
set -euo pipefail
font=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
mono=/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf
bold=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf

# The other computer, behind a real sshd.
mkdir -p /run/sshd ~/.ssh ~/.config/porte
ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
cp ~/.ssh/id_ed25519.pub ~/.ssh/authorized_keys
printf 'Host studio\n HostName 127.0.0.1\n StrictHostKeyChecking no\n LogLevel ERROR\n' > ~/.ssh/config
/usr/sbin/sshd

# A design board, a task list and the other computer's desktop.
convert -size 1280x720 xc:'#1e1f26' -fill '#2b2d37' -draw 'rectangle 0,0 1280,56' \
    -font $bold -pointsize 22 -fill white -annotate +28+37 'Design board' \
    -fill '#ff7a59' -draw 'roundrectangle 60,110 460,400 18,18' -fill '#4ecdc4' -draw 'roundrectangle 500,110 900,400 18,18' \
    -fill '#ffd166' -draw 'roundrectangle 940,110 1220,400 18,18' -fill '#3a3d4a' -draw 'roundrectangle 60,440 1220,660 18,18' \
    -fill white -pointsize 30 -annotate +90+170 'Landing page' -annotate +530+170 'Mobile' -annotate +970+170 'Icons' \
    -pointsize 20 -fill '#c9ccd8' -annotate +90+490 'Notes: larger headline, one button, more room around the price.' /tmp/design.png
convert -size 1280x720 xc:'#f4f1ea' -fill '#2f4858' -draw 'rectangle 0,0 1280,56' \
    -font $bold -pointsize 22 -fill white -annotate +28+37 'Today' \
    -fill '#222222' -font $bold -pointsize 34 -annotate +80+130 'Release checklist' -font $font -pointsize 26 \
    -annotate +130+200 'Write the announcement' -annotate +130+270 'Record the demo' -annotate +130+340 'Update the docs' -annotate +130+410 'Reply to feedback' \
    -fill none -stroke '#2f4858' -strokewidth 3 -draw 'roundrectangle 80,176 108,204 5,5' -draw 'roundrectangle 80,246 108,274 5,5' \
    -draw 'roundrectangle 80,316 108,344 5,5' -draw 'roundrectangle 80,386 108,414 5,5' /tmp/notes.png
convert -size 1280x720 gradient:'#243b55-#141e30' -font $bold -pointsize 30 -fill '#8fa8d0' -annotate +40+60 'studio (another computer)' /tmp/studio.png
convert -size 1280x720 gradient:'#1b2233-#0f131d' -font $bold -pointsize 26 -fill '#5b8cff' -annotate +40+60 'Your screen' /tmp/main.png
convert /tmp/design.png /tmp/main.png /tmp/notes.png +append /tmp/desk.png

Xvfb :99 -screen 0 3840x720x24 -noreset >/dev/null 2>&1 &
Xvfb :98 -screen 0 1280x720x24 -noreset >/dev/null 2>&1 &
sleep 1.5
export DISPLAY=:98
feh --no-fehbg --bg-fill /tmp/studio.png
xterm -geometry 60x10+260+200 -fa 'DejaVu Sans Mono' -fs 18 -bg '#10131a' -fg '#9ef0a0' -title studio -e bash -c 'printf "studio $ "; exec cat' &
/out/porte >/dev/null 2>/tmp/studio.log &
export DISPLAY=:99
xrandr --setmonitor DESIGN 1280/338x720/190+0+0 screen
xrandr --setmonitor MAIN 1280/338x720/190+1280+0 none
xrandr --setmonitor NOTES 1280/338x720/190+2560+0 none
openbox >/dev/null 2>&1 &
sleep 1
feh --no-fehbg --no-xinerama --bg-tile /tmp/desk.png
echo studio > ~/.config/porte/remotes
xdotool mousemove 1900 400
/out/porte >/dev/null 2>/tmp/porte.log &
sleep 5
window=$(xdotool search --name '^Porte$' | tail -n 1)
xdotool windowsize "$window" 1240 660
xdotool windowmove "$window" 1290 10
sleep 2

# Where the window's own top left corner is on screen. The window manager's
# frame makes the reported geometry unreliable, so ask the pointer.
xdotool mousemove --window "$window" 0 0
eval "$(xdotool getmouselocation --shell)"
left=$X top=$Y
xdotool mousemove 1900 400

tiles() { grep '^tile ' /tmp/porte.log | tail -n "$1"; }
# Moves the pointer there the way a hand would, in screen coordinates.
glide() {
    local X Y SCREEN WINDOW
    eval "$(xdotool getmouselocation --shell)"
    for i in $(seq 1 28); do
        t=$(awk -v i=$i 'BEGIN { p = i / 28; print p * p * (3 - 2 * p) }')
        xdotool mousemove $(awk -v a=$X -v b=$Y -v c=$1 -v d=$2 -v t=$t 'BEGIN { printf "%d %d", a + (c - a) * t, b + (d - b) * t }')
        sleep 0.018
    done
}
# A point of a tile, as shares of its width and height.
spot() {
    echo "$1" | awk -v X=$left -v Y=$top -v fx=$2 -v fy=$3 '{ printf "%d %d", X + $4 + $6 * fx, Y + $5 + $7 * fy }'
}
start=
mark() { echo "$(awk -v a=$start -v b=$(date +%s.%N) 'BEGIN { printf "%.2f", b - a }') $*" >> /tmp/marks; }

mapfile -t t < <(tiles 3)
ffmpeg -loglevel error -y -f x11grab -framerate 30 -video_size 3840x720 -i :99 -f x11grab -framerate 30 -video_size 1280x720 -i :98 \
    -filter_complex "color=c=0x0b0d12:s=1920x1080:r=30[bg];[0:v]split=3[a][b][c];[a]crop=1280:720:1280:0,scale=1152:648[main];[b]crop=1280:720:0:0,scale=600:338[d];[c]crop=1280:720:2560:0,scale=600:338[n];[1:v]scale=600:338[r];[bg][main]overlay=384:20[x];[x][d]overlay=30:712[y];[y][n]overlay=660:712[z];[z][r]overlay=1290:712" \
    -c:v libx264 -preset veryfast -crf 16 -pix_fmt yuv420p /tmp/raw.mp4 </dev/null 2>/tmp/ffmpeg.log &
start=$(date +%s.%N)
mark "Your other screens, in one window"
sleep 3

mark "Click a screen and your pointer is there"
glide $(spot "${t[0]}" 0.30 0.35); sleep 0.5; xdotool click 1; sleep 0.8
glide 760 520; sleep 1

mark "Ctrl+Alt+P brings it back"
xdotool key ctrl+alt+p; sleep 2

mark "Right-click to see one screen on its own"
glide $(spot "${t[1]}" 0.5 0.5); sleep 0.4; xdotool click 3; sleep 2.2; xdotool key Escape; sleep 1.5

mark "Another computer, over SSH: click to control it"
glide $(spot "${t[2]}" 0.5 0.5); sleep 0.5; xdotool click 1; sleep 1.5
mapfile -t big < <(tiles 1)
glide $(spot "${big[0]}" 0.42 0.42); sleep 0.5; xdotool click 1; sleep 0.5
mark "Your mouse and keyboard work over there"
xdotool type --delay 110 'hello from the other computer'; sleep 1.5

mark "Click the bar to come back"
glide $(spot "${big[0]}" 0.25 1.04); sleep 0.6; xdotool click 1; sleep 2.5
mark "Porte: see the screen you're reaching for"
sleep 1.5
pkill -INT ffmpeg; wait %% 2>/dev/null || sleep 2
sleep 1
cp /tmp/marks /out/marks.txt
cp /tmp/porte.log /out/porte.log

# Captions and screen names go on afterwards, timed by the marks.
draw="drawtext=fontfile=$font:text='Screen 2':fontsize=22:fontcolor=0x8a93a8:x=30:y=1058"
draw="$draw,drawtext=fontfile=$font:text='Screen 3':fontsize=22:fontcolor=0x8a93a8:x=660:y=1058"
draw="$draw,drawtext=fontfile=$font:text='Another computer':fontsize=22:fontcolor=0x8a93a8:x=1290:y=1058"
mapfile -t marks < /tmp/marks
for i in "${!marks[@]}"; do
    from=${marks[$i]%% *}; words=${marks[$i]#* }
    to=999; [ $((i + 1)) -lt ${#marks[@]} ] && to=${marks[$((i + 1))]%% *}
    printf '%s' "$words" > /tmp/words$i
    draw="$draw,drawtext=fontfile=$bold:textfile=/tmp/words$i:fontsize=30:fontcolor=white:box=1:boxcolor=0x2a4a9a@0.92:boxborderw=14:x=(w-tw)/2:y=664:enable='between(t,$from,$to)'"
done
ffmpeg -loglevel error -y -i /tmp/raw.mp4 -vf "$draw" -c:v libx264 -preset slow -crf 20 -pix_fmt yuv420p -movflags +faststart /out/porte-demo.mp4
ffmpeg -loglevel error -y -i /out/porte-demo.mp4 -vf "fps=10,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=3" /out/porte-demo.gif
ffmpeg -loglevel error -y -ss 2 -i /out/porte-demo.mp4 -frames:v 1 -update 1 /out/porte.png
