/**************************************************************************/
/*  dlss.h                                                                */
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

#pragma once

#include "core/templates/local_vector.h"
#include "drivers/ngx/ngx_dlss.h"
#include "drivers/xess/xess_upscaler.h"
#include "drivers/fidelityfx/fidelityfx_upscaler.h"
#include "servers/rendering/rendering_server_enums.h"
#include "servers/rendering/renderer_rd/shader_rd.h"
#include "servers/rendering/renderer_rd/shaders/effects/dlss_motion.glsl.gen.h"

namespace RendererRD {
class DLSSContext : public RefCounted {
public:
	Ref<NGXDLSS::Context> backend;
	RID decoded_motion;
	RID scratch_output;
	Size2i internal_size;
	~DLSSContext();
};

class DLSSEffect {
	struct QueuedFrame;
	LocalVector<QueuedFrame *> queued_frames;
	static void _evaluate(RenderingDeviceDriver *p_driver, RDD::CommandBufferID p_commands, void *p_data);
	DlssMotionShaderRD shader;
	RID version;
	RID pipeline;

public:
	struct Parameters {
		Ref<DLSSContext> context;
		RID color, depth, velocity, output;
		Vector2 jitter;
		Projection reprojection;
		float delta_time = 0.0f;
		float near_plane = 0;
		float far_plane = 0;
		float vertical_fov = 0;
		RID guides[4];
		NGXDLSS::RayReconstructionInputs rr;
		bool reconstruct = false;
		bool reset = false;
	};
	DLSSEffect();
	~DLSSEffect();
	void begin_frame();
	Ref<DLSSContext> create_context(Size2i p_internal_size, Size2i p_target_size, RD::DataFormat p_format, RSE::ViewportScaling3DMode p_mode);
	void upscale(const Parameters &p_parameters);
};
} //namespace RendererRD
