# Collaborative wait for worker pool groups

`WorkerThreadPool::wait_for_group_task_completion` only waited. The group's elements could run on other pool threads alone. Two situations then stopped for good:

- **Render thread and mesh reads.** With `--render-thread separate` the render thread is itself a pool task. It starts groups for occlusion culling and instance culling and waits for them. If every other pool thread is inside a synchronous RenderingServer call, such as reading a mesh, those threads wait for the render thread and the render thread waits for them. Harbortown Rollabout froze this way on two hardware threads.
- **Groups awaited from pool tasks.** When more pool tasks wait for groups than there are free threads, nobody is left to run the elements.

The waiting thread now runs elements of its group until none are left to claim, then waits for elements that other threads are still running. Elements still run exactly once. The group keeps a copy of the work function for this.

An element can now run on the thread that waits, which may be the main thread. Groups in the engine index their work by element, not by pool thread, so none depended on that.

## Checks

Both probes run on two hardware threads with Mesa llvmpipe.

| Probe | Before (`7f86e654`) | After |
| --- | --- | --- |
| [pool_render_wait_probe.gd](pool_render_wait_probe.gd) with `--render-thread separate`: every pool thread reads a mesh while 300 frames render with an occluder | Froze | Finished, four of four runs |
| The same without a render thread | Finished | Finished |
| [group_wait_probe.gd](group_wait_probe.gd): 252 groups from the main thread, from 40 pool tasks and nested, each element counted | Froze | Each element ran once, three of three runs |

Both probes also finished under AddressSanitizer without a report. The index, uniform and shadow floor probes gave the same images as before. The game started, prepared its distant stand-ins, rendered three lightings and quit in both thread modes.

Render-thread CPU medians in four game views without a render thread changed by −5.3%, −1.8%, +1.2% and −1.4%, which is within the noise of two runs per engine. No timing was made with a render thread, and nothing was run on a GPU or on Windows.
