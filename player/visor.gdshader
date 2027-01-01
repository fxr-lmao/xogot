shader_type spatial;
render_mode unshaded;
uniform vec3 led : source_color;
uniform float open = 1.0;
varying vec3 local;
void vertex() {
	local = VERTEX;
	// Blink both eyes together while keeping catchlights on the eyelids.
	VERTEX.y *= open;
}
void fragment() {
	vec2 eye = vec2(local.x-sign(local.x)*0.155,local.y);
	float spot = length((eye-vec2(-0.014,0.029))*vec2(1.0,open));
	float glint = 1.0-smoothstep(0.012,0.021,spot);
	glint += 1.0-smoothstep(0.005,0.01,length(eye-vec2(0.014,0.008)));
	vec3 ink = mix(vec3(0.066,0.084,0.147),vec3(0.21,0.13,0.17),smoothstep(0.0,0.062,-eye.y));
	if (!OUTPUT_IS_SRGB) ink = pow(ink,vec3(2.2));
	ALBEDO = mix(ink,vec3(1.0),glint*open)+led*(0.12*max(0.0,-eye.y*14.0));
}
