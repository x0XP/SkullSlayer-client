shader_type spatial;
render_mode unshaded;
uniform vec4 spark_color : source_color = vec4(1.0, 0.9, 0.5, 1.0);
uniform float spark_clock = 0.0;
void vertex() {
	// Advertise GPU vertex motion to Godot's local-light shadow cache; the clock below preserves pauses/slow motion.
	VERTEX += vec3(TIME * 0.0);
	float age = spark_clock - INSTANCE_CUSTOM.w;
	float t = clamp(age / 0.22, 0.0, 1.0);
	float size = mix(1.0, 0.1, t);
	if (INSTANCE_CUSTOM.w < 0.0 || age >= 0.22 || COLOR.a == 0.0) { size = 0.0; }
	mat4 model = MODEL_MATRIX;
	model[3].xyz = mix(MODEL_MATRIX[3].xyz, INSTANCE_CUSTOM.xyz, t * (2.0 - t));
	model[0].xyz *= size;
	model[1].xyz *= size;
	model[2].xyz *= size;
	MODELVIEW_MATRIX = VIEW_MATRIX * model;
}
void fragment() { ALBEDO = spark_color.rgb; }
