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
	vec3 horizon = vec3(0.91,0.92,0.85);
	vec3 blue = mix(horizon,vec3(0.15,0.56,0.88),smoothstep(0.0,0.72,pow(t,0.61)));
	if (t>0.02) {
		vec2 p=d.xz/(t+0.02)*0.95;
		float n = 0.53*value_noise(p) + 0.26*value_noise(p*2.43+21.0)
		        + 0.13*value_noise(p*6.2) + 0.08*value_noise(p*14.7);
		float cloud = smoothstep(0.50,0.71,n)*smoothstep(0.02,0.21,t);
		blue = mix(blue, mix(vec3(0.77,0.82,0.86),vec3(1.0,0.99,0.94),smoothstep(0.49,0.65,n)),cloud);
	}
	float sun = max(dot(d,normalize(vec3(0.44,0.65,-0.62))),0.0);
	COLOR = blue + vec3(1.0,0.89,0.64)*(0.20*pow(sun,14.0)+0.43*pow(sun,85.0)+2.0*pow(sun,1200.0));
}
