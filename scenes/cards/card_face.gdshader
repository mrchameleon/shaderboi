shader_type spatial;
render_mode depth_prepass_alpha, cull_back;

// Card identity
uniform int suit : hint_range(0, 3) = 0; // 0=clubs, 1=diamonds, 2=hearts, 3=spades
uniform int rank : hint_range(1, 13) = 1; // 1=ace through 13=king

// Card appearance
uniform vec4 card_color : source_color = vec4(0.98, 0.96, 0.92, 1.0);
uniform vec4 border_color : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform float border_width : hint_range(0.01, 0.05) = 0.02;
uniform float corner_radius : hint_range(0.02, 0.12) = 0.06;

// Suit colors
const vec3 BLACK_SUIT = vec3(0.1, 0.1, 0.1);
const vec3 RED_SUIT = vec3(0.8, 0.1, 0.1);

// Card dimensions
const float CARD_WIDTH = 0.635;
const float CARD_HEIGHT = 0.889;
const float ASPECT = CARD_HEIGHT / CARD_WIDTH;

varying vec3 local_vertex;

void vertex() {
	local_vertex = VERTEX;
}

// Signed distance function for rounded rectangle
float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Heart suit SDF
float sd_heart(vec2 p, float size) {
	p /= size;
	p.y -= 0.3;
	p.x = abs(p.x);

	if (p.y + p.x > 1.0) {
		return (length(p - vec2(0.25, 0.75)) - 0.5) * size;
	}
	return (sqrt(min(
		dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)),
		dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0))
	)) * sign(p.x - p.y)) * size;
}

// Diamond suit SDF
float sd_diamond(vec2 p, float size) {
	p = abs(p) / size;
	return (p.x + p.y - 1.0) * size * 0.707;
}

// Spade suit SDF
float sd_spade(vec2 p, float size) {
	p /= size;
	vec2 hp = vec2(abs(p.x), -p.y - 0.1);
	hp.y -= 0.3;

	float heart;
	if (hp.y + hp.x > 1.0) {
		heart = length(hp - vec2(0.25, 0.75)) - 0.5;
	} else {
		heart = sqrt(min(
			dot(hp - vec2(0.0, 1.0), hp - vec2(0.0, 1.0)),
			dot(hp - 0.5 * max(hp.x + hp.y, 0.0), hp - 0.5 * max(hp.x + hp.y, 0.0))
		)) * sign(hp.x - hp.y);
	}

	float stem = sd_rounded_box(p - vec2(0.0, 0.55), vec2(0.08, 0.25), 0.05);
	return min(heart, stem) * size;
}

// Club suit SDF
float sd_club(vec2 p, float size) {
	p /= size;

	float d = length(p - vec2(0.0, -0.25)) - 0.35;
	d = min(d, length(p - vec2(-0.3, 0.15)) - 0.3);
	d = min(d, length(p - vec2(0.3, 0.15)) - 0.3);

	float stem = sd_rounded_box(p - vec2(0.0, 0.55), vec2(0.08, 0.25), 0.05);
	return min(d, stem) * size;
}

// Get suit shape
float sd_suit(vec2 p, int s, float size) {
	if (s == 0) return sd_club(p, size);
	if (s == 1) return sd_diamond(p, size);
	if (s == 2) return sd_heart(p, size);
	return sd_spade(p, size);
}

// Get suit color
vec3 get_suit_color(int s) {
	if (s == 1 || s == 2) return RED_SUIT; // diamonds, hearts
	return BLACK_SUIT; // clubs, spades
}

// 7-segment digit patterns
int get_digit_segments(int digit) {
	if (digit == 0) return 63;
	if (digit == 1) return 6;
	if (digit == 2) return 91;
	if (digit == 3) return 79;
	if (digit == 4) return 102;
	if (digit == 5) return 109;
	if (digit == 6) return 125;
	if (digit == 7) return 7;
	if (digit == 8) return 127;
	if (digit == 9) return 111;
	return 0;
}

// Render 7-segment digit
float sd_digit(vec2 p, int digit, float size) {
	p /= size;
	int segs = get_digit_segments(digit);

	float thickness = 0.1;
	float len_h = 0.35;
	float len_v = 0.4;
	float gap = 0.45;

	float d = 1000.0;

	// Top
	if ((segs & 1) != 0) {
		d = min(d, sd_rounded_box(p - vec2(0.0, -gap), vec2(len_h, thickness), thickness * 0.5));
	}
	// Middle
	if ((segs & 64) != 0) {
		d = min(d, sd_rounded_box(p, vec2(len_h, thickness), thickness * 0.5));
	}
	// Bottom
	if ((segs & 8) != 0) {
		d = min(d, sd_rounded_box(p - vec2(0.0, gap), vec2(len_h, thickness), thickness * 0.5));
	}

	float voff = gap * 0.5;
	float hoff = len_h + thickness * 0.5;

	// Top-left
	if ((segs & 32) != 0) {
		d = min(d, sd_rounded_box(p - vec2(-hoff, -voff), vec2(thickness, len_v), thickness * 0.5));
	}
	// Top-right
	if ((segs & 2) != 0) {
		d = min(d, sd_rounded_box(p - vec2(hoff, -voff), vec2(thickness, len_v), thickness * 0.5));
	}
	// Bottom-left
	if ((segs & 16) != 0) {
		d = min(d, sd_rounded_box(p - vec2(-hoff, voff), vec2(thickness, len_v), thickness * 0.5));
	}
	// Bottom-right
	if ((segs & 4) != 0) {
		d = min(d, sd_rounded_box(p - vec2(hoff, voff), vec2(thickness, len_v), thickness * 0.5));
	}

	return d * size;
}

// Letter A
float sd_letter_A(vec2 p, float size) {
	p /= size;
	float d = 1000.0;

	// Left diagonal
	vec2 p1 = p - vec2(-0.2, 0.0);
	float a1 = 0.3;
	vec2 r1 = vec2(p1.x * cos(a1) + p1.y * sin(a1), -p1.x * sin(a1) + p1.y * cos(a1));
	d = min(d, sd_rounded_box(r1, vec2(0.1, 0.55), 0.05));

	// Right diagonal
	vec2 p2 = p - vec2(0.2, 0.0);
	float a2 = -0.3;
	vec2 r2 = vec2(p2.x * cos(a2) + p2.y * sin(a2), -p2.x * sin(a2) + p2.y * cos(a2));
	d = min(d, sd_rounded_box(r2, vec2(0.1, 0.55), 0.05));

	// Crossbar
	d = min(d, sd_rounded_box(p - vec2(0.0, 0.15), vec2(0.28, 0.08), 0.04));

	return d * size;
}

// Letter J
float sd_letter_J(vec2 p, float size) {
	p /= size;
	float d = 1000.0;

	// Top bar
	d = min(d, sd_rounded_box(p - vec2(0.0, -0.45), vec2(0.35, 0.08), 0.04));
	// Vertical stem
	d = min(d, sd_rounded_box(p - vec2(0.12, -0.05), vec2(0.1, 0.42), 0.05));
	// Bottom curve
	vec2 cp = p - vec2(-0.12, 0.38);
	float curve = abs(length(cp) - 0.24) - 0.1;
	if (cp.y < 0.05 && cp.x < 0.24) d = min(d, curve);

	return d * size;
}

// Letter Q
float sd_letter_Q(vec2 p, float size) {
	p /= size;
	float d = abs(length(p) - 0.38) - 0.1;

	// Tail
	vec2 tp = p - vec2(0.18, 0.38);
	float angle = -0.7;
	vec2 rt = vec2(tp.x * cos(angle) + tp.y * sin(angle), -tp.x * sin(angle) + tp.y * cos(angle));
	d = min(d, sd_rounded_box(rt, vec2(0.08, 0.22), 0.04));

	return d * size;
}

// Letter K
float sd_letter_K(vec2 p, float size) {
	p /= size;
	float d = 1000.0;

	// Vertical bar
	d = min(d, sd_rounded_box(p - vec2(-0.22, 0.0), vec2(0.1, 0.55), 0.05));

	// Upper diagonal
	vec2 p1 = p - vec2(0.12, -0.22);
	float a1 = -0.65;
	vec2 r1 = vec2(p1.x * cos(a1) + p1.y * sin(a1), -p1.x * sin(a1) + p1.y * cos(a1));
	d = min(d, sd_rounded_box(r1, vec2(0.08, 0.38), 0.04));

	// Lower diagonal
	vec2 p2 = p - vec2(0.12, 0.28);
	float a2 = 0.65;
	vec2 r2 = vec2(p2.x * cos(a2) + p2.y * sin(a2), -p2.x * sin(a2) + p2.y * cos(a2));
	d = min(d, sd_rounded_box(r2, vec2(0.08, 0.38), 0.04));

	return d * size;
}

// Render card value
float sd_card_value(vec2 p, int value, float size) {
	if (value == 1) return sd_letter_A(p, size);
	if (value == 11) return sd_letter_J(p, size);
	if (value == 12) return sd_letter_Q(p, size);
	if (value == 13) return sd_letter_K(p, size);

	if (value == 10) {
		float d1 = sd_digit(p - vec2(-size * 0.55, 0.0), 1, size * 0.85);
		float d0 = sd_digit(p - vec2(size * 0.55, 0.0), 0, size * 0.85);
		return min(d1, d0);
	}

	return sd_digit(p, value, size);
}

void fragment() {
	// PlaneMesh: vertices are already in card-space
	// X from -width/2 to +width/2, Y from -height/2 to +height/2
	vec2 p = vec2(local_vertex.x / CARD_WIDTH, local_vertex.y / CARD_HEIGHT);

	// Aspect-corrected coordinates
	vec2 asp = p * vec2(1.0, ASPECT);
	float half_w = 0.5;
	float half_h = 0.5 * ASPECT;

	// Card bounds
	float card_dist = sd_rounded_box(asp, vec2(half_w - 0.01, half_h - 0.01), corner_radius);

	vec3 color = card_color.rgb;
	float alpha = 1.0;

	// Outside card - transparent
	if (card_dist > 0.0) {
		alpha = 0.0;
	}
	// Border
	else if (card_dist > -border_width) {
		color = border_color.rgb;
	}
	else {
		// Card content area - use normalized card UV (-1 to 1 range)
		// In 3D: +Y is up (top of card), +X is right
		// We want: top-left corner to have rank/suit upright
		vec2 card_uv = p * 2.0;
		vec3 suit_color = get_suit_color(suit);

		// Corner value (top-left): card_uv near (-1, +1)
		// Offset so SDF center (0,0) aligns with top-left area
		vec2 corner_pos = card_uv - vec2(-0.68, 0.78);
		float corner_value = sd_card_value(corner_pos, rank, 0.22);
		if (corner_value < 0.0) color = suit_color;

		// Corner suit symbol (below value in top-left)
		vec2 corner_suit_pos = card_uv - vec2(-0.68, 0.48);
		float corner_suit = sd_suit(corner_suit_pos, suit, 0.12);
		if (corner_suit < 0.0) color = suit_color;

		// Bottom-right corner (rotated 180°): card_uv near (+1, -1)
		vec2 br_uv = -card_uv; // flip for 180° rotation
		vec2 br_corner = br_uv - vec2(-0.68, 0.78);
		float br_value = sd_card_value(br_corner, rank, 0.22);
		if (br_value < 0.0) color = suit_color;

		vec2 br_suit_pos = br_uv - vec2(-0.68, 0.48);
		float br_suit = sd_suit(br_suit_pos, suit, 0.12);
		if (br_suit < 0.0) color = suit_color;

		// Center suit (large) for face cards and ace
		if (rank == 1 || rank >= 11) {
			float center_suit = sd_suit(card_uv, suit, 0.45);
			if (center_suit < 0.0) color = suit_color;
		}
		// Pip patterns for number cards
		else {
			float pip_size = 0.14;

			// Center pip for 3, 5, 9
			if (rank == 3 || rank == 5 || rank == 9) {
				if (sd_suit(card_uv, suit, pip_size) < 0.0) color = suit_color;
			}

			// Top pips (upright) - positive Y
			if (rank >= 2) {
				if (sd_suit(card_uv - vec2(0.0, 0.55), suit, pip_size) < 0.0) color = suit_color;
			}
			// Bottom pips (rotated 180°) - negative Y
			if (rank >= 2) {
				if (sd_suit(-(card_uv - vec2(0.0, -0.55)), suit, pip_size) < 0.0) color = suit_color;
			}

			// Top corners for 4+
			if (rank >= 4) {
				if (sd_suit(card_uv - vec2(-0.28, 0.55), suit, pip_size) < 0.0) color = suit_color;
				if (sd_suit(card_uv - vec2(0.28, 0.55), suit, pip_size) < 0.0) color = suit_color;
			}
			// Bottom corners for 4+ (rotated)
			if (rank >= 4) {
				if (sd_suit(-(card_uv - vec2(-0.28, -0.55)), suit, pip_size) < 0.0) color = suit_color;
				if (sd_suit(-(card_uv - vec2(0.28, -0.55)), suit, pip_size) < 0.0) color = suit_color;
			}

			// Middle row for 6+
			if (rank >= 6) {
				if (sd_suit(card_uv - vec2(-0.28, 0.0), suit, pip_size) < 0.0) color = suit_color;
				if (sd_suit(card_uv - vec2(0.28, 0.0), suit, pip_size) < 0.0) color = suit_color;
			}

			// Upper-middle pip for 7, 8
			if (rank == 7 || rank == 8) {
				if (sd_suit(card_uv - vec2(0.0, 0.27), suit, pip_size) < 0.0) color = suit_color;
			}
			// Lower-middle pip for 8 (rotated)
			if (rank == 8) {
				if (sd_suit(-(card_uv - vec2(0.0, -0.27)), suit, pip_size) < 0.0) color = suit_color;
			}

			// Upper mid-rows for 9, 10
			if (rank >= 9) {
				if (sd_suit(card_uv - vec2(-0.28, 0.27), suit, pip_size) < 0.0) color = suit_color;
				if (sd_suit(card_uv - vec2(0.28, 0.27), suit, pip_size) < 0.0) color = suit_color;
			}
			// Lower mid-rows for 9, 10 (rotated)
			if (rank >= 9) {
				if (sd_suit(-(card_uv - vec2(-0.28, -0.27)), suit, pip_size) < 0.0) color = suit_color;
				if (sd_suit(-(card_uv - vec2(0.28, -0.27)), suit, pip_size) < 0.0) color = suit_color;
			}

			// Center vertical pips for 10
			if (rank == 10) {
				if (sd_suit(card_uv - vec2(0.0, 0.41), suit, pip_size) < 0.0) color = suit_color;
				if (sd_suit(-(card_uv - vec2(0.0, -0.41)), suit, pip_size) < 0.0) color = suit_color;
			}
		}

		// Subtle card texture
		float grain = fract(sin(dot(p * 400.0, vec2(12.9898, 78.233))) * 43758.5453);
		color += (grain - 0.5) * 0.015;
	}

	ALBEDO = color;
	ALPHA = alpha;
	ROUGHNESS = 0.4;
	METALLIC = 0.0;
}
