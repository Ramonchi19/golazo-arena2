// luz redonda que se suma (destello en el aire o luz sobre el pasto)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(1.0, 0.7, 0.3);
uniform float k = 1.0;
uniform float dureza = 2.0;
uniform float parado = 1.0;     // 1 mira a la cámara, 0 acostado
uniform float adelanto = 4.0;
void vertex() {
	if (parado > 0.5) { vec3 v = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0); v *= 1.0 - adelanto / length(v); POSITION = PROJECTION_MATRIX * vec4(v, 1.0); }
}
void fragment() { float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0); ALBEDO = col * pow(r, dureza) * k; }
