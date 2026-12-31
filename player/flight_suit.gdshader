shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 flight : source_color;
uniform vec3 stripe : source_color;
uniform vec3 scarf : source_color;
uniform vec3 shell : source_color;
uniform vec3 led : source_color;

void fragment() {
	float id = UV.x;
	vec3 ink = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		ink = pow(ink, vec3(2.2));
	}
	if (id > 0.5) ink = flight;
	if (id > 1.5) ink = stripe;
	if (id > 2.5) ink = scarf;
	if (id > 3.5) ink = shell;
	if (id > 4.5) ink = led;
	ALBEDO = ink;
	ROUGHNESS = (id > 3.5 || abs(id-2.0)<0.25) ? 0.41 : 0.72;
	SPECULAR = 0.32;
	float rim = pow(1.0 - max(0.0, dot(NORMAL,VIEW)), 3.0);
	EMISSION = 0.062*ink + rim*vec3(0.039,0.088,0.136);
	if(id > 4.5) EMISSION = 0.96*led;
}
