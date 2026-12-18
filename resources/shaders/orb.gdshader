shader_type canvas_item;
// A glass ball with something in it, which slops about when some is taken.
// scripts/ui/hud/hud_orb.gd moves it; drawn on a square.

uniform vec4 light : source_color = vec4(1.0, 0.75, 0.25, 1.0);
uniform vec4 deep : source_color = vec4(0.75, 0.30, 0.05, 1.0);
uniform float level = 0.5;   // how full, 0 to 1
uniform float trail = 0.5;   // how full a moment ago
uniform float tilt = 0.0;    // how far the surface leans
uniform float wave = 0.02;   // how rough it is
uniform float flash = 0.0;   // red, when there is not enough
uniform float clock = 0.0;
uniform float asked = 0.0;   // the part somebody is thinking of spending
uniform float lit = 0.0;     // and how brightly it shows just now

float surface(float at, float x) {
	return 1.0 - 2.0 * at + tilt * x
		+ wave * (sin(x * 5.0 + clock * 5.0) + 0.6 * sin(x * 9.0 - clock * 7.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float soft = fwidth(r) * 1.2;
	float inside = 1.0 - smoothstep(1.0 - soft, 1.0, r);
	float body = sqrt(max(1.0 - r * r, 0.0));
	float px = fwidth(p.y);

	vec3 c = mix(vec3(0.10, 0.06, 0.21), vec3(0.20, 0.14, 0.36), body * 0.7 - p.y * 0.2);
	float top = surface(clamp(level, 0.0, 1.0), p.x);
	float was = surface(clamp(trail, 0.0, 1.0), p.x);
	// What was just spent, pale and going.
	c = mix(c, vec3(1.0, 0.95, 0.85), 0.75 * smoothstep(was - px, was + px, p.y));
	// The far side of the surface shows over the near one.
	float far = top - 0.13 * body * step(0.005, level);
	c = mix(c, mix(light.rgb, vec3(1.0), 0.45), smoothstep(far - px, far + px, p.y));
	// The thing itself, in three flat shades, like everything else here.
	float down = clamp((p.y - top) * 0.75 + 0.35 * (1.0 - body), 0.0, 1.0);
	vec3 fluid = mix(light.rgb, deep.rgb, (floor(down * 4.0) + smoothstep(0.35, 0.65, fract(down * 4.0))) / 4.0);
	c = mix(c, fluid, smoothstep(top - px, top + px, p.y));
	// A few bubbles on their way up.
	for (int k = 0; k < 4; k++) {
		float f = float(k);
		float t = fract(clock * (0.16 + 0.05 * f) + f * 0.37);
		vec2 at = vec2(sin(f * 2.4 + clock * 0.9) * 0.10 + (f - 1.5) * 0.30, 0.85 - 1.7 * t);
		float d = length(p - at) - (0.035 + 0.012 * f);
		c = mix(c, light.rgb * 1.15 + 0.12, 0.65 * step(top + 0.05, at.y) * (1.0 - smoothstep(0.0, px * 1.5, d)));
	}
	if (asked > 0.0) {
		// From the surface down to where it would be afterwards; red up to what
		// it would take if there is not so much.
		float enough = step(asked, level + 0.0005);
		float rest = surface(clamp(mix(asked, level - asked, enough), 0.0, 1.0), p.x);
		float band = smoothstep(rest + px, rest - px, p.y);
		band *= mix(1.0, smoothstep(top - px, top + px, p.y), enough);
		band = mix(1.0 - smoothstep(rest + px, rest - px, p.y), band, enough);
		c = mix(c, mix(vec3(1.0, 0.16, 0.12), vec3(1.0, 0.97, 0.9), enough), band * (0.25 + 0.5 * lit));
		c = mix(c, vec3(1.0), (1.0 - smoothstep(px, px * 3.0, abs(p.y - rest))) * 0.9);
	}
	c = mix(c, vec3(1.0, 0.18, 0.14), flash * 0.6);
	// The glass: dark at the edge, with a window in it.
	c *= 1.0 - 0.55 * smoothstep(0.72, 1.0, r);
	vec2 g = p - vec2(-0.36, -0.44);
	g = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * g;
	float shine = 1.0 - smoothstep(0.85, 1.0, length(g / vec2(0.34, 0.17)));
	c = mix(c, vec3(1.0), shine * 0.60);
	float lower = smoothstep(0.80, 0.86, r) * (1.0 - smoothstep(0.90, 0.95, r)) * smoothstep(0.45, 0.8, dot(normalize(p + 0.0001), vec2(0.6, 0.8)));
	c = mix(c, light.rgb + 0.25, lower * 0.45);
	COLOR = vec4(c, inside);
}
