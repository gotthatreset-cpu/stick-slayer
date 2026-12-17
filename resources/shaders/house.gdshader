shader_type spatial;
// Vertex colours, flat faces, soft two-tone light. See scripts/game3d/house.gd.
// Vertex colours are LINEAR, which is how a .glb brings them. A mesh built in
// code has to say colour.srgb_to_linear().

uniform vec4 tint : source_color = vec4(1.0);
// A blow: pales the whole thing. 0 to 1.
uniform float flash = 0.0;
uniform vec4 flash_colour : source_color = vec4(1.0);
// 0 is whole, 1 is gone, in grains.
uniform float gone = 0.0;
// Light of its own, as a share of its colour.
uniform float glow = 0.0;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

float grain(vec2 at) {
	return fract(52.9829189 * fract(dot(floor(at), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	if (gone > 0.0 && grain(FRAGCOORD.xy) < gone) {
		discard;
	}
	vec3 paint = COLOR.rgb;
	// The PC's renderer works in sRGB and the phone's in linear. It converts
	// uniforms by itself, but not what a mesh brings.
	if (OUTPUT_IS_SRGB) {
		paint = mix(1.055 * pow(paint, vec3(1.0 / 2.4)) - 0.055, paint * 12.92,
			vec3(lessThan(paint, vec3(0.0031308))));
	}
	paint *= tint.rgb;
	ALBEDO = mix(paint, flash_colour.rgb, flash);
	EMISSION = ALBEDO * max(glow, flash * 0.7);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// Half-Lambert, so that the dark side of a hero is still a colour.
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += lit * lit * ATTENUATION * LIGHT_COLOR / PI * 1.15;
}
