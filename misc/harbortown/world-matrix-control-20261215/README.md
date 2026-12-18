# World matrix instancing diagnostic (not a production API)

Startup opt-in GODOT_NG_WORLD_MATRIX_CONTROL=1 plus explicit comma-delimited runtime GODOT_NG_WORLD_MATRIX_CONTROL_RIDS MultiMesh base-RID whitelist. Default OFF. Only selected MultiMesh draws receive otherwise-unused model bit16. In the shared vertex function, selected instance matrices are used directly as model matrices rather than multiplied by group world transform. Group transform/custom local AABB, lighting pairing, mirror and nonuniform normal flags remain unchanged. No general renderer batching, automatic selection or public resource setting.

Fixture must upload exact original MeshInstance world matrices and preserve group bounds. Only ordinary BaseMaterial3D opaque ladder hardware is checked; custom shader MODEL_MATRIX semantics, arbitrary nonuniform per-instance scales, particles, 2D instancing, motion vectors and other renderers are NOT supported or validated by this diagnostic. The runtime RID whitelist is a diagnostic control, not a shipping per-frame environment API. ACK log prints once per selected RID; fixture creates44 selected resources.

Incremental build exits0 in64.06s; new experimental binary SHA8949a1ed3a5f08f2b040caeccb12e6b856c686791db65fd9d338bd9a7ac64c58 replaces909f at the development path. Installed pin/templates untouched. Before/after full source and isolated patch/hash retained alongside all pre-existing engine modifications.

First fresh-XDG graphical two-cycle rescue test exits0;44ACKs and all12source/world-instance/restoredimages match in four frozen poses, with test-only equal full-detail setting. Same-process LOCAL vs WORLD instance control is still pending in game review native-preserved-world-matrix-local-control; do not infer causal attribution before it finishes. No FPS/per-sourceLOD/platform acceptance. Candidate remains OFF in normal game.


Same-process LOCAL control now completed21454exit0:fourposes/twocycles16captures, LOCAL5raised/0stowed, WORLD0all,restored0all,79fewer visible draws and equal primitives.44ACKs/22nonuniform. This establishes concatenation-path necessity for the tested five-pixel residual, not general GPU/API correctness. Game review native-preserved-world-matrix-local-control/audit.json. LOD/performance/platform/dynamic integration remain open; candidate/default OFF. No ownliveprocess.
