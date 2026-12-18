# Positive GPU particle heightfield control

**Later resolution:** the scoped standard-material failure below is fixed in newer local candidate24b by guarding native emitter velocity at zero delta. Original captures remain unchanged. [Follow-up proof](../../particle-zero-delta-20261216/README.md).

Candidate39653 and predecessor27726 exit0 with the same explicit custom particle shader.24 coplanar shared-mesh floor instances exercise the key-sorted heightfield depth pass. Fixed60Hz explicit2-second simulation, held world clock, point emission at y2 and velocity−2m/s. Mask1 lands at y0.099997535m; mask0 falls to−2.000001431m. Restoring mask1 and reversing floor visibility order reproduce landing bounds and raw images exactly.

Independent auditor checks finite GPU buffer bounds, expected center/extent, visible blue particle pixels, screen displacement, two exact restored images per engine and four exact cross-engine images. Both actual image sizes are640×443 (requested640×480 was adjusted by windowing); no claim of640×480 acceptance. Surface and empty images manually inspected. No direct heightfield-depth-texture readback, performance, platform or general material acceptance is claimed.

## Rejected standard-material control remains open

Initial ParticleProcessMaterial rigid-collision fixture gives NaN bounds in all captured modes; rejected despite capture exit0. Adding finite assertions and small nonzero gravity still rejects first surface mode (26400 exit1). This disproves zero gravity as a sufficient explanation. The EXACT same nonzero-gravity material fixture also rejects on predecessor (18249 exit1). Thus this specific failure predates stable sorting, but its cause is unproven and it remains unresolved. It must not be hidden by the custom-shader success. Production weather uses a different collision mode; no weather fault or fix is inferred.

Custom shader removes generated-material dynamics to isolate the actual rendered-heightfield path. It does not replace any production game material. All engine source hashes unchanged; installed engine/pin/publication unchanged. Standard-material collision validation, platforms and cost measurement remain gates before adoption.
