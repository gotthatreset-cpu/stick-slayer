shader_type canvas_item;
render_mode unshaded;
// A colour that comes in from the edges of the fight while something lasts, and
// once in a while over all of it. Gentle on purpose: see FightFx.flash().

uniform vec4 edge : source_color = vec4(1.0, 0.7, 0.2, 0.0);
uniform vec4 all : source_color = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	vec2 off = (UV - 0.5) * 2.0;
	float far = smoothstep(0.35, 1.45, length(off));
	float a = edge.a * (0.10 + 0.90 * far);
	vec3 colour = mix(edge.rgb, all.rgb, all.a / max(a + all.a, 0.001));
	COLOR = vec4(colour, 1.0 - (1.0 - a) * (1.0 - all.a));
}
