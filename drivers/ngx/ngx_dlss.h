/**************************************************************************/
/*  ngx_dlss.h                                                                */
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

#include "core/math/vector2.h"
#include "core/math/vector2i.h"
#include "core/object/ref_counted.h"
#include "core/string/ustring.h"
#include "core/templates/rid.h"
#include "core/templates/vector.h"

// Optional NVIDIA NGX backend. Public headers and non-NVIDIA builds need no SDK.
class NGXDLSS {
public:
	struct Texture {
		uint64_t image = 0;
		uint64_t view = 0;
		uint32_t format = 0;
		uint32_t width = 0;
		uint32_t height = 0;
	};
	static Texture snapshot_texture(RID p_rid); // Capture before graph submission, while the RID is valid.
	class Context : public RefCounted {
	public:
		virtual bool evaluate(void *p_command_buffer, const Texture &p_color, const Texture &p_depth, const Texture &p_motion, const Texture &p_output, const Texture &p_final, const Vector2 &p_jitter, float p_delta_time, bool p_reset) { return false; }
		virtual bool failed() const { return true; }
		virtual ~Context() = default;
	};

	static bool is_compiled();
	static bool is_supported(); // Cached atomic result; safe from the main thread.
	static void initialize(); // Render thread, after Vulkan device creation.
	static void advance_frame(uint64_t p_frame); // Retire SDK features after GPU frame fences.
	static void shutdown(); // Defers SDK teardown until outstanding contexts retire.
	static Vector<CharString> required_instance_extensions();
	static Vector<CharString> required_device_extensions();
	static Ref<Context> create_context(const Size2i &p_internal_size, const Size2i &p_target_size);
};
