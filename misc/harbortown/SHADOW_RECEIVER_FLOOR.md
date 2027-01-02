# Receiver floor for directional shadows

The cull volume of a directional shadow cascade extends without limit towards the light. With a low sun it collects objects hundreds of metres away, because part of the camera frustum lies below the ground and their shadows would pass through there.

`rendering/lights_and_shadows/directional_shadow/receiver_floor` gives the lowest Y position of any surface that should receive a shadow. Each cascade then gets one more culling plane, which leaves out casters whose shadow reaches that height before it reaches the cascade. The shadow camera, its resolution and its depth range do not change. The default, −100000, disables the check.

Set the value slightly below the lowest visible surface. Surfaces below it can lose shadows.

## Checks

[shadow_receiver_floor_probe.gd](shadow_receiver_floor_probe.gd) compares 72 views: three split modes, six light elevations and four directions, including a light straight above. All images matched. A floor set 10 m too high changed 31 views, so the probe detects missing shadows.

Harbortown Rollabout used −2 m with its lowest visible surface at −1.61 m. Of 24 random camera positions under four lightings, 23 matched byte for byte. The last one differed by 61 bytes, and two runs without the floor differed by 75 in the same view.

## Measurements

Game `0d13439b` in its default evening light, Compatibility renderer, 960 × 760, two cores, GL draw calls empty. Stand-ins for distant parked vehicles were active. Medians of 120 frames per setting, in both orders:

| View | Draws | Primitives | CPU, first order | CPU, reversed |
| --- | --- | --- | ---: | ---: |
| Spawn street | 15,625 → 12,506 | 3.54 → 2.75 million | −7.4% | −4.6% |
| West avenue | 13,923 → 9,784 | 1.82 → 1.34 million | −8.4% | −6.9% |
| Tram station | 14,196 → 12,527 | 2.88 → 2.35 million | −4.9% | +1.4% |
| Practice yard | 9,031 → 9,031 | unchanged | +0.1% | +2.4% |

The last view had nothing to leave out and shows the noise level. All runs used Mesa llvmpipe. GPU time, Windows, the RenderingDevice renderers and multiview have not been measured, although the culling code is shared.

## Test order for shadow casters

For each instance and cascade the scene cull first ran the light culler's tight plane test and then the cascade volume test. Both only read, so the cheaper volume test now runs first. In two profiles per build of the game's evening view on `e6772c0`, the two functions together fell from 7.9% and 7.8% of all samples to 6.7% and 7.1%. That is about one percentage point, too small to show in frame timings. Nineteen probe images with their draw counts and the 72 receiver floor views were unchanged.
