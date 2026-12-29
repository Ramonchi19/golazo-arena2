// v372: flama de las fogatas (halo = 0) y su resplandor (halo = 1); siempre mira a la cámara
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable; uniform float halo = 0.0; uniform float fuerza = 1.0; uniform float azul = 0.0; uniform vec3 tono = vec3(1.0, 0.46, 0.14);
varying flat float az;
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz; az = fract(o.x * 0.37 + o.z * 0.71); float sx = length(MODEL_MATRIX[0].xyz); float sy = length(MODEL_MATRIX[1].xyz);
	vec3 der = INV_VIEW_MATRIX[0].xyz; vec3 arr = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, halo > 0.5 ? 1.0 : 0.55));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(der * sx, 0.0), vec4(arr * sy, 0.0), vec4(cross(der, arr), 0.0), vec4(o, 1.0));
}
void fragment(){
	float t = TIME + az * 9.0;
	if (halo > 0.5) { float d = length(UV - 0.5) * 2.0; float k = clamp(1.0 - d, 0.0, 1.0); ALBEDO = tono * k * k * (0.30 + 0.05 * sin(t * 9.0) + 0.04 * sin(t * 15.0)) * fuerza; }
	else {
		float y = 1.0 - UV.y; float x = (UV.x - 0.5) * 2.0; float n = texture(ruido, vec2(x * 0.10 + az, y * 0.14 - t * 0.24)).r; float n2 = texture(ruido, vec2(x * 0.24 - az, y * 0.30 - t * 0.42)).g;
		x += (n - 0.5) * 1.1 * y; float w = 0.62 * pow(clamp(1.0 - y, 0.0, 1.0), 0.75) * smoothstep(-0.05, 0.16, y) + 0.02; float f = clamp((w - abs(x)) / 0.30, 0.0, 1.0) * smoothstep(1.0, 0.45, y + n2 * 0.45);
		ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.82, 0.36), smoothstep(0.2, 0.9, f) * (1.0 - y * 0.6)) * f * 1.35; ALBEDO = mix(ALBEDO, ALBEDO.bgr, azul);
	}
}
