// Nuvens sobre o mapa do menu: cobrem o que ainda não foi visitado.
// mask: uma imagem pequena (6x8 telas, ampliada e suavizada), branca nas telas
// visitadas. As nuvens usam ruído que desliza devagar.
shader_type canvas_item;

uniform sampler2D mask : filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D noise2 : repeat_enable, filter_linear;
uniform float speed = 0.012;

void fragment() {
	float seen = texture(mask, UV).r;
	vec2 uv = UV * vec2(1.5, 2.0);
	float n = texture(noise, uv + vec2(TIME * speed, TIME * speed * 0.4)).r;
	float n2 = texture(noise2, uv * 2.3 - vec2(TIME * speed * 0.7, 0.0)).r;
	float cloud = clamp(n * 0.65 + n2 * 0.45, 0.0, 1.0);
	// borda irregular: o ruído empurra o limite entre visitado e coberto
	float cover = smoothstep(0.35, 0.65, (1.0 - seen) + (cloud - 0.5) * 0.55);
	vec3 shade = mix(vec3(0.70, 0.76, 0.86), vec3(0.98, 0.99, 1.0), smoothstep(0.3, 0.85, cloud));
	COLOR = vec4(shade, cover);
}
