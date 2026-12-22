shader_type canvas_item;
uniform sampler2D view:hint_screen_texture, filter_linear_mipmap;
void fragment(){
	vec3 background=textureLod(view,SCREEN_UV,2.8).rgb;
	float v=smoothstep(0.16,0.87,length(SCREEN_UV-vec2(0.5)));
	COLOR=vec4(mix(background,vec3(0.024,0.050,0.066),0.79+0.13*v),1.0);
}
