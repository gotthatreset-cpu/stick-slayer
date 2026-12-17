shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Everything that stands still in a land: the ground, the path, what grows.
// Vertex colours (linear), flat faces, soft light like house.gdshader's.
//
// THE ROAD BENDS IN HERE. The models are of a straight road; each vertex is
// moved aside by as much as Road.bend() says, so that one mesh serves wherever
// it is laid. `waves` are Road.WAVES and `turns` how far round each already is
// at the place the world counts from.
//
// Colour alpha is how little it shines: 1 not at all, 0 fully.

uniform vec4 waves = vec4(1.5, 0.052, 0.6, 0.131);
uniform vec2 turns = vec2(0.0);
// How far the wind moves the top of it, for what grows.
uniform float sway = 0.0;
uniform float gust = 1.0;
// The kind of world this is: green things towards `leaf`, all of it towards `wash`.
uniform vec3 leaf = vec3(0.6, 0.2, 0.03);
uniform float leaf_share = 0.0;
uniform vec3 wash = vec3(0.5);
uniform float wash_share = 0.0;
uniform float shine = 1.0;

varying float height;

void vertex() {
	// The models bring no normals: fragment() works them out, a face at a time.
	// This one is only for keeping shadows off what casts them.
	NORMAL = vec3(0.0, 1.0, 0.0);
	float x = VERTEX.x;
	height = VERTEX.y;
	VERTEX.z += sin(x * waves.y + turns.x) * waves.x + sin(x * waves.w + turns.y) * waves.z;
	if (sway > 0.0) {
		float high = clamp(VERTEX.y, 0.0, 4.0);
		float slow = sin(TIME * 1.35 + x * 0.35 + VERTEX.z * 0.22);
		float quick = sin(TIME * 3.7 + x * 1.9 + VERTEX.z * 1.3);
		VERTEX.x += (slow * 0.11 + quick * 0.035 + 0.04 * gust) * sway * gust * high;
		VERTEX.z += quick * 0.04 * sway * gust * high;
	}
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (leaf_share > 0.0) {
		float green = clamp((paint.g - max(paint.r, paint.b)) / max(paint.g, 0.02) * 3.2, 0.0, 1.0);
		// The trees turn, and the grass only a little.
		float up = 0.35 + 0.65 * smoothstep(0.25, 1.4, height);
		paint = mix(paint, leaf * (0.35 + 1.9 * paint.g), green * leaf_share * up);
	}
	float bright = dot(paint, vec3(0.3, 0.6, 0.1));
	paint = mix(paint, wash * (0.25 + 1.6 * bright), wash_share);
	// The PC's renderer works in sRGB and the phone's in linear. It converts
	// uniforms by itself, but not what a mesh brings.
	if (OUTPUT_IS_SRGB) {
		paint = mix(1.055 * pow(max(paint, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, paint * 12.92,
			vec3(lessThan(paint, vec3(0.0031308))));
	}
	ALBEDO = paint;
	EMISSION = paint * (1.0 - COLOR.a) * 0.9 * shine;
	vec3 flat_face = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = dot(flat_face, VIEW) < 0.0 ? -flat_face : flat_face;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += lit * lit * ATTENUATION * LIGHT_COLOR / PI * 1.15;
}
