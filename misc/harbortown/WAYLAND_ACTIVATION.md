# Window activation without an input seat

Wayland compositors can expose windows without any `wl_seat`. The attention/focus path read the current seat's event serial before checking whether the seat state existed. Ordinary Window.request_attention or Window.grab_focus calls could therefore crash.

Read serial and requesting-surface information only when a seat exists. For a strong activation request without a seat, omit the optional serial/seat information instead of passing a null object. Existing serial selection is unchanged when a seat exists. The compositor still decides whether to grant focus. The bundled [xdg-activation protocol](../../thirdparty/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml) defines this event information as optional.

## Verification

A complete Linux x86_64 debug template with default rendering/3D modules was built from bc47dadda9 plus this source change, using SCons 4.10.1. AccessKit was disabled for the local test build. The candidate binary SHA-256 was `381558fe90e4bc5393e5cd42c8643101aa7f855704c9f6128b8a571a211a1d2e`.

```sh
BUILD_NAME=harbortown_activation_probe GODOT_VERSION_STATUS=stable_probe scons platform=linuxbsd target=template_debug dev_build=no debug_symbols=no lto=none accesskit=no disable_path_overrides=no extra_suffix=activation_probe -j8
godot-ng --headless --editor --path misc/harbortown --import
bin/godot.linuxbsd.template_debug.x86_64.activation_probe --path misc/harbortown --display-driver wayland --audio-driver Dummy --script res://window_activation_probe.gd -- --expect-wayland
```

Import the asset-free probe project before using the template binary with source files, so its global script cache exists. `disable_path_overrides=no` is necessary for this local source-project test; no distributed template or game installation was replaced.

The native test workstation used Mesa 26.2.4 and reported AMD Ryzen 9 9950X3D graphics. Verification covered:

- A private Weston 16 headless/kiosk compositor. wayland-info confirmed that it exposed neither wl_seat nor xdg_activation_v1. The pinned a1e61e917 editor reported signal 11 at the attention call. The candidate completed the final probe and exited zero in three fresh compositor runs.
- Native Wayland. Registry inspection confirmed an input seat and xdg_activation_v1. The candidate completed the probe and exited zero.
- Native X11. The candidate completed the same attention/focus probe and exited zero.
- Harbortown's existing warehouse_loading scenario with the candidate, headlessly and with an isolated save directory. Loading, unloading, delivery and truck return assertions passed.

The probe makes three pairs of attention/focus calls and waits for a rendered frame before quitting. A preliminary immediate-shutdown fixture printed completion but once timed out in its wrapper. The cause of that earlier timeout was not isolated; the final frame-waiting fixture completed three consecutive fresh runs. The seatless environment also emitted GTK/libdecor diagnostics about the absent input seat; these were retained, not hidden. The client success marker, actual backend and error/crash output were checked rather than trusting Weston's wrapper exit alone.

A compositor exposing xdg_activation_v1 while exposing no wl_seat was not separately exercised.

This verifies the seat-null guard and ordinary requests on the tested Linux backends. It does not assert that a compositor grants focus, fix all Wayland shutdown/startup behavior, establish Harbortown foreground startup on Wayland, or demonstrate an FPS gain. The game's pinned editor and desktop templates remain a1e61e917. No release was made.

AI assistance: implementation, regression probe and these notes were prepared with Codex for repository owner yeager.
