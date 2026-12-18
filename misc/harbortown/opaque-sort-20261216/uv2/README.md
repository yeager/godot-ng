# Actual UV2 secondary material readback

Warmed single QuadMesh with UV2, base/override/restoration,64×64→65×63→64×64. Candidate87563 and predecessor82227 exit0. Independent semantic/raw auditor exits0: nine bakes/four channels per engine; expected red/blue albedo, normal direction, roughness/metallic and positive green half-float emission.24 exact raw restoration/repeat pairs per engine,36 cross-engine exact raw channels. Visible blue material and baked blue image inspected. Local AMD Compatibility only; not a multi-instance tie or heightfield test.

Initial fixture fails typed Array[RID] ternary assignment before baking; corrected to append to typed array. Failed source/log preserved. Next cold fixture captures byte-identical BLACK material images and is REJECTED, regardless of repeated equality. Base-only visible warmup still leaves cold override black; rejected too. Final fixture actually renders both material variants before baking. Semantic auditor rejects all three black controls. No thresholds relaxed.

Cold fixture on predecessor also exits0 for capture, but semantic gate rejects. All36 raw channels match cold candidate byte-for-byte, all nine albedo RGB images black. Thus cold readiness limitation predates the sort correction; no new fix is claimed. Warmed-material behavior verified only. Cold material preparation needs separate investigation; do not mark it passing from equal black outputs.

No engine source, install, pin, publication or production game behavior changed for this test. Particle heightfield secondary pass and platform/performance gates remain open.
