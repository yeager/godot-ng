# Camera plane regression probe

Run from a blank project with camera_planes.gd copied beside project.godot.
Use the same graphics driver, window dimensions and editor build flags for both runs.

```sh
godot-ng --display-driver x11 --rendering-method gl_compatibility --disable-vsync --fixed-fps 60 --script res://camera_planes.gd
```

The camera rotates through 120 measured poses per projection after 12 warm-up frames.
Each projection reports hashes of the visible draw counts and eight sampled images.
Elapsed microseconds cover the interval between pre-draw and post-draw signals, including submission.
The 96,000 boxes stress rejection of distant objects and include 1,500 nearer candidates.

Local Linux OpenGL comparison in ABBA and BAAB order against the BVH refit build.
All eight runs matched draw and image hashes for perspective, orthogonal and asymmetric projections.
Explicitly unrolling the six camera plane checks gave perspective medians of 841, 839, 758 and 794 µs
against 760, 888, 785 and 844 µs in the control. The medians of these medians were 816.5 and 814.5 µs.
The game uses perspective, so the duplicate plane code was removed.
