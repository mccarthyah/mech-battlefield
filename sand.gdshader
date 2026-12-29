shader_type spatial;
varying vec2 pos;
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
float hash(vec2 p){
	vec3 q = fract(p.xyx * .1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float n = noise2(pos*.29)*.55 + noise2(pos*1.6)*.25 + noise2(pos*14.)*.2;
	vec3 sand = mix(vec3(.41,.19,.13),vec3(.98,.71,.45),n);
	float road=abs(length(pos)-29.);
	if(road<3.5 || abs(pos.x)<3.5){
		sand*=.75;
		if((abs(road-3.)<.06 || abs(abs(pos.x)-3.)<.06) && mod(pos.y,3.)<2.) sand=vec3(.96,.75,.47);
	}
	ALBEDO=sand;
}
