shader_type canvas_item;
// Астральный фон: градиент, туманности, три слоя параллакс-звёзд и виньетка.

uniform vec2 cam_offset = vec2(0.0);
uniform float boss_heat : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm3(vec2 p) {
	float v = 0.0;
	v += 0.55 * vnoise(p);
	v += 0.28 * vnoise(p * 2.03 + vec2(11.3, 7.1));
	v += 0.14 * vnoise(p * 4.01 + vec2(3.7, 19.2));
	return v;
}

vec3 star_layer(vec2 uv, float scale, float parallax, float density, float size, float speed) {
	vec2 p = uv * scale + cam_offset * parallax * 0.0025;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	float rnd = hash21(id + 7.31);
	if (rnd < density) {
		return vec3(0.0);
	}
	vec2 pos = (vec2(hash21(id + 1.7), hash21(id + 5.9)) - 0.5) * 0.72;
	float d = length(f - pos);
	float tw = 0.62 + 0.38 * sin(TIME * (0.7 + rnd * 2.2) * speed + rnd * 41.0);
	float core = smoothstep(size, 0.0, d);
	float halo = smoothstep(size * 3.2, 0.0, d) * 0.22;
	vec3 tint = mix(vec3(0.55, 0.9, 1.0), vec3(0.82, 0.62, 1.0), hash21(id + 3.3));
	if (hash21(id + 9.1) > 0.86) {
		tint = vec3(1.0, 0.82, 0.5);
	}
	return tint * (core + halo) * tw;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv * vec2(9.0, 16.0);
	vec2 drift = cam_offset * 0.0011;
	float t = TIME;

	// Базовый глубокий градиент #0a0616 -> #150c2e.
	vec3 top = vec3(0.039, 0.024, 0.086);
	vec3 bottom = vec3(0.082, 0.047, 0.180);
	vec3 col = mix(top, bottom, smoothstep(0.0, 1.0, uv.y));
	col += vec3(0.05, 0.02, 0.11) * (1.0 - distance(uv, vec2(0.5, 0.38)));

	// Туманности с доменом искажения.
	vec2 np = p * 0.30 + drift + vec2(t * 0.006, t * 0.003);
	float warp = fbm3(np * 0.75 + vec2(3.1, 1.7));
	float n1 = fbm3(np + vec2(warp * 1.1, -warp * 0.7));
	float n2 = fbm3(np * 1.35 + vec2(warp * 0.6, 5.0) - vec2(t * 0.01, 0.0));
	float c1 = smoothstep(0.43, 0.82, n1);
	float c2 = smoothstep(0.48, 0.86, n2);
	vec3 purple = vec3(0.52, 0.28, 0.95);
	vec3 cyan = vec3(0.20, 0.78, 1.0);
	vec3 mag = vec3(1.0, 0.25, 0.72);
	col += purple * c1 * 0.36;
	col += cyan * c2 * c2 * 0.20;
	col += mag * smoothstep(0.55, 0.9, warp * n1 * 1.7) * 0.20;

	// Тёплое возмущение во время босса.
	float pulse = 0.72 + 0.28 * sin(t * 2.6);
	col += vec3(0.40, 0.04, 0.24) * boss_heat * (0.35 + 0.45 * c1) * pulse;
	col = mix(col, col * vec3(1.15, 0.85, 1.05), boss_heat * 0.35);

	// Звёзды: дальний, средний и ближний слои.
	vec2 suv = uv;
	col += star_layer(suv, 34.0, 0.35, 0.53, 0.055, 0.8);
	col += star_layer(suv + vec2(0.37, 0.19), 18.0, 0.9, 0.74, 0.042, 1.2);
	col += star_layer(suv + vec2(0.11, 0.63), 8.5, 2.0, 0.86, 0.034, 1.7);
	// Крупные редкие звёзды с крестом.
	vec2 cp = uv * vec2(9.0, 16.0) * 2.2 + cam_offset * 0.004;
	vec2 cid = floor(cp);
	vec2 cf = fract(cp) - 0.5;
	if (hash21(cid + 4.4) > 0.88) {
		vec2 cpos = (vec2(hash21(cid + 8.2), hash21(cid + 2.6)) - 0.5) * 0.6;
		vec2 dv = cf - cpos;
		float tw = 0.55 + 0.45 * sin(t * 1.8 + hash21(cid) * 30.0);
		float core = smoothstep(0.075, 0.0, length(dv));
		float cross = smoothstep(0.016, 0.0, abs(dv.x)) * smoothstep(0.24, 0.0, abs(dv.y))
			+ smoothstep(0.016, 0.0, abs(dv.y)) * smoothstep(0.24, 0.0, abs(dv.x));
		col += mix(vec3(0.62, 0.95, 1.0), vec3(1.0, 0.75, 1.0), hash21(cid + 1.1)) * (core + cross * 0.6) * tw;
	}

	// Виньетка.
	float vig = smoothstep(0.86, 0.28, distance(uv * vec2(1.0, 1.0), vec2(0.5, 0.5)));
	col *= mix(0.55, 1.0, vig);
	col += vec3(1.0, 0.9, 1.0) * flash * 0.20;
	COLOR = vec4(col, 1.0);
}
