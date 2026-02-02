shader_type spatial;
render_mode depth_prepass_alpha, cull_back;

// Card back appearance
uniform vec4 primary_color : source_color = vec4(0.15, 0.25, 0.55, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.08, 0.12, 0.28, 1.0);
uniform vec4 accent_color : source_color = vec4(0.85, 0.75, 0.45, 1.0);
uniform float border_width : hint_range(0.01, 0.08) = 0.04;
uniform float corner_radius : hint_range(0.02, 0.15) = 0.06;
uniform float pattern_scale : hint_range(4.0, 20.0) = 10.0;

// Card dimensions for aspect ratio (width x height)
const float CARD_WIDTH = 0.635;
const float CARD_HEIGHT = 0.889;
const float ASPECT = CARD_HEIGHT / CARD_WIDTH; // 1.4

varying vec3 local_vertex;

void vertex() {
	local_vertex = VERTEX;
}

// Signed distance to rounded rectangle
float sd_rounded_rect(vec2 p, vec2 size, float radius) {
	vec2 q = abs(p) - size + radius;
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - radius;
}

// Diamond shape for pattern
float sd_diamond(vec2 p, float size) {
	p = abs(p);
	return (p.x + p.y - size) * 0.707;
}

void fragment() {
	// PlaneMesh: vertices are already in card-space
	// X from -width/2 to +width/2, Y from -height/2 to +height/2
	vec2 p = vec2(local_vertex.x / CARD_WIDTH, local_vertex.y / CARD_HEIGHT);

	// p is now -0.5 to 0.5 in both dimensions, representing the card face
	// Scale for aspect-corrected coordinate space
	vec2 asp = p * vec2(1.0, ASPECT);

	// Card bounds with rounded corners (in aspect-corrected space)
	float half_w = 0.5;
	float half_h = 0.5 * ASPECT;
	float card_dist = sd_rounded_rect(asp, vec2(half_w - 0.01, half_h - 0.01), corner_radius);

	// Inner border
	float inner_dist = sd_rounded_rect(asp, vec2(half_w - border_width - 0.01, half_h - border_width - 0.01), corner_radius * 0.7);

	vec3 color = primary_color.rgb;
	float alpha = 1.0;

	// Outside card - transparent
	if (card_dist > 0.0) {
		alpha = 0.0;
	}
	// Outer border (gold/accent)
	else if (card_dist > -border_width * 0.5) {
		color = accent_color.rgb;
	}
	// Inner area with pattern
	else if (inner_dist < 0.0) {
		// Diamond crosshatch pattern
		vec2 pattern_p = asp * pattern_scale;

		// Create diamond lattice
		float diag1 = sin((pattern_p.x + pattern_p.y) * PI);
		float diag2 = sin((pattern_p.x - pattern_p.y) * PI);
		float pattern = max(diag1, diag2);
		pattern = smoothstep(0.2, 0.8, pattern);

		color = mix(secondary_color.rgb, primary_color.rgb, pattern);

		// Center emblem
		float center_dist = length(asp);
		if (center_dist < 0.18) {
			// Outer ring
			float ring1 = abs(center_dist - 0.15) - 0.015;
			// Inner ring
			float ring2 = abs(center_dist - 0.10) - 0.008;
			// Center diamond
			float diamond = sd_diamond(asp, 0.05);

			if (ring1 < 0.0 || ring2 < 0.0 || diamond < 0.0) {
				color = accent_color.rgb;
			}
		}

		// Corner ornaments
		float corner_offset_x = half_w - border_width - 0.08;
		float corner_offset_y = half_h - border_width - 0.08;
		vec2 corners[4];
		corners[0] = vec2(-corner_offset_x, corner_offset_y);
		corners[1] = vec2(corner_offset_x, corner_offset_y);
		corners[2] = vec2(-corner_offset_x, -corner_offset_y);
		corners[3] = vec2(corner_offset_x, -corner_offset_y);

		for (int i = 0; i < 4; i++) {
			float ornament = length(asp - corners[i]) - 0.04;
			if (ornament < 0.0) {
				color = accent_color.rgb;
			}
		}
	}
	// Inner border band
	else {
		color = accent_color.rgb;
	}

	// Subtle grain texture
	float grain = fract(sin(dot(p * 500.0, vec2(12.9898, 78.233))) * 43758.5453);
	color += (grain - 0.5) * 0.02;

	ALBEDO = color;
	ALPHA = alpha;
	ROUGHNESS = 0.35;
	METALLIC = 0.0;
}
