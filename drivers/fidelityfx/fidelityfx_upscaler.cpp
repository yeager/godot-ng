/**************************************************************************/
/*  fidelityfx_upscaler.cpp                                               */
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


#include "fidelityfx_upscaler.h"

#ifdef FIDELITYFX_ENABLED
#include "core/templates/local_vector.h"
#include "drivers/ngx/vulkan_upscale.h"
#include "servers/rendering/rendering_device.h"

// AMD's Windows loader converts GetProcAddress results to SDK function pointers.
#if defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wcast-function-type"
#elif defined(_MSC_VER)
#pragma warning(push)
#pragma warning(disable : 4191)
#endif
#include <api/include/ffx_api_loader.h>
#if defined(__GNUC__)
#pragma GCC diagnostic pop
#elif defined(_MSC_VER)
#pragma warning(pop)
#endif
#include <api/include/vk/ffx_api_vk.h>
#include <upscalers/include/ffx_upscale.h>

#include <atomic>

namespace {
std::atomic_bool supported{ false };
HMODULE loader = nullptr;
ffxFunctions api = {};
ffxCreateBackendVKDesc backend = {};
uint64_t frame_number = 0;
uint32_t active = 0;
bool drained = false;

struct Pending {
	ffxContext context;
	uint64_t after;
};
LocalVector<Pending> retired;

void unload_if_unused() {
	if (loader && drained && !active) {
		FreeLibrary(loader);
		loader = nullptr;
		api = {};
		backend = {};
	}
}

FfxApiResource resource(const NGXDLSS::Texture &p_texture, bool p_write = false) {
	VkImageCreateInfo image = {};
	image.sType = VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO;
	image.imageType = VK_IMAGE_TYPE_2D;
	image.extent = { p_texture.width, p_texture.height, 1 };
	image.format = VkFormat(p_texture.format);
	image.arrayLayers = 1;
	image.mipLevels = 1;
	image.samples = VK_SAMPLE_COUNT_1_BIT;
	image.usage = p_write ? VK_IMAGE_USAGE_STORAGE_BIT : VK_IMAGE_USAGE_SAMPLED_BIT;
	VkImage handle = VkImage(p_texture.image);
	return ffxApiGetResourceVK(handle, ffxApiGetImageResourceDescriptionVK(handle, image, 0),
			p_write ? FFX_API_RESOURCE_STATE_UNORDERED_ACCESS : FFX_API_RESOURCE_STATE_COMPUTE_READ);
}

class FidelityFXContext : public NGXDLSS::Context {
	bool first_frame = true;
	std::atomic_bool failure{ false };

public:
	ffxContext context = nullptr;
	Size2i target;

	bool failed() const override { return failure.load(); }

	bool evaluate(void *p_command_buffer, const NGXDLSS::Texture &p_color, const NGXDLSS::Texture &p_depth, const NGXDLSS::Texture &p_motion, const NGXDLSS::Texture &p_output, const NGXDLSS::Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset, float p_near, float p_far, float p_vertical_fov, const NGXDLSS::RayReconstructionInputs *p_rr) override {
		if (failed() || !supported.load() || !p_command_buffer || !p_color.image || !p_depth.image || !p_motion.image || !p_output.image || !p_final.image || p_near <= 0 || p_far <= p_near || p_vertical_fov <= 0) {
			return false;
		}
		ffxDispatchDescUpscale dispatch = {};
		dispatch.header.type = FFX_API_DISPATCH_DESC_TYPE_UPSCALE;
		dispatch.commandList = p_command_buffer;
		dispatch.color = resource(p_color);
		dispatch.depth = resource(p_depth);
		dispatch.motionVectors = resource(p_motion);
		dispatch.output = resource(p_output, true);
		dispatch.jitterOffset = { float(p_jitter.x), float(p_jitter.y) };
		dispatch.motionVectorScale = { float(p_color.width), float(p_color.height) };
		dispatch.renderSize = { p_color.width, p_color.height };
		dispatch.upscaleSize = { p_output.width, p_output.height };
		dispatch.frameTimeDelta = MAX(p_delta_time, 0.000001f) * 1000.0f;
		dispatch.preExposure = 1.0f;
		dispatch.reset = first_frame || p_reset;
		dispatch.cameraNear = p_near;
		dispatch.cameraFar = p_far;
		dispatch.cameraFovAngleVertical = p_vertical_fov;
		dispatch.viewSpaceToMetersFactor = 1.0f;
		if (api.Dispatch(&context, &dispatch.header) != FFX_API_RETURN_OK) {
			failure.store(true);
			WARN_PRINT_ONCE("FidelityFX Vulkan dispatch failed. Using spatial fallback.");
			return false;
		}
		publish_upscaled_image(VkCommandBuffer(p_command_buffer), VkImage(p_output.image), VkImage(p_final.image), target);
		first_frame = false;
		return true;
	}

	~FidelityFXContext() override {
		if (context) {
			if (drained) {
				api.DestroyContext(&context, nullptr);
			} else {
				retired.push_back({ context, frame_number + RD::get_singleton()->get_frame_delay() + 2 });
			}
			active--;
			unload_if_unused();
		}
	}
};
} // namespace
#endif

bool FidelityFXUpscaler::is_compiled() {
#ifdef FIDELITYFX_ENABLED
	return true;
#else
	return false;
#endif
}

bool FidelityFXUpscaler::is_supported() {
#ifdef FIDELITYFX_ENABLED
	return supported.load();
#else
	return false;
#endif
}

void FidelityFXUpscaler::initialize() {
#ifdef FIDELITYFX_ENABLED
	RD *rd = RD::get_singleton();
	if (!rd || loader || rd->get_device_api_name() != "Vulkan") {
		return;
	}
	// Avoid searching the current working directory for the optional loader.
	loader = LoadLibraryExW(L"amd_fidelityfx_loader_vk.dll", nullptr, LOAD_LIBRARY_SEARCH_APPLICATION_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
	if (!loader) {
		return;
	}
	drained = false;
	ffxLoadFunctions(&api, loader);
	backend.header.type = FFX_API_CREATE_CONTEXT_DESC_TYPE_BACKEND_VK;
	backend.deviceContext.vkDevice = VkDevice(rd->get_driver_resource(RD::DRIVER_RESOURCE_LOGICAL_DEVICE, RID()));
	backend.deviceContext.vkPhysicalDevice = VkPhysicalDevice(rd->get_driver_resource(RD::DRIVER_RESOURCE_PHYSICAL_DEVICE, RID()));
	backend.deviceContext.vkDeviceProcAddr = vkGetDeviceProcAddr;
	uint64_t versions = 0;
	ffxQueryDescGetVersions query = {};
	query.header.type = FFX_API_QUERY_DESC_TYPE_GET_VERSIONS;
	query.createDescType = FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE;
	query.device = &backend.deviceContext;
	query.outputCount = &versions;
	if (!api.CreateContext || !api.Dispatch || !api.DestroyContext || !api.Query || api.Query(nullptr, &query.header) != FFX_API_RETURN_OK || !versions) {
		drained = true;
		unload_if_unused();
		return;
	}
	supported.store(true);
#endif
}

void FidelityFXUpscaler::advance_frame(uint64_t p_frame) {
#ifdef FIDELITYFX_ENABLED
	frame_number = p_frame;
	for (uint32_t i = 0; i < retired.size();) {
		if (retired[i].after <= p_frame) {
			api.DestroyContext(&retired[i].context, nullptr);
			retired.remove_at_unordered(i);
		} else {
			i++;
		}
	}
#endif
}

void FidelityFXUpscaler::shutdown() {
#ifdef FIDELITYFX_ENABLED
	if (supported.exchange(false)) {
		RD::get_singleton()->synchronize_external_resources();
		drained = true;
		for (Pending &pending : retired) {
			api.DestroyContext(&pending.context, nullptr);
		}
		retired.clear();
		unload_if_unused();
	}
#endif
}

Ref<NGXDLSS::Context> FidelityFXUpscaler::create_context(const Size2i &p_internal_size, const Size2i &p_target_size) {
#ifdef FIDELITYFX_ENABLED
	if (!is_supported() || p_internal_size.x <= 0 || p_internal_size.y <= 0 || p_internal_size.x > p_target_size.x || p_internal_size.y > p_target_size.y) {
		return {};
	}
	ffxCreateContextDescUpscaleVersion version = {};
	version.header.type = FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE_VERSION;
	version.version = FFX_UPSCALER_VERSION;
	version.header.pNext = &backend.header;
	ffxCreateContextDescUpscale desc = {};
	desc.header.type = FFX_API_CREATE_CONTEXT_DESC_TYPE_UPSCALE;
	desc.header.pNext = &version.header;
	desc.flags = FFX_UPSCALE_ENABLE_HIGH_DYNAMIC_RANGE | FFX_UPSCALE_ENABLE_DEPTH_INVERTED | FFX_UPSCALE_ENABLE_AUTO_EXPOSURE;
	desc.maxRenderSize = { uint32_t(p_internal_size.x), uint32_t(p_internal_size.y) };
	desc.maxUpscaleSize = { uint32_t(p_target_size.x), uint32_t(p_target_size.y) };
	ffxContext handle = nullptr;
	if (api.CreateContext(&handle, &desc.header, nullptr) != FFX_API_RETURN_OK || !handle) {
		WARN_PRINT_ONCE("FidelityFX Vulkan context creation failed. Using spatial fallback.");
		return {};
	}
	Ref<FidelityFXContext> result;
	result.instantiate();
	result->context = handle;
	result->target = p_target_size;
	active++;
	return result;
#else
	return {};
#endif
}
