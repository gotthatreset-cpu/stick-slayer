shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;
// The after-images he leaves with Quickstep.

uniform vec4 colour : source_color = vec4(0.35, 1.0, 0.92, 1.0);
uniform float left = 1.0;

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(colour.rgb, vec3(1.0), edge * 0.5);
	ALPHA = left * (0.30 + 0.45 * edge);
}
