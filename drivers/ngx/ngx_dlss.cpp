/**************************************************************************/
/*  ngx_dlss.cpp                                                                */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

#include "ngx_dlss.h"

#include <atomic>

#ifdef NGX_DLSS_ENABLED
#include "core/io/dir_access.h"
#include "core/os/os.h"
#include "core/templates/local_vector.h"
#include "core/version.h"
#include "drivers/vulkan/godot_vulkan.h"
#include "servers/rendering/rendering_device.h"

#include <nvsdk_ngx_helpers_vk.h>
#include <nvsdk_ngx_vk.h>

#include <string>

#ifdef WINDOWS_ENABLED
#include <windows.h>
#else
#include <dlfcn.h>
#endif

namespace {
std::atomic<bool> supported{ false };
bool initialized = false;
bool stopping = false;
bool flushing = false;
bool drained = false;
uint64_t current_frame = 0;
struct RetiredFeature {
	NVSDK_NGX_Handle *feature = nullptr;
	NVSDK_NGX_Parameter *parameters = nullptr;
	uint64_t after = 0;
};
LocalVector<RetiredFeature> retired;
int context_count = 0;
VkDevice device = VK_NULL_HANDLE;
void *loader = nullptr;
std::wstring runtime_path;
std::wstring application_data_path;
const wchar_t *runtime_search_paths[1] = { nullptr };
NVSDK_NGX_FeatureCommonInfo feature_info = {};

std::wstring wide_path(const String &p_path) {
	std::wstring result;
	for (int i = 0; i < p_path.length(); i++) {
		uint32_t code = p_path[i];
		if (sizeof(wchar_t) == 2 && code > 0xffff) {
			code -= 0x10000;
			result.push_back(wchar_t(0xd800 + (code >> 10)));
			result.push_back(wchar_t(0xdc00 + (code & 0x3ff)));
		} else {
			result.push_back(wchar_t(code));
		}
	}
	return result;
}

void finish_shutdown() {
	if (initialized && context_count == 0 && retired.is_empty() && !flushing) {
		NVSDK_NGX_VULKAN_Shutdown1(device);
		initialized = false;
		device = VK_NULL_HANDLE;
	}
	if (!initialized && loader) {
#ifdef WINDOWS_ENABLED
		FreeLibrary(reinterpret_cast<HMODULE>(loader));
#else
		dlclose(loader);
#endif
		loader = nullptr;
	}
}

class ContextNGX : public NGXDLSS::Context {
public:
	NVSDK_NGX_Parameter *parameters = nullptr;
	NVSDK_NGX_Handle *feature = nullptr;
	Size2i internal_size;
	Size2i target_size;
	bool failure = false;
	bool first_frame = true;

	bool failed() const override { return failure; }
	bool evaluate(void *p_command_buffer, const NGXDLSS::Texture &p_color, const NGXDLSS::Texture &p_depth, const NGXDLSS::Texture &p_motion, const NGXDLSS::Texture &p_output, const NGXDLSS::Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset) override;
	~ContextNGX() override {
		if (feature && !drained) {
			RetiredFeature pending;
			pending.feature = feature;
			pending.parameters = parameters;
			pending.after = current_frame + RenderingDevice::get_singleton()->get_frame_delay() + 2;
			retired.push_back(pending);
		} else {
			if (feature) {
				NVSDK_NGX_VULKAN_ReleaseFeature(feature);
			}
			if (parameters) {
				NVSDK_NGX_VULKAN_DestroyParameters(parameters);
			}
		}
		context_count--;
		if (stopping) {
			finish_shutdown();
		}
	}
};

NVSDK_NGX_Resource_VK texture_resource(const NGXDLSS::Texture &p_texture, bool p_writable) {
	VkFormat native_format = VkFormat(p_texture.format);
	VkImageSubresourceRange range = {};
	range.aspectMask = (native_format == VK_FORMAT_D32_SFLOAT || native_format == VK_FORMAT_D32_SFLOAT_S8_UINT || native_format == VK_FORMAT_D24_UNORM_S8_UINT || native_format == VK_FORMAT_D16_UNORM) ? VK_IMAGE_ASPECT_DEPTH_BIT : VK_IMAGE_ASPECT_COLOR_BIT;
	range.levelCount = 1;
	range.layerCount = 1;
	return NVSDK_NGX_Create_ImageView_Resource_VK(VkImageView(p_texture.view), VkImage(p_texture.image), range,
			native_format, p_texture.width, p_texture.height, p_writable);
}

bool ContextNGX::evaluate(void *p_command_buffer, const NGXDLSS::Texture &p_color, const NGXDLSS::Texture &p_depth, const NGXDLSS::Texture &p_motion, const NGXDLSS::Texture &p_output, const NGXDLSS::Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset) {
	if (failure || !initialized || stopping || !p_command_buffer || !supported.load(std::memory_order_relaxed)) {
		return false;
	}
	if (!p_color.image || !p_color.view || !p_depth.image || !p_depth.view || !p_motion.image || !p_motion.view || !p_output.image || !p_output.view || !p_final.image || !p_final.view) {
		failure = true;
		supported.store(false, std::memory_order_relaxed);
		WARN_PRINT("NGX DLSS received an invalid texture snapshot; using spatial fallback.");
		return false;
	}
	VkCommandBuffer commands = VkCommandBuffer(p_command_buffer);
	if (!feature) {
		float ratio = float(internal_size.x) / target_size.x;
		NVSDK_NGX_DLSS_Create_Params create = {};
		create.Feature.InWidth = internal_size.x;
		create.Feature.InHeight = internal_size.y;
		create.Feature.InTargetWidth = target_size.x;
		create.Feature.InTargetHeight = target_size.y;
		create.Feature.InPerfQualityValue = ratio >= .95f ? NVSDK_NGX_PerfQuality_Value_DLAA : (ratio >= .63f ? NVSDK_NGX_PerfQuality_Value_MaxQuality : (ratio >= .55f ? NVSDK_NGX_PerfQuality_Value_Balanced : (ratio >= .45f ? NVSDK_NGX_PerfQuality_Value_MaxPerf : NVSDK_NGX_PerfQuality_Value_UltraPerformance)));
		create.InFeatureCreateFlags = NVSDK_NGX_DLSS_Feature_Flags_IsHDR |
				NVSDK_NGX_DLSS_Feature_Flags_MVLowRes | NVSDK_NGX_DLSS_Feature_Flags_DepthInverted |
				NVSDK_NGX_DLSS_Feature_Flags_AutoExposure;
		NVSDK_NGX_Result result = NGX_VULKAN_CREATE_DLSS_EXT(commands, 1, 1, &feature, parameters, &create);
		if (NVSDK_NGX_FAILED(result)) {
			failure = true;
			supported.store(false, std::memory_order_relaxed);
			WARN_PRINT(vformat("NGX DLSS feature creation failed (0x%x); using spatial fallback.", uint32_t(result)));
			return false;
		}
	}

	NVSDK_NGX_Resource_VK color = texture_resource(p_color, false);
	NVSDK_NGX_Resource_VK depth = texture_resource(p_depth, false);
	NVSDK_NGX_Resource_VK motion = texture_resource(p_motion, false);
	NVSDK_NGX_Resource_VK output = texture_resource(p_output, true);
	NVSDK_NGX_VK_DLSS_Eval_Params evaluate = {};
	evaluate.Feature.pInColor = &color;
	evaluate.Feature.pInOutput = &output;
	evaluate.pInDepth = &depth;
	evaluate.pInMotionVectors = &motion;
	evaluate.InJitterOffsetX = p_jitter.x;
	evaluate.InJitterOffsetY = p_jitter.y;
	evaluate.InMVScaleX = float(internal_size.x);
	evaluate.InMVScaleY = float(internal_size.y);
	evaluate.InRenderSubrectDimensions.Width = internal_size.x;
	evaluate.InRenderSubrectDimensions.Height = internal_size.y;
	evaluate.InFrameTimeDeltaInMsec = MAX(p_delta_time, 0.000001f) * 1000.0f;
	evaluate.InReset = first_frame || p_reset;
	evaluate.InPreExposure = 1.0f;
	evaluate.InExposureScale = 1.0f;
	NVSDK_NGX_Result result = NGX_VULKAN_EVALUATE_DLSS_EXT(commands, feature, parameters, &evaluate);
	if (NVSDK_NGX_FAILED(result)) {
		failure = true;
		supported.store(false, std::memory_order_relaxed);
		WARN_PRINT(vformat("NGX DLSS evaluation failed (0x%x); using spatial fallback.", uint32_t(result)));
		return false;
	}
	// Publish only successful output. The renderer prefilled p_final with a
	// spatially scaled frame, so failed SDK calls never expose uninitialized data.
	VkMemoryBarrier ready = {};
	ready.sType = VK_STRUCTURE_TYPE_MEMORY_BARRIER;
	ready.srcAccessMask = VK_ACCESS_SHADER_WRITE_BIT;
	ready.dstAccessMask = VK_ACCESS_TRANSFER_READ_BIT | VK_ACCESS_TRANSFER_WRITE_BIT;
	vkCmdPipelineBarrier(commands, VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT, VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 1, &ready, 0, nullptr, 0, nullptr);
	VkImageCopy copy = {};
	copy.srcSubresource.aspectMask = VK_IMAGE_ASPECT_COLOR_BIT;
	copy.srcSubresource.layerCount = 1;
	copy.dstSubresource = copy.srcSubresource;
	copy.extent = { uint32_t(target_size.x), uint32_t(target_size.y), 1 };
	vkCmdCopyImage(commands, VkImage(p_output.image), VK_IMAGE_LAYOUT_GENERAL,
			VkImage(p_final.image), VK_IMAGE_LAYOUT_GENERAL, 1, &copy);
	VkMemoryBarrier published = {};
	published.sType = VK_STRUCTURE_TYPE_MEMORY_BARRIER;
	published.srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
	published.dstAccessMask = VK_ACCESS_MEMORY_READ_BIT | VK_ACCESS_MEMORY_WRITE_BIT;
	vkCmdPipelineBarrier(commands, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_PIPELINE_STAGE_ALL_COMMANDS_BIT, 0, 1, &published, 0, nullptr, 0, nullptr);
	first_frame = false;
	return true;
}
} // namespace
#endif

NGXDLSS::Texture NGXDLSS::snapshot_texture(RID p_rid) {
	Texture result;
#ifdef NGX_DLSS_ENABLED
	RenderingDevice *rd = RenderingDevice::get_singleton();
	if (!rd || !rd->texture_is_valid(p_rid)) {
		return result;
	}
	RD::TextureFormat format = rd->texture_get_format(p_rid);
	result.image = rd->get_driver_resource(RD::DRIVER_RESOURCE_TEXTURE, p_rid);
	result.view = rd->get_driver_resource(RD::DRIVER_RESOURCE_TEXTURE_VIEW, p_rid);
	result.format = rd->get_driver_resource(RD::DRIVER_RESOURCE_TEXTURE_DATA_FORMAT, p_rid);
	result.width = format.width;
	result.height = format.height;
#endif
	return result;
}

bool NGXDLSS::is_compiled() {
#ifdef NGX_DLSS_ENABLED
	return true;
#else
	return false;
#endif
}

bool NGXDLSS::is_supported() {
#ifdef NGX_DLSS_ENABLED
	return supported.load(std::memory_order_relaxed);
#else
	return false;
#endif
}

Vector<CharString> NGXDLSS::required_instance_extensions() {
	Vector<CharString> result;
#ifdef NGX_DLSS_ENABLED
	unsigned int instance_count = 0, device_count = 0;
	const char **instances = nullptr, **devices = nullptr;
	if (NVSDK_NGX_SUCCEED(NVSDK_NGX_VULKAN_RequiredExtensions(&instance_count, &instances, &device_count, &devices))) {
		for (unsigned int i = 0; i < instance_count; i++) {
			result.push_back(CharString(instances[i]));
		}
	}
#endif
	return result;
}

Vector<CharString> NGXDLSS::required_device_extensions() {
	Vector<CharString> result;
#ifdef NGX_DLSS_ENABLED
	unsigned int instance_count = 0, device_count = 0;
	const char **instances = nullptr, **devices = nullptr;
	if (NVSDK_NGX_SUCCEED(NVSDK_NGX_VULKAN_RequiredExtensions(&instance_count, &instances, &device_count, &devices))) {
		for (unsigned int i = 0; i < device_count; i++) {
			result.push_back(CharString(devices[i]));
		}
	}
#endif
	return result;
}

void NGXDLSS::initialize() {
#ifdef NGX_DLSS_ENABLED
	RenderingDevice *rd = RenderingDevice::get_singleton();
	if (initialized || stopping || !rd || rd->get_device_api_name() != "Vulkan") {
		return;
	}
	// Resolve the loader that already created this RenderingDevice. Generic
	// GDExtension library loading only searches application-relative files.
	void *get_instance = nullptr, *get_device = nullptr;
#ifdef WINDOWS_ENABLED
	HMODULE module = nullptr;
	if (!GetModuleHandleExW(0, L"vulkan-1.dll", &module)) {
		module = LoadLibraryExW(L"vulkan-1.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32);
	}
	loader = reinterpret_cast<void *>(module);
	if (module) {
		get_instance = reinterpret_cast<void *>(GetProcAddress(module, "vkGetInstanceProcAddr"));
		get_device = reinterpret_cast<void *>(GetProcAddress(module, "vkGetDeviceProcAddr"));
	}
#else
	loader = dlopen("libvulkan.so.1", RTLD_NOW | RTLD_LOCAL);
	if (loader) {
		get_instance = dlsym(loader, "vkGetInstanceProcAddr");
		get_device = dlsym(loader, "vkGetDeviceProcAddr");
	}
#endif
	if (!get_instance || !get_device) {
		finish_shutdown();
		return;
	}
	print_verbose("NGX DLSS Vulkan loader resolved.");
	if (!rd->get_device_vendor_name().to_lower().contains("nvidia")) {
		finish_shutdown();
		return;
	}
	String cache = OS::get_singleton()->get_cache_path().path_join("godot-ng/ngx");
	if (DirAccess::make_dir_recursive_absolute(cache) != OK) {
		finish_shutdown();
		return;
	}
	runtime_path = wide_path(OS::get_singleton()->get_executable_path().get_base_dir());
	application_data_path = wide_path(cache);
	runtime_search_paths[0] = runtime_path.c_str();
	feature_info = {};
	feature_info.PathListInfo.Path = runtime_search_paths;
	feature_info.PathListInfo.Length = 1;
	VkInstance instance = VkInstance(rd->get_driver_resource(RD::DRIVER_RESOURCE_TOPMOST_OBJECT, RID()));
	VkPhysicalDevice physical = VkPhysicalDevice(rd->get_driver_resource(RD::DRIVER_RESOURCE_PHYSICAL_DEVICE, RID()));
	device = VkDevice(rd->get_driver_resource(RD::DRIVER_RESOURCE_LOGICAL_DEVICE, RID()));
	NVSDK_NGX_Result result = NVSDK_NGX_VULKAN_Init_with_ProjectID("3a8cecba-5083-4f4b-9d25-9a39977f0157", NVSDK_NGX_ENGINE_TYPE_CUSTOM, VERSION_FULL_NAME, application_data_path.c_str(), instance, physical, device,
			PFN_vkGetInstanceProcAddr(get_instance), PFN_vkGetDeviceProcAddr(get_device), &feature_info);
	if (NVSDK_NGX_FAILED(result)) {
		finish_shutdown();
		print_verbose(vformat("NGX DLSS initialization unavailable (0x%x).", uint32_t(result)));
		return;
	}
	initialized = true;
	NVSDK_NGX_Parameter *capabilities = nullptr;
	result = NVSDK_NGX_VULKAN_GetCapabilityParameters(&capabilities);
	int available = 0, needs_driver = 0;
	if (NVSDK_NGX_SUCCEED(result) && capabilities) {
		capabilities->Get(NVSDK_NGX_Parameter_SuperSampling_Available, &available);
		capabilities->Get(NVSDK_NGX_Parameter_SuperSampling_NeedsUpdatedDriver, &needs_driver);
		NVSDK_NGX_VULKAN_DestroyParameters(capabilities);
	}
	supported.store(available != 0 && needs_driver == 0, std::memory_order_relaxed);
	if (!supported.load(std::memory_order_relaxed)) {
		finish_shutdown();
	}
#endif
}

void NGXDLSS::advance_frame(uint64_t p_frame) {
#ifdef NGX_DLSS_ENABLED
	current_frame = p_frame;
	for (uint32_t i = 0; i < retired.size();) {
		if (retired[i].after <= p_frame) {
			NVSDK_NGX_VULKAN_ReleaseFeature(retired[i].feature);
			NVSDK_NGX_VULKAN_DestroyParameters(retired[i].parameters);
			retired.remove_at_unordered(i);
		} else {
			i++;
		}
	}
#endif
}

void NGXDLSS::shutdown() {
#ifdef NGX_DLSS_ENABLED
	supported.store(false, std::memory_order_relaxed);
	stopping = true;
	if (initialized) {
		// Submit outstanding graph callbacks and wait for every GPU frame before
		// releasing external allocations; callback CPU lifetime alone is insufficient.
		flushing = true;
		RenderingDevice::get_singleton()->synchronize_external_resources();
		drained = true;
		for (const RetiredFeature &pending : retired) {
			NVSDK_NGX_VULKAN_ReleaseFeature(pending.feature);
			NVSDK_NGX_VULKAN_DestroyParameters(pending.parameters);
		}
		retired.clear();
		flushing = false;
	}
	finish_shutdown();
#endif
}

Ref<NGXDLSS::Context> NGXDLSS::create_context(const Size2i &p_internal_size, const Size2i &p_target_size) {
#ifdef NGX_DLSS_ENABLED
	if (!is_supported() || p_internal_size.x <= 0 || p_internal_size.y <= 0 || p_target_size.x < p_internal_size.x || p_target_size.y < p_internal_size.y) {
		return Ref<Context>();
	}
	Ref<ContextNGX> context;
	context.instantiate();
	context_count++;
	context->internal_size = p_internal_size;
	context->target_size = p_target_size;
	if (NVSDK_NGX_FAILED(NVSDK_NGX_VULKAN_AllocateParameters(&context->parameters))) {
		return Ref<Context>();
	}
	return context;
#else
	return Ref<Context>();
#endif
}
