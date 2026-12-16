shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float opacity;
void vertex(){
	vec4 seed = INSTANCE_CUSTOM;
	float phase = seed.x*63.;
	float t = TIME;
	vec3 centre = INV_VIEW_MATRIX[3].xyz;
	vec3 p = seed.xyz*vec3(30.,17.,30.);
	p.y -= t*(.65+seed.w*1.34);
	p.x += t*.55+sin(t*.72+phase)*.36+sin(t*.53+seed.z)*1.1;
	p.z += .51*cos(t*.85+phase)+.25*sin(t*1.7+seed.z*32.);
	vec3 span = vec3(30.,17.,30.);
	p = mod(p-centre+span*.5,span)-span*.5;
	float d = length(p);
	opacity = (.52+.44*seed.w)*smoothstep(.36,1.65,d)*(1.-smoothstep(8.,15.,d))*(1.-smoothstep(7.,8.5,abs(p.y)));
	vec3 v = mat3(VIEW_MATRIX)*p;
	float diameter = .016+.056*seed.w*seed.w;
	v.xy += vec2(VERTEX.x-.15*VERTEX.y,VERTEX.y*1.25)*diameter;
	POSITION = PROJECTION_MATRIX*vec4(v,1.);
}
void fragment(){
	float r = length(UV-.5);
	ALBEDO = vec3(.84,.94,1.15);
	ALPHA = opacity*(1.-smoothstep(.12,.5,r));
}
