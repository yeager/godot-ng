# Receiver floor for directional shadows

The cull volume of a directional shadow cascade extends without limit towards the light. With a low sun it collects objects hundreds of metres away, because part of the camera frustum lies below the ground and their shadows would pass through there.

`rendering/lights_and_shadows/directional_shadow/receiver_floor` gives the lowest Y position of any surface that should receive a shadow. Each cascade then gets one more culling plane, which leaves out casters whose shadow reaches that height before it reaches the cascade. The shadow camera, its resolution and its depth range do not change. The default, −100000, disables the check.

Set the value slightly below the lowest visible surface. Surfaces below it can lose shadows.

## Checks

[shadow_receiver_floor_probe.gd](shadow_receiver_floor_probe.gd) compares 72 views: three split modes, six light elevations and four directions, including a light straight above. All images matched. A floor set 10 m too high changed 31 views, so the probe detects missing shadows.

## Measurements

Measurements with Harbortown Rollabout as the workload are in that project's [engine measurements](https://github.com/yeager/harbortownrollabout/blob/main/docs/engine/measurements.md#receiver-floor). In short: city views with a low sun drew 18–26% fewer primitives in three of four cases with matching images. Only software rendering was measured.

## Test order for shadow casters

For each instance and cascade the scene cull first ran the light culler's tight plane test and then the cascade volume test. Both only read, so the cheaper volume test now runs first. In two profiles per build of the game's evening view on `e6772c0`, the two functions together fell from 7.9% and 7.8% of all samples to 6.7% and 7.1%. That is about one percentage point, too small to show in frame timings. Nineteen probe images with their draw counts and the 72 receiver floor views were unchanged.
