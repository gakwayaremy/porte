#!/bin/bash
# Runs inside the container: invents the screens, drives Porte and records it.
# Nothing here comes from a real machine. The picture is put together
# afterwards by compose.py.
set -euo pipefail

# The pages, with an empty story to add to.
cp -r /demo/screens /tmp/screens
echo 'window.STATE = []' > /tmp/screens/state.js
happens() { echo "STATE.push('$1')" >> /tmp/screens/state.js; }

# A page on a screen, as one window without a frame.
page() { # name x y width height
    google-chrome --no-sandbox --test-type --no-first-run --disable-gpu --hide-scrollbars --password-store=basic \
        --user-data-dir=/tmp/chrome-$1 --force-device-scale-factor=1.1 --allow-file-access-from-files \
        --window-position=$2,$3 --window-size=$4,$5 --app=file:///tmp/screens/$1.html >/dev/null 2>&1 &
}

# The other computer, behind a real sshd.
mkdir -p /run/sshd ~/.ssh ~/.config/porte ~/.config/openbox
ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
cp ~/.ssh/id_ed25519.pub ~/.ssh/authorized_keys
printf 'Host studio\n HostName 127.0.0.1\n StrictHostKeyChecking no\n LogLevel ERROR\n' > ~/.ssh/config
/usr/sbin/sshd
install -m 755 /demo/publish /usr/local/bin/publish
printf "PS1='\\\\[\\\\e[36m\\\\]studio\\\\[\\\\e[0m\\\\] ~/marigold $ '\n" > /tmp/bashrc

# Chrome's windows are the screens' own desktops, so they get no frame.
sed 's|</applications>|<application class="Google-chrome*"><decor>no</decor></application></applications>|' /etc/xdg/openbox/rc.xml > ~/.config/openbox/rc.xml

Xvfb :99 -screen 0 4800x900x24 -noreset >/dev/null 2>&1 &
Xvfb :98 -screen 0 1600x900x24 -noreset >/dev/null 2>&1 &
sleep 1.5

export DISPLAY=:98
convert -size 1600x900 gradient:'#123a3d-#0a1a22' /tmp/studio.png
feh --no-fehbg --bg-fill /tmp/studio.png
xterm -geometry 74x18+130+130 -fa 'JetBrains Mono' -fs 19 -bg '#0d1117' -fg '#dfe7f2' -title 'studio: terminal' -e bash --rcfile /tmp/bashrc &
openbox >/dev/null 2>&1 &
/usr/local/lib/porte-run >/dev/null 2>/tmp/studio.log &

export DISPLAY=:99
xrandr --setmonitor CHAT 1600/423x900/238+0+0 screen
xrandr --setmonitor MAIN 1600/423x900/238+1600+0 none
xrandr --setmonitor SITE 1600/423x900/238+3200+0 none
openbox >/dev/null 2>&1 &
sleep 1
page chat 0 0 1600 900
page home 1600 0 1600 900
page site 3200 0 1600 900
sleep 6
for p in "Huddle 0" "Desk 1600" "Pagecraft 3200"; do
    w=$(timeout 40 xdotool search --sync --name "^${p% *}$" | tail -n 1)
    xdotool windowsize "$w" 1600 900 windowmove "$w" ${p#* } 0
done

echo studio > ~/.config/porte/remotes
xdotool mousemove 2400 450
/usr/local/lib/porte-run >/dev/null 2>/tmp/porte.log &
sleep 5
window=$(xdotool search --name '^Porte$' | tail -n 1)
xdotool windowsize "$window" 1480 780
xdotool windowmove "$window" 1660 40
sleep 3
# Where the window's own top left corner is on screen. The window manager's
# frame makes the reported geometry unreliable, so ask the pointer.
xdotool mousemove --window "$window" 0 0
eval "$(xdotool getmouselocation --shell)"
left=$X top=$Y
xdotool mousemove 2750 700

tiles() { grep '^tile ' /tmp/porte.log | tail -n "$1"; }
spot() { # tile, share across, share down
    echo "$1" | awk -v X=$left -v Y=$top -v fx=$2 -v fy=$3 '{ printf "%d %d", X + $4 + $6 * fx, Y + $5 + $7 * fy }'
}
# Moves the pointer the way a hand would.
glide() {
    local X Y SCREEN WINDOW
    eval "$(xdotool getmouselocation --shell)"
    for i in $(seq 1 26); do
        xdotool mousemove $(awk -v i=$i -v a=$X -v b=$Y -v c=$1 -v d=$2 'BEGIN { p = i / 26; t = p * p * (3 - 2 * p); printf "%d %d", a + (c - a) * t, b + (d - b) * t - 40 * p * (1 - p) }')
        sleep 0.016
    done
}
mark() { echo "$(date +%s.%N)|$1|${2:-}|${3:-}" >> /tmp/marks; }
click() { mark click "$1"; xdotool click "$1"; }
type_() { xdotool type --delay ${2:-75} "$1"; }

# Where both pointers are, many times a second.
( while true; do
    a=$(DISPLAY=:99 xdotool getmouselocation); b=$(DISPLAY=:98 xdotool getmouselocation)
    echo "$(date +%s.%N) $a $b" >> /tmp/pointer
    sleep 0.015
done ) &
pointer=$!

mapfile -t t < <(tiles 3)
grab="-f x11grab -draw_mouse 0 -framerate 30"
ffmpeg -hide_banner -y $grab -video_size 4800x900 -i :99 -c:v libx264 -preset ultrafast -crf 14 -pix_fmt yuv420p /tmp/desk.mkv </dev/null 2>/tmp/desk.log &
desk=$!
ffmpeg -hide_banner -y $grab -video_size 1600x900 -i :98 -c:v libx264 -preset ultrafast -crf 14 -pix_fmt yuv420p /tmp/studio.mkv </dev/null 2>/tmp/studio-ff.log &
studio=$!
sleep 1

mark camera all "9:42. Launch is at 10. Three screens, and a computer in the next room."
sleep 2.2; happens typing; sleep 1.2
happens ping
mark camera all "Something just landed on your left screen"
sleep 1.6
mark camera main "Porte shows it right where you're looking"
sleep 2.6

mark camera main "Click the message box you can see..."
glide $(spot "${t[0]}" 0.60 0.86); sleep 0.5; click 1
mark camera chat "...and your pointer is already there"
sleep 1.1; click 1; sleep 0.3
type_ "On it. Two minutes."; sleep 0.4; xdotool key Return; sleep 1.2

mark camera main "Ctrl+Alt+P brings you back"
mark key "Ctrl + Alt + P"; xdotool key ctrl+alt+p; sleep 1.8

mark camera main "Now the price. Click straight into the field"
# The price field's place in the site screen, as shares of the tile.
glide $(spot "${t[1]}" 0.14 0.295); sleep 0.5; click 1
mark camera site "Change it, watch the page update"
sleep 1; xdotool mousemove_relative 0 0; xdotool click --repeat 3 --delay 60 1; sleep 0.4
type_ '$14' 220; sleep 2.2

mark key "Ctrl + Alt + P"; xdotool key ctrl+alt+p; sleep 0.5
mark camera desk "The publish button lives on another computer"
sleep 0.6
glide $(spot "${t[2]}" 0.5 0.5); sleep 0.5; click 1; sleep 1.4
mapfile -t big < <(tiles 1)
mark camera remote "Same click, over SSH. Your keyboard works there too"
glide $(spot "${big[0]}" 0.45 0.45); sleep 0.5; click 1; sleep 0.5
type_ "publish" 130; sleep 0.4; xdotool key Return; sleep 3.6

mark camera main "Click the bar to come home"
glide $(spot "${big[0]}" 0.25 1.04); sleep 0.6; click 1; sleep 1
mark camera all "9:44. Fixed, published, and you never left your chair"
happens thanks
sleep 1.6
mark camera chat "9:44. Fixed, published, and you never left your chair"
sleep 2.8
mark end
sleep 3.5

kill -INT $desk $studio; wait $desk $studio 2>/dev/null || true
kill $pointer
cp /tmp/marks /tmp/pointer /tmp/porte.log /tmp/desk.log /tmp/studio-ff.log /tmp/desk.mkv /tmp/studio.mkv /out/

# The desk the screens sit on.
google-chrome --no-sandbox --test-type --headless=new --disable-gpu --hide-scrollbars --user-data-dir=/tmp/chrome-scene \
    --window-size=5900,3500 --screenshot=/out/scene.png file:///tmp/screens/scene.html >/dev/null 2>&1
