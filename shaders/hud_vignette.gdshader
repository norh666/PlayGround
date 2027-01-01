shader_type canvas_item;
// Красная виньетка при получении урона и пульсация при низком HP.

uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform float low_hp : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 1.3);
	float edge = smoothstep(0.34, 0.72, length(d));
	float pulse = 0.62 + 0.38 * sin(TIME * 6.5);
	float a = edge * (hurt * 0.62 + low_hp * 0.26 * pulse);
	// Тонкая тёмная рамка для глубины.
	a = max(a, smoothstep(0.62, 0.86, length(d)) * 0.18);
	COLOR = vec4(1.0, 0.10, 0.26, clamp(a, 0.0, 0.88));
}
