shader_type spatial;
render_mode blend_mix, unshaded;

uniform sampler2D albedo_texture : source_color;

void vertex() {
	mat4 mv = MODELVIEW_MATRIX;
	mv[0][0] = 1.0;
	mv[0][1] = 0.0;
	mv[0][2] = 0.0;
	mv[1][0] = 0.0;
	mv[1][1] = 1.0;
	mv[1][2] = 0.0;
	mv[2][0] = 0.0;
	mv[2][1] = 0.0;
	mv[2][2] = 1.0;
	MODELVIEW_MATRIX = mv;
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	ALBEDO = tex.rgb * COLOR.rgb;
	ALPHA = tex.a * COLOR.a;
}
