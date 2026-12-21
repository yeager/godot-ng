# Local harbortown3 packaging preparation

The isolated patch changes only the template version in `package_engine.py`, the matching binary identity assertion in `build_engine.py`, and the prerelease job guard. Manual `workflow_dispatch` builds upload native artifacts, including the combined package, and cannot execute the publication step even if dispatched from a tag ref. Tagged *pushes* retain the existing draft prerelease behavior; do not push a tag without the user's express release request.

Checks: `python3 -m py_compile` on both packaging scripts, PyYAML parse, version/guard assertions, and `git apply --check` against current engine main all passed. No native build or workflow run was performed for this patch.

For a non-release native package check after review and direct-main publication, dispatch `.github/workflows/harbortown-engine.yml` on `main` with empty `source_ref` and `reuse_desktop_run`. Confirm all seven native build jobs and `package` pass. Download `harbortown-engine-packages`; verify manifest source revision, template version, every asset size/SHA-256, native executable identities and editor/template smoke tests. Keep the game locked to build2: its default installer downloads from a GitHub release tag, so a harbortown3 main lock would be inaccessible by default until an expressly authorized engine release or a separately implemented artifact source.
