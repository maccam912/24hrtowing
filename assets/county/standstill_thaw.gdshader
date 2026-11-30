shader_type spatial;
render_mode cull_disabled;

// The open asphalt is darker and smoother than the slush at the moving snow line.
uniform sampler2D asphalt : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D windpack : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 centers[5];
uniform vec3 bulbs[3];
uniform float exposure = 0.0;
uniform float shine = 0.0;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_point.xz;
	float crust = texture(windpack, p * 0.12).r;
	float grain = texture(asphalt, p * 0.21).r;
	float shore = -40.0;
	for (int i = 0; i < 5; i++) {
		float start = 7.0 + 10.0 * float(i);
		float arrival = start + (i == 0 ? 0.0 : 1.6);
		float growth = smoothstep(arrival, start + 9.0, exposure);
		if (growth > 0.0) {
			vec2 d = (p - centers[i]) * vec2(0.85, 1.06);
			float angle = atan(d.y, d.x + 0.0001) + float(i);
			float lobe = 1.0 + 0.17 * sin(3.0 * angle) + 0.09 * cos(5.0 * angle + 0.8);
			float radius = mix(5.7, 7.4, step(2.5, float(i))) * growth * lobe;
			shore = max(shore, radius - length(d));
		}
		// Where they cross the road, two smaller runnels connect the wider
		// pools. Stop each runnel under the path already flown.
		if (i > 0 && exposure > start) {
			vec2 path = centers[i] - centers[i-1];
			vec2 across = vec2(-path.y, path.x) / max(0.1, length(path));
			float reached = smoothstep(start, start + 2.4, exposure);
			float along = clamp(dot(p - centers[i-1], path) / max(0.01, dot(path, path)), 0.0, reached);
			vec2 stem = centers[i-1] + along * path;
			vec2 bend = across * sin(3.14159 * along) * (1.8 + 0.70 * sin(along * 7.0 + float(i)));
			shore = max(shore, 1.65 - length(p - stem - bend));
			shore = max(shore, 0.92 - length(p - stem + 0.72 * bend));
		}
	}
	float edge = shore - (crust - 0.48) * 2.7 - (grain - 0.42) * 0.92;
	if (edge < 0.0) { discard; }
	float soaked = smoothstep(0.04, 1.42, edge + (grain - 0.45) * 0.9);
	float aggregate = smoothstep(0.12, 0.72, grain);
	vec3 water = mix(vec3(0.108, 0.117, 0.118), vec3(0.30, 0.29, 0.275), aggregate);
	vec3 ice = mix(vec3(0.25, 0.31, 0.33), vec3(0.57, 0.65, 0.65), crust);
	ALBEDO = mix(ice, water, soaked);
	ROUGHNESS = mix(0.73, 0.22, soaked);
	SPECULAR = 0.7;
	// Reflected pinlights stretch into wavering glints in the meltwater.
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world_point);
	vec3 mirror_ray = normalize(vec3(-eye.x + (grain-0.4)*0.035, eye.y, -eye.z + (crust-0.45)*0.028));
	float reflection = 0.0;
	for (int i = 0; i < 3; i++) {
		vec3 ray = bulbs[i] - world_point;
		float match_angle = max(0.0, dot(normalize(ray), mirror_ray));
		reflection += pow(match_angle, 100.0) / (1.0 + length(ray) * 0.12);
	}
	float low_sky = 0.14 + 0.24 * pow(1.0 - max(0.0, eye.y), 3.0);
	EMISSION = (water * low_sky + vec3(0.53, 0.78, 0.69) * reflection * shine) * soaked;
}
