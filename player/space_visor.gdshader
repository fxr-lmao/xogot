shader_type spatial;
render_mode unshaded;
uniform vec3 led : source_color;
uniform float open = 1.0;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec2 p = local.xy + vec2(0.0, 0.028);
	float fresnel = pow(1.0-clamp(dot(NORMAL, VIEW),0.0,1.0), 1.8);
	float horizon = smoothstep(0.015, 0.17, p.y+0.23*p.x*p.x);
	vec3 color = mix(vec3(0.024,0.063,0.137), vec3(0.085,0.28,0.43), horizon);
	color += vec3(0.04,0.39,0.53)*fresnel;
	float glint = (p.x+0.57*p.y+0.128);
	float reflection = (1.0-smoothstep(0.022,0.026,abs(glint))) + 0.6*(1.0-smoothstep(0.006,0.009,abs(glint+0.054)));
	color += reflection*vec3(0.25,0.45,0.49)*smoothstep(0.024,0.1,p.y);
	if (!OUTPUT_IS_SRGB) color = pow(color,vec3(2.2));
	vec2 eye = vec2(abs(p.x)-0.108, p.y+0.005);
	float d = length(vec2(eye.x, max(abs(eye.y)-0.036*open,0.0)/max(open,0.26)));
	float width = clamp(fwidth(d),0.002,0.017);
	float shape = 1.0-smoothstep(0.021-width,0.021+width,d);
	color += led*0.28*exp(-d*38.0);
	ALBEDO = mix(color, mix(led,vec3(1.0),0.29), shape);
}
