// v380: chorros de fuente: gotas que suben y caen, todo en la tarjeta. INSTANCE_CUSTOM = (rumbo, abre, momento, alto). sube crece cuando hay gol
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
uniform float sube = 1.0; uniform vec4 col : source_color = vec4(.88, .98, 1.0, 1.0); varying float vis;
void vertex(){
	vec4 k = INSTANCE_CUSTOM; float H = k.w * sube * (.86 + .14 * sin(TIME * 1.7 + MODEL_MATRIX[3].x)); float v = sqrt(2.0 * 9.0 * H); float dur = 2.0 * v / 9.0; float t = fract(TIME / (2.0 * sqrt(18.0 * k.w) / 9.0) + k.z) * dur * 1.12;   // el ritmo no depende de sube, así las gotas no brincan
	vec3 o = MODEL_MATRIX[3].xyz + vec3(cos(k.x) * k.y * t, v * t - 4.5 * t * t, sin(k.x) * k.y * t); vis = smoothstep(0.0, .10, t) * smoothstep(dur * 1.12, dur * .92, t);
	vec2 d = normalize((VIEW_MATRIX * vec4(cos(k.x) * k.y, v - 9.0 * t, sin(k.x) * k.y, 0.0)).xy + vec2(.0001)); float e = length(MODEL_MATRIX[0].xyz); vec2 w = vec2(VERTEX.x * e, VERTEX.y * e * 2.2);
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz + vec3(w.x * d.y + w.y * d.x, w.y * d.y - w.x * d.x, 0.0); POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment(){ float d = length(UV - .5) * 2.0; ALBEDO = col.rgb; ALPHA = smoothstep(1.0, .45, d) * vis * .85; }
