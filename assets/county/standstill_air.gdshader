shader_type spatial;
render_mode blend_add, unshaded, cull_back, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(.71, 1., .86, 1.);
uniform float density = 0.1;

void fragment() {
	// A little suspended snow catches the searching light between the lens and the metal.
	float distance_fade = 1.0 - smoothstep(0.10, 1.0, UV.y);
	float depth = 0.18 + 0.82 * pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = tint.rgb;
	ALPHA = density * depth * distance_fade;
}
