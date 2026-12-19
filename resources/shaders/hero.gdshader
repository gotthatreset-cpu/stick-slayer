shader_type spatial;
render_mode cull_disabled;
// Him and what he wears. As house.gdshader (the same two-tone light), and:
//   COLOR.a   1 is paint, less gives off that much light of its own
//   UV.x      1 is cloth of his own, dyed in the colour of his outfit (`skin`)
//   UV.y      1 heats up with Heavy Hands
// See hero_body.gd, which makes the mesh.

uniform vec4 skin : source_color = vec4(0.66, 0.46, 1.0, 1.0);
uniform vec4 halo : source_color = vec4(0.0);
uniform float heat = 0.0;

void fragment() {
	// The sun and the sky add up to more than one: left alone, every light colour
	// on him would come out white.
	vec3 own = COLOR.rgb;
	// As in house.gdshader: the PC's renderer works in sRGB and the phone's in
	// linear, and neither converts what a mesh brings.
	if (OUTPUT_IS_SRGB) {
		own = mix(1.055 * pow(own, vec3(1.0 / 2.4)) - 0.055, own * 12.92,
			vec3(lessThan(own, vec3(0.0031308))));
	}
	vec3 paint = own * mix(vec3(0.74), skin.rgb * 0.84, UV.x);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 hot = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), 0.5 + 0.5 * sin(TIME * 14.0));
	float warm = heat * UV.y;
	ALBEDO = mix(paint, hot, warm * 0.75);
	// Light from the sky along the top of him, so that he never sinks into the grass.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float rim = edge * edge * smoothstep(-0.2, 0.7, dot(NORMAL, up));
	EMISSION = paint * (1.0 - COLOR.a) * 0.9 + (paint + vec3(0.14, 0.13, 0.16)) * rim * 0.95 + hot * warm * 0.55;
	// The road leads away from us and mostly shows his shaded side: lift it.
	EMISSION += paint * 0.42;
	EMISSION += halo.rgb * halo.a * (0.18 + 0.9 * edge * edge);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += lit * lit * ATTENUATION * LIGHT_COLOR / PI * 1.15;
}
