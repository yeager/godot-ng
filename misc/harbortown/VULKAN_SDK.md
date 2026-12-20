# macOS Vulkan SDK for engine builds

The Harbortown engine workflow pins LunarG Vulkan SDK `1.4.363.1` for macOS. Its installer supplied the `MoltenVK.xcframework` static library required by this Godot NG source in the successful native build run `49132431809`. The later `1.4.370.0` installer completed but removed MoltenVK from the default package; both macOS jobs in run `50652674431` stopped before compilation because SCons could not find `libMoltenVK.a`.

The installer accepts `HARBORTOWN_VULKAN_SDK_VERSION` and uses the versioned LunarG download endpoint. A local mock verified the selected URL and exact-version skip path; native compilation with this pin still requires a new macOS runner check. LunarG documents the package change in its [1.4.370.0 release announcement](https://www.lunarg.com/lunarg-releases-vulkan-sdk-1-4-370-0/).
