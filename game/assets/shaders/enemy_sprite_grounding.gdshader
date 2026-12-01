shader_type canvas_item;

uniform vec4 realm_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float realm_blend : hint_range(0.0, 0.5) = 0.18;
uniform float saturation : hint_range(0.5, 1.2) = 0.88;
uniform float highlight_compress : hint_range(0.0, 0.4) = 0.15;
uniform vec4 outline_color : source_color = vec4(0.07, 0.05, 0.05, 0.72);
uniform float outline_px : hint_range(0.0, 2.5) = 1.1;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float alpha = tex.a;
	bool draw_outline = false;

	if (alpha < 0.15 && outline_px > 0.01) {
		vec2 step_uv = TEXTURE_PIXEL_SIZE * outline_px;
		float neighbor_a = max(
			max(texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).a, texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, step_uv.y)).a, texture(TEXTURE, UV - vec2(0.0, step_uv.y)).a)
		);
		draw_outline = neighbor_a > 0.35;
	}

	if (draw_outline) {
		COLOR = vec4(outline_color.rgb * COLOR.rgb, outline_color.a * COLOR.a);
	} else {
		vec3 col = tex.rgb;
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		float excess = max(0.0, lum - 0.68);
		col -= vec3(excess * highlight_compress * 1.4);
		col = mix(vec3(lum), col, saturation);
		col = mix(col, col * realm_tint.rgb, realm_blend);
		COLOR = vec4(col, alpha) * COLOR;
	}
}
