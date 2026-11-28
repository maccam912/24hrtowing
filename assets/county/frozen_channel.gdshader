shader_type spatial;
render_mode cull_disabled;

uniform sampler2D windpack : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap;
uniform vec4 snow_tint : source_color;
uniform vec4 clear_ice : source_color = vec4(.34,.415,.46,1.);
uniform vec4 cloudy_ice : source_color = vec4(.48,.55,.585,1.);
varying vec2 county_at;

void vertex() {
	county_at = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 p = county_at;
	vec3 snow = snow_tint.rgb * texture(windpack,p*vec2(.18,.16)).rgb;
	// RGB stores cloudy inclusions, wind-packed powder and trapped air/fractures.
	float drift = texture(frost,p*vec2(.026,.036)).g;
	vec2 sheet_at = p*.072 + vec2(drift*.011,-drift*.015);
	vec3 detail = texture(frost,sheet_at).rgb;
	vec3 ice = mix(clear_ice.rgb,cloudy_ice.rgb,smoothstep(.12,.89,detail.r));
	ice = mix(ice,cloudy_ice.rgb*1.32,detail.b*.84);
	// UV.x is positive below the bank, negative up the slope. The highest
	// powder tongues reach out over the channel and leave bare windows of ice.
	float margin = smoothstep(-.27,2.60,UV.x + (drift-.5)*3.5);
	float powder = smoothstep(.42,.70,drift + (detail.r-.5)*.30);
	float exposed = margin*(.85-powder*.80);
	ALBEDO = mix(snow,ice,exposed);
	ROUGHNESS = mix(.92,.35+detail.r*.13,exposed);
	SPECULAR = mix(.5,.64,exposed);
}
