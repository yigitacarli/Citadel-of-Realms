shader_type canvas_item;

uniform vec4 realm_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float realm_blend : hint_range(0.0, 0.5) = 0.10;
uniform float saturation : hint_range(0.5, 1.3) = 1.05;
uniform float brightness : hint_range(0.8, 1.3) = 1.06;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb * brightness;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, saturation);
	col = mix(col, col * realm_tint.rgb, realm_blend);
	COLOR = vec4(col, tex.a) * COLOR;
}
