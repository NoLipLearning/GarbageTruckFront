shader_type spatial;
// One material for everything: draws little cubes on any flat surface. Colour comes from the mesh and the copy's tint.
uniform float cell = 0.25;
uniform bool in_world = false;    // pattern sticks to the map (true) or to the model (false)
uniform vec4 base = vec4(1.0);
uniform bool windows = false;
varying vec3 at;
varying vec3 side;

void vertex() {
	at = in_world ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz : VERTEX;
	side = in_world ? normalize(MODEL_NORMAL_MATRIX * NORMAL) : NORMAL;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.17, 0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float seam(vec2 p, vec2 size, float wide) {
	vec2 near = min(fract(p / size), 1.0 - fract(p / size)) * size;
	vec2 soft = fwidth(p) * 0.7 + 0.0005;
	vec2 line = 1.0 - smoothstep(vec2(wide), vec2(wide) + soft, near);
	return max(line.x, line.y) * clamp(1.0 - max(soft.x, soft.y) / (size.y * 0.35), 0.0, 1.0);
}

void fragment() {
	vec3 color = COLOR.rgb * base.rgb;
	if (!OUTPUT_IS_SRGB) {
		color = pow(color, vec3(2.2));
	}
	vec3 n = abs(side);
	bool flat_top = n.y > 0.7;
	vec2 plane = flat_top ? at.xz : (n.x > n.z ? at.zy : at.xy);
	if (windows && !flat_top) {
		vec2 w = fract(plane / vec2(5.0, 6.0));
		float pane = step(0.2, w.x) * step(w.x, 0.8) * step(0.25, w.y) * step(w.y, 0.8);
		color = mix(color, color * vec3(0.38, 0.5, 0.66), pane);
	}
	vec3 id = floor((at - side * cell * 0.5) / cell + 0.001);
	float far = clamp(1.0 - max(fwidth(plane).x, fwidth(plane).y) / cell, 0.0, 1.0);
	color *= mix(1.0, 0.80 + 0.36 * hash(id), far);
	color *= 1.0 - 0.28 * seam(plane, vec2(cell), cell * 0.03);
	ALBEDO = color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.45;
}
