// v380: agua clara de Leyendas: canal con corriente, destellos y espuma en las orillas; la misma sirve para las cascadas (COLOR.r = cae)
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 hondo : source_color = vec3(.03, .36, .46); uniform vec3 claro : source_color = vec3(.14, .66, .70); uniform vec3 espuma : source_color = vec3(.86, .97, .96);
// UV = (metros a lo ancho desde una orilla, metros a lo largo de la corriente); UV2.x = ancho
void fragment(){
	float cae = COLOR.r; float orilla = min(UV.x, UV2.x - UV.x); vec2 p = vec2(UV.x, UV.y);
	vec2 q = mix(vec2(p.x * .55, p.y * .22 - TIME * .16), vec2(p.x * 1.05, p.y * .13 - TIME * .95), cae);
	float a = texture(ruido, q * .32).r; float b = texture(ruido, q * .47 + vec2(.37, TIME * mix(.018, .30, cae))).r; float r = 1.0 - abs(a + b - 1.0) * 2.0;
	vec3 c = mix(hondo, claro, smoothstep(.30, .72, a * .6 + b * .4)); c = mix(c, espuma, smoothstep(.90, 1.0, r) * mix(.42, .55, cae) );
	float e = smoothstep(.34, .10, orilla + (a - .5) * .5); c = mix(c, espuma, e * mix(.55, .70, cae)); c = mix(c, espuma, cae * smoothstep(.40, .74, a) * .60); c = mix(c, espuma, COLOR.g * smoothstep(.25, .62, b + COLOR.g * .25));
	ALBEDO = c;
}
