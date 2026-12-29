/**************************************************************************/
/*  dlss.cpp                                                                */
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

#include "dlss.h"

#include "../effects/copy_effects.h"
#include "../uniform_set_cache_rd.h"

using namespace RendererRD;

struct DLSSEffect::QueuedFrame {
	Parameters parameters;
	NGXDLSS::Texture color, depth, motion, scratch, output;
	bool completed = false;
};

DLSSContext::~DLSSContext() {
	if (RD::get_singleton()) {
		if (decoded_motion.is_valid()) {
			RD::get_singleton()->free_rid(decoded_motion);
		}
		if (scratch_output.is_valid()) {
			RD::get_singleton()->free_rid(scratch_output);
		}
	}
}

DLSSEffect::DLSSEffect() {
	NGXDLSS::initialize();
	XeSSUpscaler::initialize();
	FidelityFXUpscaler::initialize();
	if (!NGXDLSS::is_supported() && !NGXDLSS::is_ray_reconstruction_supported() && !XeSSUpscaler::is_supported() && !FidelityFXUpscaler::is_supported()) {
		return;
	}
	Vector<String> modes;
	modes.push_back("");
	shader.initialize(modes, "");
	version = shader.version_create();
	pipeline = RD::get_singleton()->compute_pipeline_create(shader.version_get_shader(version, 0));
}

DLSSEffect::~DLSSEffect() {
	NGXDLSS::shutdown();
	XeSSUpscaler::shutdown();
	FidelityFXUpscaler::shutdown();
	for (QueuedFrame *frame : queued_frames) {
		memdelete(frame);
	}
	queued_frames.clear();
	if (version.is_valid()) {
		shader.version_free(version);
	}
}

Ref<DLSSContext> DLSSEffect::create_context(Size2i p_internal_size, Size2i p_target_size, RD::DataFormat p_format, RSE::ViewportScaling3DMode p_mode) {
	Ref<NGXDLSS::Context> backend;
	if (p_mode == RSE::VIEWPORT_SCALING_3D_MODE_XESS) {
		backend = XeSSUpscaler::create_context(p_internal_size, p_target_size);
	} else if (p_mode == RSE::VIEWPORT_SCALING_3D_MODE_FIDELITYFX) {
		backend = FidelityFXUpscaler::create_context(p_internal_size, p_target_size);
	} else {
		backend = NGXDLSS::create_context(p_internal_size, p_target_size, p_mode == RSE::VIEWPORT_SCALING_3D_MODE_DLSS_RR);
	}
	if (backend.is_null()) {
		return Ref<DLSSContext>();
	}
	Ref<DLSSContext> context;
	context.instantiate();
	context->backend = backend;
	context->internal_size = p_internal_size;
	RD::TextureFormat format;
	format.width = p_internal_size.x;
	format.height = p_internal_size.y;
	format.format = RD::DATA_FORMAT_R16G16_SFLOAT;
	format.usage_bits = RD::TEXTURE_USAGE_SAMPLING_BIT | RD::TEXTURE_USAGE_STORAGE_BIT;
	context->decoded_motion = RD::get_singleton()->texture_create(format, RD::TextureView());
	format.width = p_target_size.x;
	format.height = p_target_size.y;
	format.format = p_format;
	format.usage_bits |= RD::TEXTURE_USAGE_CAN_COPY_FROM_BIT;
	context->scratch_output = RD::get_singleton()->texture_create(format, RD::TextureView());
	if (context->decoded_motion.is_null() || context->scratch_output.is_null()) {
		return Ref<DLSSContext>();
	}
	return context;
}

void DLSSEffect::_evaluate(RenderingDeviceDriver *p_driver, RDD::CommandBufferID p_commands, void *p_data) {
	QueuedFrame *frame = static_cast<QueuedFrame *>(p_data);
	const Parameters &p = frame->parameters;
	p.context->backend->evaluate(p_driver->command_buffer_get_native_handle(p_commands), frame->color, frame->depth, frame->motion, frame->scratch, frame->output, p.jitter, p.delta_time, p.reset, p.near_plane, p.far_plane, p.vertical_fov, p.reconstruct ? &p.rr : nullptr);
	frame->completed = true;
}

void DLSSEffect::begin_frame() {
	for (uint32_t i = 0; i < queued_frames.size();) {
		if (queued_frames[i]->completed) {
			memdelete(queued_frames[i]);
			queued_frames.remove_at_unordered(i);
		} else {
			i++;
		}
	}
}

void DLSSEffect::upscale(const Parameters &p_parameters) {
	RD *rd = RD::get_singleton();
	// Always produce a valid frame before trying NGX. Scratch output is only
	// published from the callback if evaluation succeeds.
	RD::TextureFormat target = rd->texture_get_format(p_parameters.output);
	CopyEffects::get_singleton()->copy_to_rect(p_parameters.color, p_parameters.output, Rect2i(0, 0, target.width, target.height), false, false, true);
	const Ref<DLSSContext> &context = p_parameters.context;
	if (context.is_null() || context->backend->failed()) {
		return;
	}
	RID shader_rid = shader.version_get_shader(version, 0);
	RD::Uniform decoded(RD::UNIFORM_TYPE_IMAGE, 0, context->decoded_motion);
	RD::Uniform source(RD::UNIFORM_TYPE_TEXTURE, 0, p_parameters.velocity);
	RD::Uniform depth(RD::UNIFORM_TYPE_TEXTURE, 0, p_parameters.depth);
	RD::ComputeListID list = rd->compute_list_begin();
	rd->compute_list_bind_compute_pipeline(list, pipeline);
	rd->compute_list_bind_uniform_set(list, UniformSetCacheRD::get_singleton()->get_cache(shader_rid, 0, decoded), 0);
	rd->compute_list_bind_uniform_set(list, UniformSetCacheRD::get_singleton()->get_cache(shader_rid, 1, source), 1);
	rd->compute_list_bind_uniform_set(list, UniformSetCacheRD::get_singleton()->get_cache(shader_rid, 2, depth), 2);
	float constants[20] = { float(context->internal_size.x), float(context->internal_size.y), 0.0f, 0.0f };
	for (int column = 0; column < 4; column++) {
		for (int row = 0; row < 4; row++) {
			constants[4 + column * 4 + row] = p_parameters.reprojection[column][row];
		}
	}
	rd->compute_list_set_push_constant(list, constants, sizeof(constants));
	rd->compute_list_dispatch_threads(list, context->internal_size.x, context->internal_size.y, 1);
	rd->compute_list_end();
	RD::CallbackResource resources[9];
	resources[0].rid = p_parameters.color;
	resources[1].rid = p_parameters.depth;
	resources[2].rid = context->decoded_motion;
	resources[3].rid = context->scratch_output;
	resources[4].rid = p_parameters.output;
	for (int i = 0; i < 3; i++) {
		resources[i].usage = RD::CALLBACK_RESOURCE_USAGE_TEXTURE_SAMPLE;
	}
	resources[3].usage = RD::CALLBACK_RESOURCE_USAGE_GENERAL;
	resources[4].usage = RD::CALLBACK_RESOURCE_USAGE_GENERAL;
	QueuedFrame *frame = memnew(QueuedFrame);
	frame->parameters = p_parameters;
	if (p_parameters.reconstruct) {
		for (int i = 0; i < 4; i++) {
			resources[5 + i].rid = p_parameters.guides[i];
			resources[5 + i].usage = RD::CALLBACK_RESOURCE_USAGE_TEXTURE_SAMPLE;
		}
		auto &rr = frame->parameters.rr;
		rr.diffuse_albedo = NGXDLSS::snapshot_texture(p_parameters.guides[0]);
		rr.specular_albedo = NGXDLSS::snapshot_texture(p_parameters.guides[1]);
		rr.normal_roughness = NGXDLSS::snapshot_texture(p_parameters.guides[2]);
		rr.specular_hit_distance = NGXDLSS::snapshot_texture(p_parameters.guides[3]);
	}
	frame->color = NGXDLSS::snapshot_texture(p_parameters.color);
	frame->depth = NGXDLSS::snapshot_texture(p_parameters.depth);
	frame->motion = NGXDLSS::snapshot_texture(context->decoded_motion);
	frame->scratch = NGXDLSS::snapshot_texture(context->scratch_output);
	frame->output = NGXDLSS::snapshot_texture(p_parameters.output);
	if (rd->driver_callback_add(_evaluate, frame, VectorView<RD::CallbackResource>(resources, p_parameters.reconstruct ? 9 : 5)) != OK) {
		memdelete(frame);
	} else {
		queued_frames.push_back(frame);
	}
}
