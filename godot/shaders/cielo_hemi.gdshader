shader_type sky;
// luz de ambiente igual a THREE.HemisphereLight (cielo arriba, suelo abajo)
uniform vec3 arriba : source_color = vec3(0.933, 0.957, 1.0);
uniform vec3 abajo : source_color = vec3(0.227, 0.188, 0.314);
void sky() { COLOR = mix(abajo, arriba, EYEDIR.y * 0.5 + 0.5); }
