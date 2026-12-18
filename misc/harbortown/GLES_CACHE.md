# GLES3 shader cache write experiment

Local Linux editor experiment on a1e61e917 with the existing local-light work and NGX SDK. No change to the pinned release or export templates.

The GL thread still obtains program binaries and builds the existing GLSC v3 stream. A single worker handles disk writes and replaces completed files in their directory. Each path holds the newest snapshot, including while its predecessor is being written. Another shader resource using the same source can read those bytes directly. Without this read path two granite wall materials produced a different specialization inventory. The queue caps pending bytes at 96 MiB and skips cache updates above the cap. A writer can additionally hold one superseded snapshot. Non-threaded builds write synchronously. At shutdown the worker gets one second to start remaining writes. It finishes the current file and drops any remaining snapshots. A stalled file operation can exceed that budget.

## Reproduction

Run the game's tests/equipment_warmup.gd with --display-driver x11 --rendering-method gl_compatibility and user arguments --capture-menu --log-city-startup. Use new isolated XDG_DATA_HOME directories for each process, the same driver and the same scene. Wait for each process to exit before comparing.

    python3 misc/harbortown/check_gles_cache.py BASELINE PROFILE1 PROFILE2

The check compares relative paths, modes, specialization keys, binary formats and lengths. It does not need portable driver binaries. The first prototype with no pending reads fails this check. Both corrected runs passed with 83 files and 518 specializations. The pinned editor read a copy of the second cache and reached the menu in 19.13 s with no cache errors.

| Build | Warmup frame s | First 3D frame s | Menu s |
| --- | ---: | ---: | ---: |
| Local control during build | 14.29 | 32.37 | 64.33 |
| Local control after build | 73.96 | 4.06 | 91.47 |
| Worker with queued reads A | 0.96 | 1.94 | 18.83 |
| Worker with queued reads B | 24.08 | 2.23 | 47.21 |

Storage pressure varied sharply. Do not extrapolate the ratio to another host. Total test durations including X11 setup, screenshot, immediate quit and worker drain were 94 s for the second control and 29/61 s for the two final runs. These measurements predate the shutdown budget below. Verify other platforms before promoting a new engine pin. With deferred writes the last file timestamp no longer identifies a compilation frame.

The pinned build's second launch added one granite wall specialization in both the pinned-cache control and the worker-cache readback (83 files, 519 entries each). The fixed 240-frame police approach at 80 m produced matching 57 files and 371 entries, identical final PNGs and equal positions, focus, draw counts and primitive counts in both local builds. Maximum frame times 67.951 ms before and 67.984 ms after. No steady-state speedup established. Comparing the local build against the installed release showed 4,182 differing pixels, also present before the cache patch. The local build includes earlier light changes.

## Saturation and immediate quit

Run misc/harbortown/gles_cache_probe.gd as an absolute --script path in the game project with Compatibility, --verbose and an isolated XDG_DATA_HOME. Capture output as test.log in the profile. The 256 shader tiles deliberately use distinct sources. For the slow-disk simulation only, a local test build called OS::get_singleton()->delay_usec(150000) immediately before write_file(path, bytes) in the worker. The delay is absent from the source and final build.

1. With cold Mesa compilation the worker kept up and wrote a complete reference profile.
2. Repeat in a fresh Godot profile with warm Mesa compilation to force the queue to fill. Require all tiles to pass. Preserve the resulting profile after process exit.
3. Copy only its godot directory into a third isolated profile. Run the same probe with the pinned editor to regenerate dropped entries.
4. Compare with the first profile using the following command.

    python3 misc/harbortown/check_gles_cache.py --overflow PARTIAL COMPLETE RECOVERED

Linux AMD test results: all three runs rendered 256/256 tiles. The saturated run reached 100,644,692 queued bytes under the 100,663,296 byte cap. It skipped 271 submissions. Of 99 queued paths at exit, 7 completed and 92 were dropped in 1,051 ms. All 34 files and 169 entries on disk formed a valid subset with no temporary files. Recovery matched all 260 files and 1,299 entries. Counts of submissions include multiple updates per file.

The normal editor rebuilt without the simulated delay reached the game menu in 17.03 s with an empty Godot cache, peaked at 80,014,905 queued bytes, skipped no submissions and had zero backlog at quit. Its cache matched the 83-file, 518-entry control.

## Crosswalk samples and repeat launch

After adding the crosswalk material samples, run the reproduction above with --capture-performance too. After exit, copy the isolated godot directory to a fresh profile and repeat with the same executable. Compare inventories between builds separately for each launch. All six graphical tests passed on Linux Renoir. All three builds matched on 92 files and 591 specializations on initial launch, then 92 files and 592 specializations on repeat.

| Build and profile | Preparation ms | First view ms | Menu ms |
| --- | ---: | ---: | ---: |
| Pinned empty | 17243.32 | 29328.41 | 61771.91 |
| Pinned repeat | 435.48 | 602.73 | 14522.44 |
| Local bounded writer empty | 1185.52 | 2185.59 | 18351.86 |
| Local bounded writer repeat | 436.28 | 616.60 | 15248.68 |
| Local synchronous empty | 1371.96 | 2212.64 | 22372.11 |
| Local synchronous repeat | 643.14 | 887.38 | 21115.94 |

The local empty-profile comparison saves only 213.49 ms across preparation and first view. Resource load and city setup account for most of the 4.02 s total difference. Host full I/O pressure avg60 fell from 27.35% before the writer pair to 13.06% before the synchronous pair. The pinned cold outlier is unsuitable for a speedup estimate. Keep the engine pin pending controlled measurements on target hardware.
