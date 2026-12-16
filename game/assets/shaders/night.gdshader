shader_type sky;
void sky() {
	vec3 d = EYEDIR;
	float h = max(0.,d.y);
	vec3 sky = mix(vec3(.48,.32,.56),vec3(.068,.135,.355),smoothstep(0.,.32,h));
	sky = mix(sky,vec3(.009,.025,.115),smoothstep(.2,.82,h));
	vec2 uv = d.xy / max(.1,abs(d.z));
	float x = uv.x + TIME*.013;
	float ribbon = .27 + .10*sin(x*4.) + .026*sin(x*10.);
	sky += vec3(.035,.41,.38) * exp(-abs(uv.y-ribbon)*12.) * (.68+.28*sin(100.*x+sin(x*15.)*4.)) * smoothstep(.1,.4,h);
	vec2 cells = uv*95.;
	float seed = fract(sin(dot(floor(cells),vec2(71.3,219.1)))*5392.);
	sky += smoothstep(.95,1.,seed)*(1.-smoothstep(.015,.14,length(fract(cells)-.5))) * smoothstep(.02,.3,h);
	float l = length(d-normalize(vec3(.54,.31,-1.)));
	sky += vec3(1.,.88,.62)*(.25*exp(-l*14.) + 1.-smoothstep(.044,.045,l));
	COLOR = sky;
}
