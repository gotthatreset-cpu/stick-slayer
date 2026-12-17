shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Light and paint in one draw call. A colour whose alpha is 2 or more is added
// to what is behind it, as light is; anything less is laid over it. FxBatch
// writes the 2.

varying vec4 ink;

void vertex() {
	ink = COLOR;
}

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	float lit = step(1.5, ink.a);
	float seen = picture.a * (ink.a - 2.0 * lit);
	COLOR = vec4(picture.rgb * ink.rgb * seen, seen * (1.0 - lit));
}
