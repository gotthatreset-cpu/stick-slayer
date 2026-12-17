shader_type canvas_item;
render_mode unshaded;
// Everything that falls, drifts or blows through the air, whichever zone it is.
//
// One fixed mesh of little squares, worked out here and not in GDScript: where a
// drop is follows from its number, the clock and the camera, so six hundred of
// them cost one draw call and nothing at all on the CPU.
//
// VERTEX is not a position. It is two random numbers, the same for a square's
// four corners; COLOR is four more (depth, phase, spare, order) and UV is which
// corner it is.

uniform vec2 view = vec2(500.0, 900.0);
uniform vec2 camera = vec2(0.0);
// How far the nearest have been carried since the beginning.
uniform vec2 blown = vec2(0.0);
// Which way they point, for the long ones.
uniform vec2 heading = vec2(0.0, 1.0);
uniform float clock = 0.0;
// Share of the mesh in use, and how far it has faded in.
uniform float share = 1.0;
uniform float strength = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
// Width of the farthest and the nearest, in pixels, and length over width.
uniform vec2 size = vec2(4.0, 12.0);
uniform float stretch = 1.0;
uniform float sway = 0.0;
uniform float spin = 0.0;
uniform float twinkle = 0.0;
// 0 flake, 1 streak, 2 glitter, 3 petal, 4 mote
uniform int shape = 0;

const float MARGIN = 60.0;

varying vec4 lit;
varying vec2 corner;

void vertex() {
	vec2 seed = VERTEX;
	vec4 more = COLOR;
	corner = UV * 2.0 - 1.0;

	// Three depths, not a smear of them: far, middling and close. The close ones
	// are few, and they are what makes it feel like standing in it.
	float near = more.r < 0.46 ? 0.36 : (more.r < 0.82 ? 0.62 : 1.0);
	float fine = fract(more.r * 37.0);
	near *= 0.92 + 0.16 * fine;

	vec2 room = view + vec2(MARGIN * 2.0);
	vec2 at = seed * room + (blown - camera) * near;
	float phase = more.g * 6.2831853;
	at += vec2(sin(clock * (0.55 + more.b) + phase),
		0.4 * sin(clock * (0.9 + more.r) + phase * 2.0)) * sway * near;
	at = mod(at, room) - vec2(MARGIN);

	float wide = mix(size.x, size.y, near * near);
	vec2 along = heading;
	if (spin > 0.0) {
		float a = phase + clock * spin * (more.b - 0.5) * 2.0;
		along = vec2(sin(a), cos(a));
	}
	vec2 across = vec2(-along.y, along.x);
	vec2 off = across * corner.x * wide * 0.5 + along * corner.y * wide * stretch * 0.5;
	// A petal turns edge-on as it tumbles.
	if (shape == 3) {
		off *= vec2(1.0, 0.35 + 0.65 * abs(sin(clock * 1.7 * (0.5 + more.b) + phase)));
	}

	float alpha = tint.a * strength * mix(0.50, 1.0, near);
	float flash = 1.0;
	if (twinkle > 0.0) {
		float t = sin(clock * (1.3 + 2.4 * more.b) + phase * 3.0) * 0.5 + 0.5;
		flash = mix(1.0, t * t * t * 1.9 + 0.10, twinkle);
		off *= mix(1.0, 0.55 + 0.75 * t, twinkle);
	}
	lit = vec4(tint.rgb, min(alpha * flash, 1.0));
	// The last few come and go at the edge of the share instead of popping.
	lit.a *= clamp((share - more.a) * 40.0, 0.0, 1.0);
	VERTEX = lit.a > 0.002 ? at + off : vec2(-9999.0);
}

void fragment() {
	float a = 1.0;
	vec3 colour = lit.rgb;
	vec2 p = abs(corner);
	if (shape == 0) {
		// Six-sided and cut flat, like everything else on this mountain.
		float hex = max(p.y * 0.866 + p.x * 0.5, p.x);
		a = 1.0 - smoothstep(0.66, 0.98, hex);
		colour *= corner.x + corner.y > 0.35 ? 0.93 : 1.0;
	} else if (shape == 1) {
		float t = corner.y * 0.5 + 0.5;
		a = t * t * (1.0 - smoothstep(0.35, 1.0, p.x)) * (1.0 - smoothstep(0.94, 1.0, t));
	} else if (shape == 2) {
		float arms = 1.0 - smoothstep(0.0, 0.16, p.x * p.y * 3.2 + length(corner) * 0.15);
		a = max(arms * 0.9, 1.0 - smoothstep(0.12, 0.34, p.x + p.y));
		a *= 1.0 - smoothstep(0.55, 1.0, length(corner));
	} else if (shape == 3) {
		a = 1.0 - smoothstep(0.82, 1.0, p.x / max(0.75 * (1.0 - corner.y * corner.y), 0.001));
		colour *= corner.x > 0.0 ? 0.86 : 1.0;
	} else {
		float d = length(corner);
		a = (1.0 - smoothstep(0.0, 1.0, d));
		a = a * a * 0.7 + (1.0 - smoothstep(0.16, 0.34, d)) * 0.6;
	}
	COLOR = vec4(colour, lit.a * a);
}
