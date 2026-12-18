# godot-ng

An independent Godot Engine fork focused on Harbortown Rollabout and practical rendering performance. The current engine base is official Godot **4.8 stable** (December 10, 2026). Development, bug reports and patches belong in [yeager/godot-ng](https://github.com/yeager/godot-ng).

VRS palette correctness and capability exposure are documented in [misc/harbortown/VRS.md](misc/harbortown/VRS.md).

Experimental [stable local-light selection](misc/harbortown/LOCAL_LIGHT_SELECTION.md) and [per-iteration light-instance lookup](misc/harbortown/LIGHT_INSTANCE_LOOKUP.md) work retain strict image controls. These candidates are not installed or accepted as FPS improvements.

The experimental branch also passes a [full Linux SDK/Vulkan build and non-RTX fallback checks](misc/harbortown/ngx-vulkan-full-20261216/README.md). RTX execution, platform validation and performance acceptance remain open.

The experimental [cold UV2 material-readiness fix](misc/harbortown/uv2-cold-materials-20261217/README.md) passes Linux Compatibility material readback controls. It is not installed and does not establish an FPS improvement.

The dated experiment notes describe local runs. Raw captures, generated reports, binary snapshots and machine-specific manifests remain local. Historical audit scripts use HARBORTOWN_GAME for the game checkout and require the original run artifacts.

## AI code disclosure and open patch policy

Fork-specific development includes **AI-generated and AI-assisted code**. We welcome patches written by people, with AI assistance, or by AI agents. Contributions are assessed on correctness, maintainability, performance, licensing and reproducible evidence. AI involvement alone is not a reason to reject a patch, and generated code does not bypass review.

Contributors must disclose material AI involvement and describe what they actually tested. Maintainers are responsible for accepting changes. Unverified hardware support, benchmark gains and experimental features must be labelled honestly.

The optional [DLSS Super Resolution integration](misc/harbortown/DLSS.md) documents build requirements, fallback behavior and the current hardware verification limits.

The [index-resource capacity notes](misc/harbortown/INDEX_CAPACITY.md) describe the large-city startup correction and its allocation/free verification.

Read the [contribution and patch policy](CONTRIBUTING.md). Submit issues and pull requests to this fork. This project's development does not open issues or pull requests against official Godot.

The engine retains the [MIT license](LICENSE.txt), with third-party components governed by their respective notices and licenses. Upstream Godot attribution is preserved below.

---

# Godot Engine

<p align="center">
  <a href="https://godotengine.org">
    <img src="misc/logo/logo_outlined.svg" width="400" alt="Godot Engine logo">
  </a>
</p>

## 2D and 3D cross-platform game engine

**[Godot Engine](https://godotengine.org) is a feature-packed, cross-platform
game engine to create 2D and 3D games from a unified interface.** It provides a
comprehensive set of [common tools](https://godotengine.org/features), so that
users can focus on making games without having to reinvent the wheel. Games can
be exported with one click to a number of platforms, including the major desktop
platforms (Linux, macOS, Windows), mobile platforms (Android, iOS), as well as
Web-based platforms and [consoles](https://godotengine.org/consoles).

## Free, open source and community-driven

Godot is completely free and open source under the very permissive [MIT license](https://godotengine.org/license).
No strings attached, no royalties, nothing. The users' games are theirs, down
to the last line of engine code. Godot's development is fully independent and
community-driven, empowering users to help shape their engine to match their
expectations. It is supported by the [Godot Foundation](https://godot.foundation/)
not-for-profit.

Before being open sourced in [February 2014](https://github.com/godotengine/godot/commit/0b806ee0fc9097fa7bda7ac0109191c9c5e0a1ac),
Godot had been developed by [Juan Linietsky](https://github.com/reduz) and
[Ariel Manzur](https://github.com/punto-) for several years as an in-house
engine, used to publish several work-for-hire titles.

![Screenshot of a 3D scene in the Godot Engine editor](https://raw.githubusercontent.com/godotengine/godot-design/master/screenshots/editor_tps_demo_1920x1080.jpg)

## Getting the engine

### Binary downloads

Official binaries for the Godot editor and the export templates can be found
[on the Godot website](https://godotengine.org/download).

### Compiling from source

[See the official docs](https://docs.godotengine.org/en/latest/engine_details/development/compiling)
for compilation instructions for every supported platform.

## Community and contributing

Godot is not only an engine but an ever-growing community of users and engine
developers. The main community channels are listed [on the homepage](https://godotengine.org/community).

The best way to get in touch with the core engine developers is to join the
[Godot Contributors Chat](https://chat.godotengine.org).

To get started contributing to the project, see the [contributing guide](CONTRIBUTING.md).
This document also includes guidelines for reporting bugs.

## Documentation and demos

The official documentation is hosted on [Read the Docs](https://docs.godotengine.org).
It is maintained by the Godot community in its own [GitHub repository](https://github.com/godotengine/godot-docs).

The [class reference](https://docs.godotengine.org/en/latest/classes/)
is also accessible from the Godot editor.

We also maintain official demos in their own [GitHub repository](https://github.com/godotengine/godot-demo-projects)
as well as the [Asset Store](https://store.godotengine.org/).

There are also a number of other
[learning resources](https://docs.godotengine.org/en/latest/community/tutorials.html)
provided by the community, such as text and video tutorials, demos, etc.
Consult the [community channels](https://godotengine.org/community)
for more information.

[![Code Triagers Badge](https://www.codetriage.com/godotengine/godot/badges/users.svg)](https://www.codetriage.com/godotengine/godot)
[![Translate on Weblate](https://hosted.weblate.org/widgets/godot-engine/-/godot/svg-badge.svg)](https://hosted.weblate.org/engage/godot-engine/?utm_source=widget)
