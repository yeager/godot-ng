# Contributing to godot-ng

Contributions are welcome in [yeager/godot-ng](https://github.com/yeager/godot-ng). This is an independent fork maintained for Harbortown Rollabout and related engine improvements.

## Open patch policy

We accept proposals, bug reports and patches from people and AI-assisted or AI-generated workflows. A patch is evaluated on its technical merits and licensing, regardless of how it was authored. An upstream rejection does not prevent independent consideration here. Acceptance is not automatic: maintainers decide whether a change is suitable and ready to merge.

Open [issues](https://github.com/yeager/godot-ng/issues) and [pull requests](https://github.com/yeager/godot-ng/pulls) in this fork. This project's development does not create issues or pull requests against official Godot or its proposal tracker.

## AI transparency and responsibility

- Disclose material AI-generated or AI-assisted code in the contribution description. State whether an agent acted on behalf of a person.
- Explain the problem, the implemented behavior and any known limitations in your own contribution description.
- Report only checks that actually ran. Distinguish compilation, automated tests, visual review and real hardware validation.
- The contributor must understand the submitted change well enough to explain it and respond to review. Maintainers remain responsible for accepting it.
- Keep credentials, private configuration, personal data and material you cannot license out of patches, logs and reproduction projects.

## What a useful patch includes

Provide a focused change, a reproducible problem or use case, and validation appropriate to the affected behavior. Preserve unrelated work. For renderer changes, identify the backend, GPU/driver and operating system used, and include relevant image comparisons. For performance claims, report frame times, workload and measurement method; include tail latency where relevant. Report untested platforms explicitly.

Experimental functionality should have clear activation and fallback behavior. Changes involving external runtimes must document installation, availability checks, failure handling and the runtime's license requirements. Do not label an implementation as supported on hardware that has not been tested.

Follow the surrounding Godot code style. The [Godot compilation documentation](https://docs.godotengine.org/en/latest/engine_details/development/compiling/) remains useful for building the fork; fork-specific build flags and tests should accompany the patch.

## Licensing

Contribute engine changes under the repository's MIT license and preserve applicable copyright and third-party notices. Disclose imported code and its source. External SDKs, headers and runtime libraries keep their own licensing requirements; do not assume the engine's MIT license covers them. The same requirements apply to AI-assisted contributions.

## Review and scope

Maintainers may request changes or decline a patch for correctness, safety, maintainability, licensing, resource cost or project scope. Disclosing AI involvement does not replace testing or review. Keep discussion constructive, and prefer a small reproducible case over unsupported claims.
