shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The fight's effects in the world: what resources/shaders/fx.gdshader is for
// those on the screen. Every picture is one instance of a square; its place on
// the sheet comes in INSTANCE_CUSTOM. Alpha of 2 and more means light.

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;

varying vec4 ink;

void vertex() {
	ink = COLOR;
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}

vec3 linear_of(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void fragment() {
	vec4 picture = texture(sheet, UV);
	float lit = step(1.5, ink.a);
	float seen = picture.a * (ink.a - 2.0 * lit);
	vec3 colour = picture.rgb * ink.rgb;
	// The PC's renderer works in sRGB and the phone's in linear, and neither
	// converts what an instance brings. See house.gdshader.
	ALBEDO = (OUTPUT_IS_SRGB ? colour : linear_of(colour)) * seen;
	ALPHA = seen * (1.0 - lit);
}
