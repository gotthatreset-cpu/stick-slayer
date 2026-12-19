shader_type spatial;
// house.gdshader, with what only monsters need: facets that shine by themselves
// (vertex alpha under 1), and a light round the edge for elites and for rage.
// Vertex colours are LINEAR. One material to a monster: scripts/game3d/monster_body.gd.

uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform vec4 flash_colour : source_color = vec4(1.0);
uniform float gone = 0.0;
// Its alpha is how strong it is.
uniform vec4 rim : source_color = vec4(0.0);

float grain(vec2 at) {
	return fract(52.9829189 * fract(dot(floor(at), vec2(0.06711056, 0.00583715))));
}

// The Compatibility renderer (PC, web) works in sRGB and the Mobile one (iPhone) does
// not; a source_color uniform knows that, and a vertex colour has to be told.
vec3 for_screen(vec3 paint) {
	if (OUTPUT_IS_SRGB) {
		return mix(1.055 * pow(paint, vec3(1.0 / 2.4)) - 0.055, paint * 12.92,
			vec3(lessThan(paint, vec3(0.0031308))));
	}
	return paint;
}

void fragment() {
	if (gone > 0.0 && grain(FRAGCOORD.xy) < gone) {
		discard;
	}
	// The land is dark and so are they: a little more of their own colour than
	// the light gives them, and the moon along their edges.
	vec3 paint = min(for_screen(COLOR.rgb) * tint.rgb * 1.30, vec3(1.0));
	ALBEDO = mix(paint, flash_colour.rgb, flash);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = ALBEDO * max(1.0 - COLOR.a, flash * 0.7) + rim.rgb * edge * edge * rim.a;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float moon = edge * edge * smoothstep(-0.3, 0.6, dot(NORMAL, up));
	EMISSION += paint * 0.20 + (paint + vec3(0.10, 0.12, 0.16)) * moon * 0.75;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// The same light as everything else stands in.
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += lit * lit * ATTENUATION * LIGHT_COLOR / PI * 1.15;
}
