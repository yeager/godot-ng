# GPUParticles3D zero-delta emitter velocity — 2026-12-16

Local engine correction, not installed. Both native process and physics notifications divided displacement by zero when Engine.time_scale was0. The resulting emitter velocity propagated NaN through generated ParticleProcessMaterial even with inheritance ratio0. The patch returns zero velocity for nonpositive delta, keeps the original arithmetic for positive delta, and still updates previous_position while frozen.

## Evidence and isolation

Previous sort candidateeb077 and predecessor466b both fail the original rigid-material collision fixture. Exact generated shader captured using the editor material-inspection hook; clone retains every available numeric parameter. Removing radial, tangent or damping terms individually does not resolve it. Start-only is finite; simplified start with full process works, while original start/simple process fails. Removing ONLY emitter-velocity inheritance from the generated shader restores finite landing. Native source shows unguarded zero division in both notification paths.

New full Linux editor build75834 exits0 (27.62s), same SDK/Vulkan configuration. Immutable binary SHA24b6ab592a9a89a486c553c29900558968e7fedc2fdc2ecf8c94dcd2908cb9f9 at ~/.cache/harbortown-particle-zero-delta-20261216/. Prior binaries preserved. Source guards include unchanged sort h/cpp and the recorded particle cpp delta.

- Unmodified standard-material lifecycle36217 exits0: surface/empty/restored/reverse-show all finite. On-surface center.100000001m; free fall−2.201683998m, agreeing within1e−4 with120-step semi-implicit motion at60Hz, initial−2m/s, gravity−.1.
- Zero-gravity standard fixture95923 exits0, with eight total standard-material GPU states across both fixtures. Semantic auditor verifies finite bounds, expected heights, positive blue pixels, actual screen displacement and two exact raw image restorations per fixture. Actual640×443, not requested640×480. Production materials unchanged.
- Native notifications95900 versus predecessor95237 both exit0 for capture. Candidate passes all8 process/physics × frozen/running/paused/resumed controls: zero velocity while frozen,3m/s within1e−4 while running/resumed after moving during pause. Predecessor reproduces four non-finite frozen states but preserves positive-delta3m/s. Internal scheduling is deliberately disabled and actual native notifications invoked; this isolates method arithmetic, complemented by the fully scheduled standard-material lifecycle above.
- Independent audit_particle_zero_delta exits0. No tolerance changed from the existing1e−4 spatial control.
- Existing fresh-save headless weather_transition57377 exits0 (surfaces, tracks, footprints, footsteps and emitters). Not a graphical/weather-particle quality guarantee.

An earlier native-notification fixture failed positive-motion expectations because restart() re-enables internal processing and overwrote the manually injected velocity. It is REJECTED, not a passing zero-only test. Final fixture disables internal scheduling again after every restart and follows the emitter with the camera. One earlier isolation attempt used unavailable GPUParticles3D.get_rid and stopped; failed source/log retained. No engine API added to support tests.

No FPS, platform or broad adoption claim. Installed engine/pin unchanged; no commit/push/release or official Godot PR. Broader scene/render/performance/platform gates remain before adoption. Build/code/test assistance used AI; existing open patch policy applies.
