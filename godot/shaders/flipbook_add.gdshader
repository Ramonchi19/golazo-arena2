shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_add;
uniform sampler2D map : source_color, filter_linear;
uniform float frame = 0.0;
uniform float cols = 4.0;
uniform float rows = 4.0;
uniform float opacity = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float additive = 1.0;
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
	vec4 c = texture(map, vec2((cx + UV.x) / cols, (cy + UV.y) / rows));
	ALBEDO = c.rgb * tint * c.a * opacity;
}
