shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled;
// What is behind everything: a quad that fills the window, whatever the camera
// does. Colours from the top down, and what there is in the sky of each land.

uniform vec3 top : source_color = vec3(0.3, 0.6, 0.9);
uniform vec3 low : source_color = vec3(0.75, 0.9, 1.0);
uniform float stars = 0.0;
uniform float aurora = 0.0;
// Lightning, far off: 0 to 1.
uniform float flash = 0.0;
// How far he has come, in windows, so that the stars go by slowly.
uniform vec2 drift = vec2(0.0);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, CLIP_SPACE_FAR, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = SCREEN_UV;
	float down = at.y;
	vec3 sky = mix(top, low, smoothstep(0.0, 0.85, down + (at.x - 0.5) * 0.16));
	if (aurora > 0.0) {
		float wave = sin(at.x * 5.0 + TIME * 0.16) * 0.05 + sin(at.x * 11.0 - TIME * 0.11) * 0.02;
		float band = smoothstep(0.02, 0.10, down - wave) * (1.0 - smoothstep(0.10, 0.42, down - wave));
		sky += vec3(0.10, 0.75, 0.50) * band * aurora * (0.35 + 0.25 * sin(at.x * 40.0 + TIME * 0.5));
	}
	if (stars > 0.0) {
		vec2 cells = (at * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) + drift) * 26.0;
		vec2 cell = floor(cells);
		float pick = hash(cell);
		vec2 off = fract(cells) - vec2(0.2 + 0.6 * hash(cell + 3.0), 0.2 + 0.6 * hash(cell + 7.0));
		float size = mix(0.025, 0.10, pow(pick, 6.0));
		float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + 2.0 * pick) + pick * 40.0);
		sky += vec3(0.85, 0.9, 1.0) * stars * twinkle * step(0.45, pick) * smoothstep(size, size * 0.3, length(off));
	}
	ALBEDO = sky + vec3(0.65, 0.75, 1.0) * flash * (1.0 - 0.6 * down);
}
