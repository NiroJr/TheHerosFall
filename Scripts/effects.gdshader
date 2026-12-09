shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform float spawn_progress : hint_range(0.0, 1.0) = 1.0;
uniform float line_count : hint_range(4.0, 128.0) = 24.0;
//The line that spawns from the botoom to top
uniform vec4 edge_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float edge_width : hint_range(0.0, 0.15) = 0.03;

bool should_discard_line_spawn(vec2 uv, float progress, float lines) {
	float line_y = floor((1.0-uv.y) * lines) / lines;
	return line_y > progress;
}

vec3 apply_line_spawn_edge(vec3 base_rgb, vec2 uv, float progress, float lines, float tint_strength, vec4 tint) {
	if (progress >= 0.999 || progress <= 0.001) {
		return base_rgb;
	}
	float y = 1.0 - uv.y;
	float line_step = 1.0 / max(lines, 1.0);
	float line_y = floor(y * lines) / lines;

	if (line_y > progress && line_y <= progress + line_step) {
		return mix(base_rgb, tint.rgb, tint_strength);
	}
	return base_rgb;
}

vec3 apply_hit_flash(vec3 base_rgb, float amount, vec4 tint) {
	return mix(base_rgb, tint.rgb, amount);
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	if (tex_color.a <= 0.001) {
		discard;
	}

	bool is_spawning = spawn_progress < 0.999;
	vec3 rgb = tex_color.rgb;

	if (is_spawning) {
		float line_step = 1.0 / max(line_count, 1.0);
		float y = 1.0 - UV.y;
		float line_y = floor(y * line_count) / line_count;

		rgb = apply_line_spawn_edge(rgb, UV, spawn_progress, line_count, 0.75, edge_color);

		if (line_y > spawn_progress + line_step) {
			discard;
		}
	} else {
		rgb = apply_hit_flash(rgb, flash, flash_color);
	}

	COLOR = vec4(rgb, tex_color.a);
}