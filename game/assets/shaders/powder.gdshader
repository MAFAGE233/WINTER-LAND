shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tracks : filter_linear, repeat_disable;
uniform vec2 origin;
varying vec3 location;
void vertex(){
	location = VERTEX;
}
void fragment(){
	vec2 p = location.xz;
	vec2 uv = (p-origin)/32.;
	float mark = texture(tracks,uv).r;
	vec2 offsets = vec2(.00195,0.);
	vec2 edge = vec2(texture(tracks,uv+offsets).r,texture(tracks,uv+offsets.yx).r)-mark;
	float wind = .5+.5*sin(p.x*3.+sin(p.y*2.)*1.6+p.y*5.);
	float noise = fract(52.982*fract(dot(floor(p*110.),vec2(.06711,.005837))));
	float frost = smoothstep(.99,1.,noise)*(.5+.5*sin(dot(VIEW,vec3(31.,18.,52.))+noise*180.));
	float tint = smoothstep(.0,1.4,location.y);
	vec3 ice = mix(vec3(.48,.67,.97),vec3(.87,.94,1.),.25+tint*.68);
	ALBEDO = ice*(.967+wind*.032+noise*.04)*(1.-mark*.52);
	ROUGHNESS = .81;
	SPECULAR = .22;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(edge.x,.0,edge.y,0.)).xyz*.84);
	EMISSION = vec3(.56,.82,1.)*frost*.86*(1.-smoothstep(3.,11.,length(VERTEX)));
}
