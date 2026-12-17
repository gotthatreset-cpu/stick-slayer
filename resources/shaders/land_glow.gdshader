shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The light round a lamp, and the pool of it on the ground. One quad each, many
// to a draw. INSTANCE_CUSTOM.x: 1 faces the camera, 0 lies on the road;
// y is where it is in its flickering.

uniform vec4 waves = vec4(1.5, 0.052, 0.6, 0.131);
uniform vec2 turns = vec2(0.0);
uniform float strength = 1.0;

varying float lit;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	at.z += sin(at.x * waves.y + turns.x) * waves.x + sin(at.x * waves.w + turns.y) * waves.z;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 across = INSTANCE_CUSTOM.x > 0.5 ? INV_VIEW_MATRIX[0].xyz : vec3(1.0, 0.0, 0.0);
	vec3 up = INSTANCE_CUSTOM.x > 0.5 ? INV_VIEW_MATRIX[1].xyz : vec3(0.0, 0.0, 1.0);
	vec3 place = at + (across * VERTEX.x + up * VERTEX.y) * size;
	if (INSTANCE_CUSTOM.x > 0.5) {
		place += INV_VIEW_MATRIX[2].xyz * 0.4;  // in front of the lamp itself
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
	lit = strength * (0.90 + 0.07 * sin(TIME * 7.0 + INSTANCE_CUSTOM.y) + 0.05 * sin(TIME * 17.0 + INSTANCE_CUSTOM.y * 3.0));
}

void fragment() {
	float far = length(UV - vec2(0.5)) * 2.0;
	float soft = clamp(1.0 - far, 0.0, 1.0);
	vec3 paint = COLOR.rgb;
	// The PC's renderer works in sRGB and the phone's in linear. It converts
	// uniforms by itself, but not what a mesh brings.
	if (OUTPUT_IS_SRGB) {
		soft = pow(soft, 0.8);
		paint = mix(1.055 * pow(max(paint, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, paint * 12.92,
			vec3(lessThan(paint, vec3(0.0031308))));
	}
	ALBEDO = paint * (soft * soft * 0.75 + pow(soft, 6.0) * 0.5) * lit;
}
