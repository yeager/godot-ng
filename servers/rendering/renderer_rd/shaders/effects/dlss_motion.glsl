#[compute]

#version 450

#VERSION_DEFINES

#extension GL_EXT_samplerless_texture_functions : require
#include "motion_vector_inc.glsl"

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rg16f, set = 0, binding = 0) uniform restrict writeonly image2D decoded_motion;
layout(set = 1, binding = 0) uniform texture2D source_motion;
layout(set = 2, binding = 0) uniform texture2D source_depth;
layout(push_constant, std430) uniform Params {
	vec4 resolution;
	mat4 reprojection;
}
params;

void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(pixel, ivec2(params.resolution.xy)))) {
		return;
	}
	vec2 motion = texelFetch(source_motion, pixel, 0).rg;
	if (all(lessThanEqual(motion, vec2(-1.0)))) {
		float depth = texelFetch(source_depth, pixel, 0).r;
		vec2 uv = (vec2(pixel) + .5) / params.resolution.xy;
		motion = derive_motion_vector(uv, depth, params.reprojection);
	}
	imageStore(decoded_motion, pixel, vec4(motion, 0.0, 0.0));
}
