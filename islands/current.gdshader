shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform bool through = false;
uniform vec3 tint : source_color;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	float a = atan(p.y, p.x + 0.0001);
	float band = 0.5 + 0.5 * sin(5.0 * a + 15.0 * r + TIME * 2.7);
	float foam = smoothstep(0.92, 1.0, band) * smoothstep(0.15, 0.93, r);
	float pulse = 0.12 * sin(20.0 * r + TIME * 2.3);
	float rim = smoothstep(0.78, 1.0, r);
	vec3 dark = vec3(0.17, 0.042, 0.31);
	vec3 sky = mix(dark, tint, 0.25 + 0.38*r + pulse + band*0.19 + foam*0.38);
	ALPHA = through ? 0.16 + rim*0.84 : 1.0;
	ALBEDO = mix(sky,vec3(1.0, 0.99, 0.81),0.9 * rim + 0.91 * pow(1.0 - r, 5.0) + foam * 0.22);
}
