# Wayvibes pill

A bar switch for key and click sounds. `~/.local/bin/wayvibes-manager` does the
real work (finds the keyboard, picks the profile and soundpack, keeps the pid
files); the pill only asks it and tells it start or stop.

| Gesture | What happens |
| --- | --- |
| Hover | Profile, keyboard and mouse state with pids, the keyboard device |
| Left click | `wayvibes-manager stop` if anything plays, `start` otherwise |

The icon is a music note when on, a crossed-out one (dimmed) when off, and red
when the script failed. Status is polled every 30 seconds while the pill is
visible, so plugging in another keyboard shows up without a click. Starting
again re-detects the profile; that is the script's job, not the pill's.

The script is run as `bash wayvibes-manager ...`, not executed directly. A blank
line above its shebang makes `exec` refuse it, and an interactive shell hides
that by quietly falling back. Fix the script and this still works.

## IPC

```bash
quickshell -c qreep ipc call qreep-wayvibes toggle
quickshell -c qreep ipc call qreep-wayvibes start
quickshell -c qreep ipc call qreep-wayvibes stop
quickshell -c qreep ipc call qreep-wayvibes refresh   # pulses the pill
quickshell -c qreep ipc call qreep-wayvibes state     # JSON
```
