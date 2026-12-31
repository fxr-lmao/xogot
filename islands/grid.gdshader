shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying float edge;
void vertex() {
	edge = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec2 p = abs(UV - vec2(0.5));
	float frame = smoothstep(0.454, 0.475, max(p.x,p.y));
	float corner = smoothstep(0.34,0.39,min(p.x,p.y));
	float plus = (1.0 - smoothstep(0.022,0.045,min(p.x,p.y))) * (1.0 - smoothstep(0.13,0.18,max(p.x,p.y)));
	ALBEDO = mix(vec3(0.76,1.0,0.83), vec3(0.08,1.0,0.78),edge);
	ALPHA = 0.035 + edge * 0.09 + frame*(0.27 + corner*0.47) + edge*plus*0.81;
}
