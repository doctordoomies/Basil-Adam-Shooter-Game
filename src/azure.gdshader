shader_type sky;

float hash(vec2 x) {
	vec3 p = fract(x.xyx * vec3(0.1031,0.1030,0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x+p.y)*p.z);
}
float value_noise(vec2 x) {
	vec2 i=floor(x),u=fract(x);
	u=u*u*(3.0-2.0*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),
	           mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	float t=clamp(d.y,0.0,1.0);
	// Warm cream horizon under a dusty steel-blue upper sky.
	vec3 horizon = vec3(0.80,0.77,0.68);
	vec3 blue = mix(horizon,vec3(0.23,0.41,0.59),smoothstep(0.0,0.78,pow(t,0.59)));
	if (t>0.02) {
		vec2 p=d.xz/(t+0.02)*0.95;
		float n = 0.53*value_noise(p) + 0.26*value_noise(p*2.43+21.0)
		        + 0.13*value_noise(p*6.2) + 0.08*value_noise(p*14.7);
		float cloud = smoothstep(0.50,0.72,n)*smoothstep(0.02,0.22,t);
		vec3 body = mix(vec3(0.58,0.61,0.65),vec3(0.86,0.84,0.78),smoothstep(0.49,0.66,n));
		blue = mix(blue, body, cloud*0.9);
	}
	// Low afternoon sun with a warm dust glow.
	float sun = max(dot(d,normalize(vec3(0.50,0.44,-0.45))),0.0);
	vec3 warm = vec3(1.0,0.82,0.58);
	blue = mix(blue, warm, 0.22*pow(sun,6.0)*(1.0-t));
	COLOR = blue + warm*(0.18*pow(sun,14.0)+0.40*pow(sun,85.0)+1.9*pow(sun,1200.0));
}
