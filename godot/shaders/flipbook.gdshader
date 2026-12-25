// Hoja de sprites animada (fb() de la web): cuadro actual de una cuadrícula cols x rows, mirando a la cámara o acostado en el piso.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix;
uniform sampler2D map : source_color, filter_linear;
uniform float frame = 0.0;
uniform float cols = 4.0;
uniform float rows = 4.0;
uniform float opacity = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float additive = 0.0;
uniform float billboard = 1.0;
void vertex() {
	if (billboard > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	}
}
void fragment() {
	float f = floor(frame);
	float cx = mod(f, cols); float cy = floor(f / cols);
	vec2 uv = vec2((cx + UV.x) / cols, (cy + UV.y) / rows);
	vec4 c = texture(map, uv);
	if (additive > 0.5) { ALBEDO = c.rgb * tint * c.a * opacity; ALPHA = 1.0; }
	else { ALBEDO = c.rgb * tint; ALPHA = c.a * opacity; }
}
