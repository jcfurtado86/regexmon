// Vidro fosco: a tela do jogo atrás, desfocada (mipmaps da cópia da tela) e escurecida.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur = 3.0;
uniform vec4 tint : source_color = vec4(0.06, 0.08, 0.12, 0.55);

void fragment() {
	vec3 c = vec3(0.0);
	vec2 px = SCREEN_PIXEL_SIZE * 6.0;
	// média de alguns pontos em volta, sobre o nível de mipmap desfocado
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			c += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px, blur).rgb;
		}
	}
	c /= 9.0;
	COLOR = vec4(mix(c, tint.rgb, tint.a), 1.0);
}
