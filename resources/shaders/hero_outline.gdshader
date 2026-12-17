shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// The dark line round him: him again, a little fatter, seen from the inside.
// TANGENT holds the way each corner goes (HeroBody._swell).

uniform vec4 line : source_color = vec4(0.13, 0.06, 0.25, 1.0);
uniform float wide = 0.016;

void vertex() {
	VERTEX += normalize(TANGENT) * wide;
}

void fragment() {
	ALBEDO = line.rgb;
}
