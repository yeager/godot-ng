# Cold UV2 material readiness — 2026-12-17

The unpublished Compatibility candidate flushes queued global shader uniforms and material buffers/textures at the start of synchronous `bake_render_uv2`. Previously a bake before normal frame preparation could consume uninitialized material bindings. The ordinary frame render path is unchanged. AI-assisted implementation and verification.

Baseline binary: `24b6ab592a9a89a486c553c29900558968e7fedc2fdc2ecf8c94dcd2908cb9f9`. Candidate: `c9ab0d74c77b4aec92585fabcce59eef001c3d4057870a206819cddf99d90053`. Full matched Linux SDK/Vulkan editor incremental build exits 0 in 48.63 seconds. No installed editor, engine pin, templates or release changed.

## Evidence

- Cold StandardMaterial: nine bakes, three sizes/modes including 65×63, correct albedo/normal/roughness/metallic/emission and exact restoration. Baseline capture exits 0 but semantic audit rejects black albedo. Capture success alone is not acceptance.
- Both warmed engines pass existing semantic checks. Candidate warm and cold outputs each match all 36 baseline-warm raw channels byte for byte (72 comparisons).
- Custom ShaderMaterial: four immediate bakes with zero visible instances and zero frame waits; pending global red/blue/white colours, roughness .2/.8/.45/.2 and updated white/green textures. All 16 channels validated; 2,916 correctly coloured pixels per bake and four exact restoration pairs. Baseline semantic audit rejects black output and its roughness remains zero. Emission checks account for sRGB-to-linear conversion.
- Candidate green-texture albedo PNG inspected. This is a material API probe, not a city screenshot or new game asset.

Raw channels, reports, source snapshots, build/capture logs, candidate-only patch and independent audits are retained here. Existing readback auditor returns a legacy warmed-only scope label; `warm-cold-audit.json` explicitly identifies each run. No Windows, macOS, heightfield, multithreaded stress or FPS acceptance is claimed. Vulkan evidence is scoped below. Engine adoption still requires wider platform and renderer validation.

## Auditor controls

Five independent analytic tests pass: a synthetic valid fixture, black albedo rejection, incorrect normals/roughness and nonfinite emission rejection, one-byte restoration mismatch rejection, and visible warmup/frame-wait/wrong-format rejection. These exercise the acceptance checks independently of engine output; they do not extend platform coverage. Source and terminal test output are retained alongside the real captures.

## Vulkan regression and remaining cold-path defect

Both baseline and candidate Forward+ Vulkan warmed probes exit 0 on RADV Renoir: nine bakes each, semantic checks and all 36 cross-engine raw channels exact. This verifies preserved working Vulkan output. Cold Vulkan probes exit 1 on BOTH binaries with `Uniforms were never supplied for set (3)`; capture markers do not override the launcher failure. Their full logs and outputs are retained as rejected evidence. The Compatibility fix does not fix Vulkan cold readiness. Do not mark the overall UV2 requirement complete or adopt the engine on this evidence alone.

## RenderingDevice readiness correction

A subsequent local candidate `f0c3aa30e486ab9871cc2d88ee638a99baaea8a54a57ca77a8efea1157826f8b` applies the matching pending-global/material flush in `RendererSceneRenderRD::bake_render_uv2`, using the same ordering as normal RenderingDevice dirty-resource preparation. This shared path serves RenderingDevice backends; only Linux Forward+ Vulkan is verified here. Incremental full-feature build exits 0 (22.26 seconds).

Both cold and warm Forward+ scenarios exit 0 without logged rendering errors. Each passes semantic channel/restoration checks and matches all 36 baseline-warm raw channels exactly: 72 comparisons. The preceding missing-set-3 errors remain as historical negative evidence, resolved for this StandardMaterial probe in the new candidate. Custom pending ShaderMaterial, Mobile, Windows/macOS, renderer-wide stress and adoption gates remain open. No installed engine/pin/publication or FPS claim.

## Pending shaders and Mobile — extended checks

Candidate f0c3 passes immediate custom ShaderMaterial global colours, scalar roughness, white/green texture update and restoration on all three Linux renderers (Forward+, Mobile, Compatibility): 12 bakes / 48 validated channels and 12 exact restoration pairs. No visible instances or frame waits. Forward+ covers 3,025 positive colour pixels per bake; Mobile and Compatibility 2,916. Renderer-specific expected colour/emission values retain the existing RD/GLES colour conversion distinction; cross-renderer byte equality is not asserted. Six independent analytic auditor tests pass, including RD positive colours and rejection of incorrect RD emission.

Mobile StandardMaterial cold and warm also pass nine bakes each with all 36 cold/warm channels exact. This is the Mobile rendering method on Linux/RADV, not Android or iOS device certification. Baseline Mobile comparison, native Windows/macOS, renderer-wide stress and engine adoption remain open. No FPS claim.

## Mobile predecessor comparison

The predecessor Mobile warmed scenario exits 0 and passes semantic checks. Both f0c3 Mobile warm and cold outputs match its 36 raw channels exactly (72 further cross-engine comparisons). Predecessor cold exits 1 with missing set-3 uniforms, just as Forward+; full rejected log retained. Thus the Mobile cold failure predates the fix and working warmed output is preserved. These are Linux/RADV results, not mobile-device measurements. Native platform, stress and engine-adoption gates remain open.

## Actual-city weather regression

Candidate f0c3 graphical Compatibility `tests/weather_transition.gd` exits 0 through the isolated-save launcher, with no logged Godot errors. The test constructs the real main scene and exercises winter/slush/summer/spring changes, ground shader snow coverage, footprints/indoor dry steps, snow clearance and grit, paused rapid season changes, quay railing snow, tree/Santa visibility, fountain restart and gradually changing sky uniforms. This covers real resource creation and updates beyond the isolated bake quad. It is not a normal-driving benchmark, screenshot-fidelity comparison, Windows test or FPS claim. The exact test source and terminal log are retained.

## Normal-process city driving

Candidate f0c3 Compatibility driving exits 0: four independent six-second segments, day/night and blue lights off/on, 454 focused frames, zero focus exits and 38.63–45.15 m movement per segment. Startup cache flags match the candidate's existing configuration; normal physics/animation clocks and adaptive graphics remain active. Four screenshots and metadata retained; night/blue-on screenshot inspected. This is a functional regression with actual game resources, not paired performance or pixel-fidelity acceptance. Installed editor SHA remains `bf9563e2ba546cf18d3a38067ff3a1219ae1eeecd4a538afbc3c03ddd9a83b65`; no installation, pin, commit, push or release.
