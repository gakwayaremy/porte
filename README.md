# Porte

**See the screen you're reaching for.**

[Project page](https://gakwayaremy.github.io/porte/)

The TV across the room, the monitor turned away from you, the computer under the
desk: Porte puts them in one window. Click a spot on any of them and you're
working there.

![A work morning with Porte: reply, fix a price and publish from a second computer without leaving the chair](docs/media/porte-demo.gif)

[Watch the demo as a video](docs/media/porte-demo.mp4). The app and the clicks
are real; the people and programs on the screens are invented, and the desk
around them is drawn afterwards. `./scripts/make-demo.sh` records it.

## Is it for you?

Use Porte when you keep losing your pointer on a screen you can't see, or when
you walk over to another machine to click one button.

| If you want to | Use |
| --- | --- |
| see your other screens and jump to a spot on one | Porte |
| slide one mouse between computers that all face you | Deskflow, Input Leap or Synergy |
| reach a computer across the internet | RustDesk or a VNC client |

Porte is small (the Linux app is about 420 KB), needs no account and no server
of ours, and reaches other computers with the SSH you already have.

It is young. It runs on macOS 15, on Linux with X11 and, as a preview, on
Windows. There is no Wayland support yet, and it is built in [Blood](https://github.com/anomalyco/blood), a
language that is itself in early pre-alpha.

## Download

[Mac](https://github.com/gakwayaremy/porte/releases/latest/download/Porte-mac.zip)
(macOS 15 or later),
[Windows](https://github.com/gakwayaremy/porte/releases/latest/download/Porte-windows-x86_64.zip)
(preview, see below) or
[Linux](https://github.com/gakwayaremy/porte/releases/latest/download/porte-linux-x86_64.tar.gz)
(X11, x86_64, Ubuntu 24.04 or Debian 12 or newer). The Mac app isn't signed with
an Apple certificate, so allow it under System Settings, Privacy & Security after
the first try.

## Using it

| Do | To |
| --- | --- |
| Click a tile, or press its number | jump to that screen |
| Control+Option+P (Mac), Ctrl+Alt+P (Linux) | come back |
| Right click a tile, Esc | show one screen alone, then all again |
| T | keep the window on top |
| C | make the window compact, then restore it |
| Cmd+Q (Mac), Ctrl+Q (Linux) | quit |
| Control+Cmd+F (Mac), F11 (Linux) | full screen |

The bar at the bottom lists these. It is hidden while one of your own screens is
focused, so that screen can be shown pixel for pixel, and in compact size. Under
a focused screen of another computer it stays, and clicking it takes you back.

macOS asks for Screen Recording permission once. Reopen Porte after allowing it.

Linux needs X11 with XRandR, XRender, XDamage and XFixes. Wayland is not supported.

The Windows version is a preview: your own screens, jumping and the return
shortcut (Ctrl+Alt+P). It has no remote screens yet. It has been tested under
Wine with two monitors, not yet on a Windows PC with two. Unzip it and run
`porte.exe`; Windows SmartScreen asks first, so choose "More info", then "Run
anyway".

## Remote screens

Porte can show another computer's screens next to your own, and click one to
work on it. Your mouse and keyboard then go there until you press the return
shortcut. Mac and Linux work in any combination.

1. Open Porte on the other computer.
2. On yours, list it in `~/.config/porte/remotes`, one SSH destination a line,
   then open Porte.

A Mac being controlled asks for Accessibility permission the first time someone
views it. Keys are carried by position and assume a US layout; Command arrives
on Linux as Super, and Control as Control.

While two computers are connected they share the clipboard: copy on one, paste
on the other. It is text only, up to 1 MB (about 200 KB when copied on Linux).
Entries that a password manager marks as private are not sent. On a Mac you are
controlling from a PC keyboard, the Windows key is Command, so paste with
Windows+V. Both computers need Porte 0.0.39 or newer.

SSH has to work without a password prompt. A computer that drops off is not
reconnected until you reopen Porte.

## Security

- **An open Porte is sharing.** Anyone who can log in to your account over SSH
  can see and control your screens while it runs. Quit Porte to stop. While
  someone is connected the window title reads "Porte (being viewed)".
- A connected computer receives the text you copy. Quit Porte before copying
  something it should not get, unless your password manager marks it private.
- Linux asks nothing before a program reads the screen or types. macOS asks for
  Screen Recording and Accessibility permission.
- Porte listens on 127.0.0.1 only. Traffic between computers goes through SSH.
- Each side proves it knows the token in `~/.config/porte/token` before anything
  else is said, and the token itself is never sent.
- Porte writes one file, that token. It has no telemetry, and it does not log
  screen contents or what you type.
- Listing a computer in `remotes` means trusting it: it chooses what you are
  shown.

## Building

- Mac (macOS 15 or later): `./scripts/make-app.sh`, which writes
  `dist/Porte.app`. `UNIVERSAL=1` builds for Apple silicon and Intel.
- Linux x86_64: `./scripts/make-linux.sh` builds in Docker, runs the tests and
  the end-to-end check, and writes `dist/linux/porte`.
- Windows x86_64: `scripts\make-windows.cmd`, from a Visual Studio x64 prompt
  with Clang and Blood on PATH.
- Tests alone: `blood test` (Linux).

## Layout

| Path | Holds |
| --- | --- |
| `src/core.blood` | what the app does on each event, shared by every system |
| `src/map.blood`, `control.blood`, `status.blood` | layout, pointer and status bar arithmetic |
| `src/linux.blood` | X11 window, capture and drawing |
| `src/win.blood` | the Windows window, capture and drawing |
| `src/wire.blood`, `link.blood` | messages, changed-rectangle frames and the connection |
| `src/share.blood`, `view.blood` | sharing this computer and viewing others, on every system |
| `src/linux_host.blood`, `linux_remote.blood` | the X11 side of both |
| `src/mac.blood`, `mac_remote.blood` | AppKit window, ScreenCaptureKit and the Mac side of remote screens |
| `src/clip.blood`, `linux_clip.blood`, `mac_clip.blood` | the shared clipboard |
| `src/keys.blood` | Mac key codes to and from the key names sent between computers |
| `src/e2e.blood` | end-to-end check of the Linux app on a virtual two-screen display |
| `docs/` | the project page, and in `media/` the demo made by `scripts/make-demo.sh` and `packaging/demo` |


## License

MIT. See [LICENSE](LICENSE).
