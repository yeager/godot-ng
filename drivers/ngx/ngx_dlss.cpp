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

#include "servers/rendering/rendering_device.h"

#include <atomic>

#ifdef NGX_DLSS_ENABLED
#include "vulkan_upscale.h"

#include "core/io/dir_access.h"
#include "core/os/os.h"
#include "core/templates/local_vector.h"
#include "core/version.h"

#include <nvsdk_ngx_helpers_vk.h>
#include <nvsdk_ngx_helpers_dlssd_vk.h>
#include <nvsdk_ngx_vk.h>

#include <string>

#ifdef WINDOWS_ENABLED
#include <windows.h>
#else
#include <dlfcn.h>
#endif

namespace {
std::atomic<bool> supported{ false };
std::atomic<bool> rr_supported{ false };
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
	bool ray_reconstruction = false;

	bool failed() const override { return failure; }
	bool evaluate(void *p_command_buffer, const NGXDLSS::Texture &p_color, const NGXDLSS::Texture &p_depth, const NGXDLSS::Texture &p_motion, const NGXDLSS::Texture &p_output, const NGXDLSS::Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset, float p_near, float p_far, float p_vertical_fov, const NGXDLSS::RayReconstructionInputs *p_rr) override;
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

bool ContextNGX::evaluate(void *p_command_buffer, const NGXDLSS::Texture &p_color, const NGXDLSS::Texture &p_depth, const NGXDLSS::Texture &p_motion, const NGXDLSS::Texture &p_output, const NGXDLSS::Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset, float p_near, float p_far, float p_vertical_fov, const NGXDLSS::RayReconstructionInputs *p_rr) {
	std::atomic<bool> &available = ray_reconstruction ? rr_supported : supported;
	if (failure || !initialized || stopping || !p_command_buffer || !available.load(std::memory_order_relaxed)) {
		return false;
	}
	if (!p_color.image || !p_color.view || !p_depth.image || !p_depth.view || !p_motion.image || !p_motion.view || !p_output.image || !p_output.view || !p_final.image || !p_final.view) {
		failure = true;
		available.store(false, std::memory_order_relaxed);
		WARN_PRINT("NGX DLSS received an invalid texture snapshot; using spatial fallback.");
		return false;
	}
	if (ray_reconstruction) {
		auto valid_guide = [this](const NGXDLSS::Texture &p_guide) {
			return p_guide.view && p_guide.image && p_guide.width == uint32_t(internal_size.x) && p_guide.height == uint32_t(internal_size.y);
		};
		if (!p_rr || !valid_guide(p_rr->diffuse_albedo) || !valid_guide(p_rr->specular_albedo) || !valid_guide(p_rr->normal_roughness) || !valid_guide(p_rr->specular_hit_distance)) {
			first_frame = true;
			return false;
		}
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
		NVSDK_NGX_Result result;
		if (ray_reconstruction) {
			NVSDK_NGX_DLSSD_Create_Params rr = {};
			rr.InWidth = create.Feature.InWidth;
			rr.InHeight = create.Feature.InHeight;
			rr.InTargetWidth = create.Feature.InTargetWidth;
			rr.InTargetHeight = create.Feature.InTargetHeight;
			rr.InPerfQualityValue = create.Feature.InPerfQualityValue;
			rr.InFeatureCreateFlags = create.InFeatureCreateFlags;
			rr.InDenoiseMode = NVSDK_NGX_DLSS_Denoise_Mode_DLUnified;
			rr.InRoughnessMode = NVSDK_NGX_DLSS_Roughness_Mode_Packed;
			rr.InUseHWDepth = NVSDK_NGX_DLSS_Depth_Type_HW;
			result = NGX_VULKAN_CREATE_DLSSD_EXT1(device, commands, 1, 1, &feature, parameters, &rr);
		} else {
			result = NGX_VULKAN_CREATE_DLSS_EXT(commands, 1, 1, &feature, parameters, &create);
		}
		if (NVSDK_NGX_FAILED(result)) {
			failure = true;
			available.store(false, std::memory_order_relaxed);
			WARN_PRINT(vformat("NGX DLSS feature creation failed (0x%x); using spatial fallback.", uint32_t(result)));
			return false;
		}
	}

	NVSDK_NGX_Resource_VK color = texture_resource(p_color, false);
	NVSDK_NGX_Resource_VK depth = texture_resource(p_depth, false);
	NVSDK_NGX_Resource_VK motion = texture_resource(p_motion, false);
	NVSDK_NGX_Resource_VK output = texture_resource(p_output, true);
	auto configure_frame = [&](auto &p_params) {
		p_params.pInDepth = &depth;
		p_params.pInMotionVectors = &motion;
		p_params.InJitterOffsetX = p_jitter.x;
		p_params.InJitterOffsetY = p_jitter.y;
		p_params.InMVScaleX = float(internal_size.x);
		p_params.InMVScaleY = float(internal_size.y);
		p_params.InRenderSubrectDimensions.Width = internal_size.x;
		p_params.InRenderSubrectDimensions.Height = internal_size.y;
		p_params.InFrameTimeDeltaInMsec = MAX(p_delta_time, 0.000001f) * 1000.0f;
		p_params.InReset = first_frame || p_reset;
		p_params.InPreExposure = 1.0f;
		p_params.InExposureScale = 1.0f;
	};
	NVSDK_NGX_Result result;
	if (ray_reconstruction) {
		NVSDK_NGX_Resource_VK diffuse = texture_resource(p_rr->diffuse_albedo, false);
		NVSDK_NGX_Resource_VK specular = texture_resource(p_rr->specular_albedo, false);
		NVSDK_NGX_Resource_VK normal = texture_resource(p_rr->normal_roughness, false);
		NVSDK_NGX_Resource_VK hit = texture_resource(p_rr->specular_hit_distance, false);
		NVSDK_NGX_VK_DLSSD_Eval_Params rr = {};
		configure_frame(rr);
		rr.pInColor = &color;
		rr.pInOutput = &output;
		rr.pInDiffuseAlbedo = &diffuse;
		rr.pInSpecularAlbedo = &specular;
		rr.pInNormals = &normal;
		rr.pInSpecularHitDistance = &hit;
		// The SDK requires writable pointers for these input matrices.
		float view[16], clip[16];
		memcpy(view, p_rr->world_to_view, sizeof(view));
		memcpy(clip, p_rr->view_to_clip, sizeof(clip));
		rr.pInWorldToViewMatrix = view;
		rr.pInViewToClipMatrix = clip;
		result = NGX_VULKAN_EVALUATE_DLSSD_EXT(commands, feature, parameters, &rr);
	} else {
		NVSDK_NGX_VK_DLSS_Eval_Params evaluate = {};
		configure_frame(evaluate);
		evaluate.Feature.pInColor = &color;
		evaluate.Feature.pInOutput = &output;
		result = NGX_VULKAN_EVALUATE_DLSS_EXT(commands, feature, parameters, &evaluate);
	}
	if (NVSDK_NGX_FAILED(result)) {
		failure = true;
		available.store(false, std::memory_order_relaxed);
		WARN_PRINT(vformat("NGX DLSS evaluation failed (0x%x); using spatial fallback.", uint32_t(result)));
		return false;
	}
	publish_upscaled_image(commands, VkImage(p_output.image), VkImage(p_final.image), target_size);
	first_frame = false;
	return true;
}
} // namespace
#endif

NGXDLSS::Texture NGXDLSS::snapshot_texture(RID p_rid) {
	Texture result;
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
	return result;
}

bool NGXDLSS::is_compiled() {
#ifdef NGX_DLSS_ENABLED
	return true;
#else
	return false;
#endif
}

bool NGXDLSS::is_ray_reconstruction_supported() {
#ifdef NGX_DLSS_ENABLED
	return rr_supported.load(std::memory_order_relaxed);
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
	int rr_available = 0, rr_needs_driver = 0;
	if (NVSDK_NGX_SUCCEED(result) && capabilities) {
		capabilities->Get(NVSDK_NGX_Parameter_SuperSampling_Available, &available);
		capabilities->Get(NVSDK_NGX_Parameter_SuperSampling_NeedsUpdatedDriver, &needs_driver);
		capabilities->Get(NVSDK_NGX_Parameter_SuperSamplingDenoising_Available, &rr_available);
		capabilities->Get(NVSDK_NGX_Parameter_SuperSamplingDenoising_NeedsUpdatedDriver, &rr_needs_driver);
		NVSDK_NGX_VULKAN_DestroyParameters(capabilities);
	}
	supported.store(available != 0 && needs_driver == 0, std::memory_order_relaxed);
	rr_supported.store(rr_available != 0 && rr_needs_driver == 0, std::memory_order_relaxed);
	if (!is_supported() && !is_ray_reconstruction_supported()) {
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
	rr_supported.store(false, std::memory_order_relaxed);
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

Ref<NGXDLSS::Context> NGXDLSS::create_context(const Size2i &p_internal_size, const Size2i &p_target_size, bool p_ray_reconstruction) {
#ifdef NGX_DLSS_ENABLED
	if (!(p_ray_reconstruction ? is_ray_reconstruction_supported() : is_supported()) || p_internal_size.x <= 0 || p_internal_size.y <= 0 || p_target_size.x < p_internal_size.x || p_target_size.y < p_internal_size.y) {
		return Ref<Context>();
	}
	Ref<ContextNGX> context;
	context.instantiate();
	context_count++;
	context->ray_reconstruction = p_ray_reconstruction;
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
