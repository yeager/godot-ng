/**************************************************************************/
/*  xess_upscaler.cpp                                                    */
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

#include "xess_upscaler.h"

#ifdef XESS_SR_ENABLED
#include "core/templates/local_vector.h"
#include "drivers/ngx/vulkan_upscale.h"
#include "drivers/vulkan/godot_vulkan.h"
#include "servers/rendering/rendering_device.h"

#include <xess/xess_vk.h>

#include <atomic>
#include <windows.h>

namespace {
// Optional dispatcher. Only accept the application-local DLL, never the
// current working directory. Load at instance creation for extension queries.
struct XeSSAPI {
	HMODULE library = nullptr;
	decltype(&xessVKGetRequiredInstanceExtensions) instance_extensions = nullptr;
	decltype(&xessVKGetRequiredDeviceExtensions) device_extensions = nullptr;
	decltype(&xessVKGetRequiredDeviceFeatures) device_features = nullptr;
	decltype(&xessVKCreateContext) create = nullptr;
	decltype(&xessGetOptimalInputResolution) resolution = nullptr;
	decltype(&xessVKInit) init = nullptr;
	decltype(&xessSetVelocityScale) velocity_scale = nullptr;
	decltype(&xessVKExecute) execute = nullptr;
	decltype(&xessDestroyContext) destroy = nullptr;

	template <typename T>
	bool bind(T &r_func, const char *p_name) {
		FARPROC address = GetProcAddress(library, p_name);
		static_assert(sizeof(address) == sizeof(r_func));
		memcpy(&r_func, &address, sizeof(address));
		return r_func != nullptr;
	}

	bool load() {
		if (library) {
			return true;
		}
		Vector<wchar_t> path;
		path.resize(32768);
		DWORD length = GetModuleFileNameW(nullptr, path.ptrw(), path.size());
		if (!length || length >= DWORD(path.size())) {
			return false;
		}
		wchar_t *slash = wcsrchr(path.ptrw(), L'\\');
		constexpr wchar_t name[] = L"libxess.dll";
		if (!slash || (slash - path.ptr()) + 1 + sizeof(name) / sizeof(wchar_t) > size_t(path.size())) {
			return false;
		}
		memcpy(slash + 1, name, sizeof(name));
		library = LoadLibraryExW(path.ptr(), nullptr, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
		if (!library) {
			return false;
		}
		if (bind(instance_extensions, "xessVKGetRequiredInstanceExtensions") &&
				bind(device_extensions, "xessVKGetRequiredDeviceExtensions") &&
				bind(device_features, "xessVKGetRequiredDeviceFeatures") &&
				bind(create, "xessVKCreateContext") && bind(resolution, "xessGetOptimalInputResolution") &&
				bind(init, "xessVKInit") && bind(velocity_scale, "xessSetVelocityScale") &&
				bind(execute, "xessVKExecute") && bind(destroy, "xessDestroyContext")) {
			return true;
		}
		FreeLibrary(library);
		library = nullptr;
		return false;
	}

	~XeSSAPI() {
		if (library) {
			FreeLibrary(library);
		}
	}
};

XeSSAPI api;
uint32_t minimum_api = 0;
bool valid_instance = false;
VkInstance instance = VK_NULL_HANDLE;
VkPhysicalDevice physical = VK_NULL_HANDLE;
VkDevice device = VK_NULL_HANDLE;
std::atomic<bool> supported{ false };
bool drained = false;
uint64_t current_frame = 0;

struct Retired {
	xess_context_handle_t handle;
	uint64_t after;
};
LocalVector<Retired> retired;

bool all_enabled(uint32_t p_required_count, const char *const *p_required, uint32_t p_count, const char *const *p_names) {
	for (uint32_t i = 0; i < p_required_count; i++) {
		bool found = false;
		for (uint32_t j = 0; j < p_count; j++) {
			if (strcmp(p_required[i], p_names[j]) == 0) {
				found = true;
				break;
			}
		}
		if (!found) {
			return false;
		}
	}
	return true;
}

xess_vk_image_view_info describe(const NGXDLSS::Texture &p_texture, VkImageAspectFlags p_aspect) {
	xess_vk_image_view_info info = {};
	info.imageView = VkImageView(p_texture.view);
	info.image = VkImage(p_texture.image);
	info.subresourceRange = { p_aspect, 0, 1, 0, 1 };
	info.format = VkFormat(p_texture.format);
	info.width = p_texture.width;
	info.height = p_texture.height;
	return info;
}

class XeSSContext : public NGXDLSS::Context {
public:
	xess_context_handle_t handle = nullptr;
	Size2i internal_size;
	Size2i target_size;
	bool first_frame = true;
	bool failure = false;

	bool failed() const override { return failure; }

	bool evaluate(void *p_command_buffer, const NGXDLSS::Texture &p_color, const NGXDLSS::Texture &p_depth, const NGXDLSS::Texture &p_motion, const NGXDLSS::Texture &p_output, const NGXDLSS::Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset, float p_near, float p_far, float p_vertical_fov, const NGXDLSS::RayReconstructionInputs *p_rr) override {
		if (failure || !p_command_buffer || !XeSSUpscaler::is_supported()) {
			return false;
		}
		for (const NGXDLSS::Texture *texture : { &p_color, &p_depth, &p_motion, &p_output, &p_final }) {
			const Size2i &size = (texture == &p_output || texture == &p_final) ? target_size : internal_size;
			if (!texture->image || !texture->view || texture->width != uint32_t(size.x) || texture->height != uint32_t(size.y)) {
				failure = true;
				return false;
			}
		}
		xess_vk_execute_params_t frame = {};
		frame.colorTexture = describe(p_color, VK_IMAGE_ASPECT_COLOR_BIT);
		frame.depthTexture = describe(p_depth, VK_IMAGE_ASPECT_DEPTH_BIT);
		frame.velocityTexture = describe(p_motion, VK_IMAGE_ASPECT_COLOR_BIT);
		frame.outputTexture = describe(p_output, VK_IMAGE_ASPECT_COLOR_BIT);
		frame.jitterOffsetX = p_jitter.x;
		// Match the Intel Vulkan sample for a positive-height viewport.
		frame.jitterOffsetY = -p_jitter.y;
		frame.exposureScale = 1.0f;
		frame.resetHistory = first_frame || p_reset;
		frame.inputWidth = internal_size.x;
		frame.inputHeight = internal_size.y;

		VkCommandBuffer commands = VkCommandBuffer(p_command_buffer);
		xess_result_t result = api.execute(handle, commands, &frame);
		if (result < XESS_RESULT_SUCCESS) {
			failure = true;
			WARN_PRINT(vformat("XeSS-SR execution failed (%d), retaining spatial fallback.", int(result)));
			return false;
		}
		publish_upscaled_image(commands, VkImage(p_output.image), VkImage(p_final.image), target_size);
		first_frame = false;
		return true;
	}

	~XeSSContext() override {
		if (handle) {
			if (drained || (first_frame && !failure)) {
				api.destroy(handle);
			} else {
				retired.push_back({ handle, current_frame + RenderingDevice::get_singleton()->get_frame_delay() + 2 });
			}
		}
	}
};
} // namespace
#endif

bool XeSSUpscaler::is_compiled() {
#ifdef XESS_SR_ENABLED
	return true;
#else
	return false;
#endif
}

bool XeSSUpscaler::is_supported() {
#ifdef XESS_SR_ENABLED
	return supported.load(std::memory_order_relaxed);
#else
	return false;
#endif
}

Vector<CharString> XeSSUpscaler::required_instance_extensions() {
	Vector<CharString> result;
#ifdef XESS_SR_ENABLED
	uint32_t count = 0;
	const char *const *names = nullptr;
	if (api.load() && api.instance_extensions(&count, &names, &minimum_api) == XESS_RESULT_SUCCESS) {
		for (uint32_t i = 0; i < count; i++) {
			result.push_back(CharString(names[i]));
		}
	}
#endif
	return result;
}

void XeSSUpscaler::check_instance(const void *p_create_info) {
#ifdef XESS_SR_ENABLED
	const auto &info = *static_cast<const VkInstanceCreateInfo *>(p_create_info);
	uint32_t count = 0;
	const char *const *names = nullptr;
	valid_instance = api.library && info.pApplicationInfo &&
			api.instance_extensions(&count, &names, &minimum_api) == XESS_RESULT_SUCCESS &&
			info.pApplicationInfo->apiVersion >= minimum_api &&
			all_enabled(count, names, info.enabledExtensionCount, info.ppEnabledExtensionNames);
#endif
}

Vector<CharString> XeSSUpscaler::required_device_extensions(void *p_instance, void *p_physical) {
	Vector<CharString> result;
#ifdef XESS_SR_ENABLED
	uint32_t count = 0;
	const char *const *names = nullptr;
	if (valid_instance && api.device_extensions(VkInstance(p_instance), VkPhysicalDevice(p_physical), &count, &names) == XESS_RESULT_SUCCESS) {
		for (uint32_t i = 0; i < count; i++) {
			result.push_back(CharString(names[i]));
		}
	}
#endif
	return result;
}

bool XeSSUpscaler::try_create_device(void *p_instance, void *p_physical, const void *p_create_info, const void *p_allocator, void *r_device) {
#ifdef XESS_SR_ENABLED
	if (!valid_instance || device || !p_create_info || !r_device) {
		return false;
	}
	VkInstance vk_instance = VkInstance(p_instance);
	VkPhysicalDevice vk_physical = VkPhysicalDevice(p_physical);
	VkDeviceCreateInfo info = *static_cast<const VkDeviceCreateInfo *>(p_create_info);
	uint32_t count = 0;
	const char *const *names = nullptr;
	if (!info.pEnabledFeatures || api.device_extensions(vk_instance, vk_physical, &count, &names) != XESS_RESULT_SUCCESS ||
			!all_enabled(count, names, info.enabledExtensionCount, info.ppEnabledExtensionNames)) {
		return false;
	}

	// Intel patches writable feature structures. Preserve Godot's original
	// feature chain for a clean retry if the SDK or device rejects the request.
	VkPhysicalDeviceFeatures2 features = {};
	features.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2;
	features.features = *info.pEnabledFeatures;
	info.pEnabledFeatures = nullptr;
	VkPhysicalDeviceShaderFloat16Int8FeaturesKHR shader_features;
	VkPhysicalDeviceBufferDeviceAddressFeaturesKHR buffer_device_address_features;
	VkPhysicalDeviceVulkanMemoryModelFeaturesKHR vulkan_memory_model_features;
	VkPhysicalDeviceFragmentShadingRateFeaturesKHR fsr_features;
	VkPhysicalDeviceFragmentDensityMapFeaturesEXT fdm_features;
	VkPhysicalDeviceFragmentDensityMapOffsetFeaturesQCOM fdm_offset_features;
	VkPhysicalDevicePipelineCreationCacheControlFeatures pipeline_cache_control_features;
	VkPhysicalDeviceFaultFeaturesEXT device_fault_features;
	VkDeviceDeviceMemoryReportCreateInfoEXT memory_report_info;
	bool has_report = false;
	VkPhysicalDeviceAccelerationStructureFeaturesKHR acceleration_structure_features;
	VkPhysicalDeviceRayTracingPipelineFeaturesKHR raytracing_pipeline_features;
	VkPhysicalDeviceRayTracingValidationFeaturesNV raytracing_validation_features;
	VkPhysicalDeviceRayQueryFeaturesKHR ray_query_features;
	VkPhysicalDeviceVulkan11Features vulkan_1_1_features;
	VkPhysicalDevice16BitStorageFeaturesKHR storage_features;
	VkPhysicalDeviceMultiviewFeatures multiview_features;
	void **tail = &features.pNext;
	for (auto *item = static_cast<const VkBaseInStructure *>(info.pNext); item; item = item->pNext) {
		switch (item->sType) {
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_SHADER_FLOAT16_INT8_FEATURES_KHR:
				shader_features = *reinterpret_cast<const VkPhysicalDeviceShaderFloat16Int8FeaturesKHR *>(item);
				*tail = &shader_features;
				tail = &shader_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_BUFFER_DEVICE_ADDRESS_FEATURES_KHR:
				buffer_device_address_features = *reinterpret_cast<const VkPhysicalDeviceBufferDeviceAddressFeaturesKHR *>(item);
				*tail = &buffer_device_address_features;
				tail = &buffer_device_address_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_MEMORY_MODEL_FEATURES_KHR:
				vulkan_memory_model_features = *reinterpret_cast<const VkPhysicalDeviceVulkanMemoryModelFeaturesKHR *>(item);
				*tail = &vulkan_memory_model_features;
				tail = &vulkan_memory_model_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FRAGMENT_SHADING_RATE_FEATURES_KHR:
				fsr_features = *reinterpret_cast<const VkPhysicalDeviceFragmentShadingRateFeaturesKHR *>(item);
				*tail = &fsr_features;
				tail = &fsr_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FRAGMENT_DENSITY_MAP_FEATURES_EXT:
				fdm_features = *reinterpret_cast<const VkPhysicalDeviceFragmentDensityMapFeaturesEXT *>(item);
				*tail = &fdm_features;
				tail = &fdm_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FRAGMENT_DENSITY_MAP_OFFSET_FEATURES_QCOM:
				fdm_offset_features = *reinterpret_cast<const VkPhysicalDeviceFragmentDensityMapOffsetFeaturesQCOM *>(item);
				*tail = &fdm_offset_features;
				tail = &fdm_offset_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PIPELINE_CREATION_CACHE_CONTROL_FEATURES:
				pipeline_cache_control_features = *reinterpret_cast<const VkPhysicalDevicePipelineCreationCacheControlFeatures *>(item);
				*tail = &pipeline_cache_control_features;
				tail = &pipeline_cache_control_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FAULT_FEATURES_EXT:
				device_fault_features = *reinterpret_cast<const VkPhysicalDeviceFaultFeaturesEXT *>(item);
				*tail = &device_fault_features;
				tail = &device_fault_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_DEVICE_DEVICE_MEMORY_REPORT_CREATE_INFO_EXT:
				memory_report_info = *reinterpret_cast<const VkDeviceDeviceMemoryReportCreateInfoEXT *>(item);
				has_report = true;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ACCELERATION_STRUCTURE_FEATURES_KHR:
				acceleration_structure_features = *reinterpret_cast<const VkPhysicalDeviceAccelerationStructureFeaturesKHR *>(item);
				*tail = &acceleration_structure_features;
				tail = &acceleration_structure_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_RAY_TRACING_PIPELINE_FEATURES_KHR:
				raytracing_pipeline_features = *reinterpret_cast<const VkPhysicalDeviceRayTracingPipelineFeaturesKHR *>(item);
				*tail = &raytracing_pipeline_features;
				tail = &raytracing_pipeline_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_RAY_TRACING_VALIDATION_FEATURES_NV:
				raytracing_validation_features = *reinterpret_cast<const VkPhysicalDeviceRayTracingValidationFeaturesNV *>(item);
				*tail = &raytracing_validation_features;
				tail = &raytracing_validation_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_RAY_QUERY_FEATURES_KHR:
				ray_query_features = *reinterpret_cast<const VkPhysicalDeviceRayQueryFeaturesKHR *>(item);
				*tail = &ray_query_features;
				tail = &ray_query_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_1_FEATURES:
				vulkan_1_1_features = *reinterpret_cast<const VkPhysicalDeviceVulkan11Features *>(item);
				*tail = &vulkan_1_1_features;
				tail = &vulkan_1_1_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_16BIT_STORAGE_FEATURES_KHR:
				storage_features = *reinterpret_cast<const VkPhysicalDevice16BitStorageFeaturesKHR *>(item);
				*tail = &storage_features;
				tail = &storage_features.pNext;
				break;
			case VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_MULTIVIEW_FEATURES:
				multiview_features = *reinterpret_cast<const VkPhysicalDeviceMultiviewFeatures *>(item);
				*tail = &multiview_features;
				tail = &multiview_features.pNext;
				break;
			default:
				return false;
		}
	}
	*tail = nullptr;
	void *chain = &features;
	if (api.device_features(vk_instance, vk_physical, &chain) != XESS_RESULT_SUCCESS) {
		return false;
	}
	memory_report_info.pNext = chain;
	info.pNext = has_report ? &memory_report_info : chain;
	VkDevice candidate = VK_NULL_HANDLE;
	if (vkCreateDevice(vk_physical, &info, static_cast<const VkAllocationCallbacks *>(p_allocator), &candidate) != VK_SUCCESS) {
		return false;
	}
	instance = vk_instance;
	physical = vk_physical;
	device = candidate;
	*static_cast<VkDevice *>(r_device) = candidate;
	return true;
#else
	return false;
#endif
}

void XeSSUpscaler::initialize() {
#ifdef XESS_SR_ENABLED
	RenderingDevice *rd = RenderingDevice::get_singleton();
	if (!device || !rd || VkDevice(rd->get_driver_resource(RenderingDevice::DRIVER_RESOURCE_LOGICAL_DEVICE, RID())) != device) {
		return;
	}
	drained = false;
	current_frame = 0;
	xess_context_handle_t probe = nullptr;
	if (api.create(instance, physical, device, &probe) >= XESS_RESULT_SUCCESS && probe) {
		api.destroy(probe);
		supported.store(true, std::memory_order_relaxed);
	}
#endif
}

void XeSSUpscaler::advance_frame(uint64_t p_frame) {
#ifdef XESS_SR_ENABLED
	current_frame = p_frame;
	for (uint32_t i = retired.size(); i > 0; --i) {
		if (retired[i - 1].after <= p_frame) {
			api.destroy(retired[i - 1].handle);
			retired.remove_at_unordered(i - 1);
		}
	}
#endif
}

void XeSSUpscaler::shutdown() {
#ifdef XESS_SR_ENABLED
	if (supported.exchange(false)) {
		vkDeviceWaitIdle(device);
		drained = true;
		advance_frame(UINT64_MAX);
	}
	instance = VK_NULL_HANDLE;
	physical = VK_NULL_HANDLE;
	device = VK_NULL_HANDLE;
	valid_instance = false;
#endif
}

Ref<NGXDLSS::Context> XeSSUpscaler::create_context(const Size2i &p_internal_size, const Size2i &p_target_size) {
#ifdef XESS_SR_ENABLED
	if (!is_supported() || p_internal_size.x <= 0 || p_internal_size.y <= 0 ||
			p_internal_size.x > p_target_size.x || p_internal_size.y > p_target_size.y) {
		return {};
	}
	Ref<XeSSContext> context;
	context.instantiate();
	context->internal_size = p_internal_size;
	context->target_size = p_target_size;
	if (api.create(instance, physical, device, &context->handle) < XESS_RESULT_SUCCESS || !context->handle) {
		return {};
	}

	// Use the nearest preset in the SDK's supported dynamic range. Neither
	// the optimal scale nor the valid range is constant across XeSS versions.
	xess_vk_init_params_t params = {};
	params.outputResolution = { uint32_t(p_target_size.x), uint32_t(p_target_size.y) };
	params.initFlags = XESS_INIT_FLAG_INVERTED_DEPTH | XESS_INIT_FLAG_ENABLE_AUTOEXPOSURE;
	uint32_t best = UINT32_MAX;
	const uint32_t width = p_internal_size.x;
	const uint32_t height = p_internal_size.y;
	for (int mode = XESS_QUALITY_SETTING_AA; mode >= XESS_QUALITY_SETTING_ULTRA_PERFORMANCE; --mode) {
		xess_2d_t optimal = {}, minimum = {}, maximum = {};
		const auto quality = xess_quality_settings_t(mode);
		if (api.resolution(context->handle, &params.outputResolution, quality, &optimal, &minimum, &maximum) < XESS_RESULT_SUCCESS ||
				width < minimum.x || width > maximum.x || height < minimum.y || height > maximum.y) {
			continue;
		}
		const uint32_t difference = (optimal.x > width ? optimal.x - width : width - optimal.x) + (optimal.y > height ? optimal.y - height : height - optimal.y);
		if (difference < best) {
			params.qualitySetting = quality;
			best = difference;
		}
	}
	if (best == UINT32_MAX || api.init(context->handle, &params) < XESS_RESULT_SUCCESS ||
			api.velocity_scale(context->handle, float(width), float(height)) < XESS_RESULT_SUCCESS) {
		WARN_PRINT_ONCE("XeSS-SR could not initialize at the selected resolution. Using spatial fallback.");
		return {};
	}
	return context;
#else
	return {};
#endif
}
