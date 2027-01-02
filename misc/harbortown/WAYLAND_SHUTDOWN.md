# Wayland shutdown after the last frame

The main thread could finish the shutdown roundtrip while the event thread
was still dispatching queued events. With no more events to wake the next
poll, the main thread waited indefinitely in join. This happened after the
southern quay scenario printed its success message. Two captures, one from
the game and one from a four-frame window, showed the main thread joining
the Wayland Events thread while that thread waited in poll.

The event thread now checks the stop flag after preparing a read and before
polling. The [Wayland client API](https://wayland.freedesktop.org/docs/html/apb.html)
requires prepared readers to participate in the read or cancel it. This
prevents another thread from consuming the shutdown reply on its own after
the check. The existing cancellation path balances the prepared read when
the flag is set. No periodic wakeups are needed.

## Reproduction

Run from the repository root in a native Wayland session with GODOT pointing
to an absolute Linux editor path. Repeat in fresh processes. Require both
the final message and a successful exit. Adjust the deadline for slower
machines and distinguish startup timeouts from hangs after the message.

```sh
timeout -k 2 6 "$GODOT" --path misc/harbortown --display-driver wayland \
  --audio-driver Dummy --rendering-method gl_compatibility --resolution 320x240 \
  --windowed --disable-vsync --fixed-fps 60 --script res://wayland_shutdown_probe.gd
```

On Linux x86-64, two local builds of 5d3c20f1f with and without the poll
guard ran in 20 baseline / patched / patched / baseline blocks. Each launch
used cores 10–13, separate XDG directories, the same seatless Weston GL
compositor, Mesa 26.2.4 on integrated AMD graphics and a minimal project
with thread model 1. Both builds reported the same missing seat and optional
desktop protocol warnings. All 80 windows printed the four-frame message.

| Build | Clean exits | Six-second timeouts |
| --- | ---: | ---: |
| Baseline | 34 | 6 |
| Patched | 40 | 0 |

This race depends on scheduling. A single clean exit cannot rule it out.
These checks measure shutdown reliability only.

The patched build also passed eight window activation probes and three
graphical runs of Harbortown ff23881d's southern quay test at 960 × 760.
Each completed the patrol and berth checks and returned exit status zero.
