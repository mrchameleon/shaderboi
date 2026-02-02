shader_type canvas_item;

// Blackjack table with animated playing cards
uniform vec4 felt_color : source_color = vec4(0.05, 0.35, 0.15, 1.0);
uniform vec4 felt_highlight : source_color = vec4(0.08, 0.45, 0.2, 1.0);
uniform vec4 card_color : source_color = vec4(0.98, 0.96, 0.92, 1.0);
uniform vec4 card_back_color : source_color = vec4(0.7, 0.1, 0.15, 1.0);
uniform float animation_speed : hint_range(0.1, 5.0) = 1.0;
uniform float card_scale : hint_range(0.3, 1.5) = 0.8;
uniform float felt_texture_scale : hint_range(5.0, 50.0) = 20.0;
uniform float shadow_intensity : hint_range(0.0, 1.0) = 0.4;
uniform bool show_card_back = false;
uniform bool pause_animation = false;

// Noise for felt texture
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; i++) {
        value += amplitude * noise(p);
        p *= 2.0;
        amplitude *= 0.5;
    }
    return value;
}

// Signed distance function for rounded rectangle
float sdRoundedBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Heart suit SDF
float sdHeart(vec2 p, float size) {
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
float sdDiamond(vec2 p, float size) {
    p = abs(p) / size;
    return (p.x + p.y - 1.0) * size * 0.707;
}

// Spade suit SDF
float sdSpade(vec2 p, float size) {
    p /= size;
    vec2 hp = vec2(abs(p.x), -p.y - 0.1);
    hp.y -= 0.3;

    // Heart shape (upside down)
    float heart;
    if (hp.y + hp.x > 1.0) {
        heart = length(hp - vec2(0.25, 0.75)) - 0.5;
    } else {
        heart = sqrt(min(
            dot(hp - vec2(0.0, 1.0), hp - vec2(0.0, 1.0)),
            dot(hp - 0.5 * max(hp.x + hp.y, 0.0), hp - 0.5 * max(hp.x + hp.y, 0.0))
        )) * sign(hp.x - hp.y);
    }

    // Stem
    float stem = sdRoundedBox(p - vec2(0.0, 0.55), vec2(0.08, 0.25), 0.05);

    return min(heart, stem) * size;
}

// Club suit SDF
float sdClub(vec2 p, float size) {
    p /= size;

    // Three circles
    float d = length(p - vec2(0.0, -0.25)) - 0.35; // top
    d = min(d, length(p - vec2(-0.3, 0.15)) - 0.3); // bottom left
    d = min(d, length(p - vec2(0.3, 0.15)) - 0.3);  // bottom right

    // Stem
    float stem = sdRoundedBox(p - vec2(0.0, 0.55), vec2(0.08, 0.25), 0.05);

    return min(d, stem) * size;
}

// 7-segment digit patterns (bits: top, top-right, bottom-right, bottom, bottom-left, top-left, middle)
int getDigitSegments(int digit) {
    if (digit == 0) return 63;  // 0111111
    if (digit == 1) return 6;   // 0000110
    if (digit == 2) return 91;  // 1011011
    if (digit == 3) return 79;  // 1001111
    if (digit == 4) return 102; // 1100110
    if (digit == 5) return 109; // 1101101
    if (digit == 6) return 125; // 1111101
    if (digit == 7) return 7;   // 0000111
    if (digit == 8) return 127; // 1111111
    if (digit == 9) return 111; // 1101111
    return 0;
}

// Render 7-segment digit
float sdSegmentDigit(vec2 p, int digit, float size) {
    p /= size;
    int segs = getDigitSegments(digit);

    float thickness = 0.08;
    float length_h = 0.35;
    float length_v = 0.4;
    float gap = 0.45;

    float d = 1000.0;

    // Horizontal segments
    // Top
    if ((segs & 1) != 0) {
        vec2 sp = p - vec2(0.0, -gap);
        d = min(d, sdRoundedBox(sp, vec2(length_h, thickness), thickness * 0.5));
    }
    // Middle
    if ((segs & 64) != 0) {
        d = min(d, sdRoundedBox(p, vec2(length_h, thickness), thickness * 0.5));
    }
    // Bottom
    if ((segs & 8) != 0) {
        vec2 sp = p - vec2(0.0, gap);
        d = min(d, sdRoundedBox(sp, vec2(length_h, thickness), thickness * 0.5));
    }

    // Vertical segments
    float voff = gap * 0.5;
    float hoff = length_h + thickness * 0.5;

    // Top-left
    if ((segs & 32) != 0) {
        vec2 sp = p - vec2(-hoff, -voff);
        d = min(d, sdRoundedBox(sp, vec2(thickness, length_v), thickness * 0.5));
    }
    // Top-right
    if ((segs & 2) != 0) {
        vec2 sp = p - vec2(hoff, -voff);
        d = min(d, sdRoundedBox(sp, vec2(thickness, length_v), thickness * 0.5));
    }
    // Bottom-left
    if ((segs & 16) != 0) {
        vec2 sp = p - vec2(-hoff, voff);
        d = min(d, sdRoundedBox(sp, vec2(thickness, length_v), thickness * 0.5));
    }
    // Bottom-right
    if ((segs & 4) != 0) {
        vec2 sp = p - vec2(hoff, voff);
        d = min(d, sdRoundedBox(sp, vec2(thickness, length_v), thickness * 0.5));
    }

    return d * size;
}

// Letter SDFs for A, J, Q, K
float sdLetterA(vec2 p, float size) {
    p /= size;
    float d = 1000.0;

    // Left diagonal
    vec2 p1 = p - vec2(-0.2, 0.0);
    float angle1 = 0.3;
    vec2 r1 = vec2(p1.x * cos(angle1) + p1.y * sin(angle1), -p1.x * sin(angle1) + p1.y * cos(angle1));
    d = min(d, sdRoundedBox(r1, vec2(0.08, 0.5), 0.04));

    // Right diagonal
    vec2 p2 = p - vec2(0.2, 0.0);
    float angle2 = -0.3;
    vec2 r2 = vec2(p2.x * cos(angle2) + p2.y * sin(angle2), -p2.x * sin(angle2) + p2.y * cos(angle2));
    d = min(d, sdRoundedBox(r2, vec2(0.08, 0.5), 0.04));

    // Crossbar
    d = min(d, sdRoundedBox(p - vec2(0.0, 0.15), vec2(0.25, 0.06), 0.03));

    return d * size;
}

float sdLetterJ(vec2 p, float size) {
    p /= size;
    float d = 1000.0;

    // Top bar
    d = min(d, sdRoundedBox(p - vec2(0.0, -0.45), vec2(0.3, 0.06), 0.03));

    // Vertical stem
    d = min(d, sdRoundedBox(p - vec2(0.1, 0.0), vec2(0.08, 0.4), 0.04));

    // Bottom curve (approximate with arc)
    vec2 cp = p - vec2(-0.1, 0.35);
    float curve = abs(length(cp) - 0.2) - 0.08;
    if (cp.y < 0.0 && cp.x < 0.2) d = min(d, curve);

    return d * size;
}

float sdLetterQ(vec2 p, float size) {
    p /= size;

    // Main circle
    float d = abs(length(p - vec2(0.0, 0.0)) - 0.35) - 0.08;

    // Tail
    vec2 tp = p - vec2(0.15, 0.35);
    float angle = -0.7;
    vec2 rt = vec2(tp.x * cos(angle) + tp.y * sin(angle), -tp.x * sin(angle) + tp.y * cos(angle));
    d = min(d, sdRoundedBox(rt, vec2(0.06, 0.2), 0.03));

    return d * size;
}

float sdLetterK(vec2 p, float size) {
    p /= size;
    float d = 1000.0;

    // Vertical bar
    d = min(d, sdRoundedBox(p - vec2(-0.2, 0.0), vec2(0.08, 0.5), 0.04));

    // Upper diagonal
    vec2 p1 = p - vec2(0.1, -0.2);
    float angle1 = -0.6;
    vec2 r1 = vec2(p1.x * cos(angle1) + p1.y * sin(angle1), -p1.x * sin(angle1) + p1.y * cos(angle1));
    d = min(d, sdRoundedBox(r1, vec2(0.06, 0.35), 0.03));

    // Lower diagonal
    vec2 p2 = p - vec2(0.1, 0.25);
    float angle2 = 0.6;
    vec2 r2 = vec2(p2.x * cos(angle2) + p2.y * sin(angle2), -p2.x * sin(angle2) + p2.y * cos(angle2));
    d = min(d, sdRoundedBox(r2, vec2(0.06, 0.35), 0.03));

    return d * size;
}

// Render card value (A, 2-10, J, Q, K)
float sdCardValue(vec2 p, int value, float size) {
    // value: 1=A, 2-10, 11=J, 12=Q, 13=K
    if (value == 1) return sdLetterA(p, size);
    if (value == 11) return sdLetterJ(p, size);
    if (value == 12) return sdLetterQ(p, size);
    if (value == 13) return sdLetterK(p, size);

    if (value == 10) {
        // Two digits
        float d1 = sdSegmentDigit(p - vec2(-size * 0.5, 0.0), 1, size * 0.8);
        float d0 = sdSegmentDigit(p - vec2(size * 0.5, 0.0), 0, size * 0.8);
        return min(d1, d0);
    }

    return sdSegmentDigit(p, value, size);
}

// Render suit symbol
float sdSuit(vec2 p, int suit, float size) {
    // suit: 0=hearts, 1=diamonds, 2=clubs, 3=spades
    if (suit == 0) return sdHeart(p, size);
    if (suit == 1) return sdDiamond(p, size);
    if (suit == 2) return sdClub(p, size);
    return sdSpade(p, size);
}

// Get suit color (red for hearts/diamonds, black for clubs/spades)
vec3 getSuitColor(int suit) {
    if (suit == 0 || suit == 1) return vec3(0.8, 0.1, 0.1);
    return vec3(0.1, 0.1, 0.1);
}

// Card back pattern
float cardBackPattern(vec2 p, float size) {
    p /= size;
    // Diamond lattice pattern
    vec2 gp = fract(p * 8.0) - 0.5;
    float d = sdDiamond(gp, 0.3);
    return d;
}

void fragment() {
    vec2 uv = UV;
    vec2 centered = uv - 0.5;

    // Aspect ratio correction
    float aspect = 16.0 / 9.0; // Assume widescreen
    centered.x *= aspect;

    // Calculate current card (0-51)
    float time_val = pause_animation ? 0.0 : TIME;
    int card_index = int(mod(time_val * animation_speed, 52.0));
    int suit = card_index / 13;       // 0-3
    int value = (card_index % 13) + 1; // 1-13

    // === FELT BACKGROUND ===
    vec2 felt_uv = uv * felt_texture_scale;

    // Weave pattern
    float weave1 = sin(felt_uv.x * 3.14159 * 2.0) * sin(felt_uv.y * 3.14159 * 2.0);
    float weave2 = sin((felt_uv.x + felt_uv.y) * 3.14159) * 0.5;
    float weave = weave1 * 0.3 + weave2 * 0.2;

    // Noise for fabric texture
    float felt_noise = fbm(felt_uv * 2.0) * 0.15;
    float fine_noise = noise(felt_uv * 8.0) * 0.08;

    vec3 felt = mix(felt_color.rgb, felt_highlight.rgb, weave * 0.5 + 0.5);
    felt += felt_noise + fine_noise - 0.1;

    // Subtle vignette on felt
    float vignette = 1.0 - length(centered) * 0.3;
    felt *= vignette;

    vec4 final_color = vec4(felt, 1.0);

    // === CARD ===
    float card_width = 0.25 * card_scale;
    float card_height = 0.38 * card_scale;
    float corner_radius = 0.02 * card_scale;

    // Card shadow
    vec2 shadow_offset = vec2(0.015, 0.02);
    float shadow_dist = sdRoundedBox(centered + shadow_offset, vec2(card_width, card_height), corner_radius);
    float shadow = smoothstep(0.02, 0.0, shadow_dist) * shadow_intensity;
    final_color.rgb *= 1.0 - shadow;

    // Card shape
    float card_dist = sdRoundedBox(centered, vec2(card_width, card_height), corner_radius);

    if (card_dist < 0.0) {
        // Inside card
        vec2 card_uv = centered / vec2(card_width, card_height); // -1 to 1 range on card

        if (show_card_back) {
            // Card back design
            vec3 back_col = card_back_color.rgb;

            // Border
            float border_dist = sdRoundedBox(centered, vec2(card_width - 0.015, card_height - 0.015), corner_radius - 0.005);
            if (border_dist > 0.0) {
                back_col = card_color.rgb;
            } else {
                // Pattern inside
                float pattern = cardBackPattern(card_uv, 0.3);
                vec3 pattern_col = card_back_color.rgb * 0.7;
                back_col = mix(pattern_col, card_back_color.rgb, smoothstep(-0.02, 0.02, pattern));
            }

            final_color = vec4(back_col, 1.0);
        } else {
            // Card front
            vec3 card_col = card_color.rgb;
            vec3 suit_col = getSuitColor(suit);

            // Corner value (top-left)
            vec2 corner_pos = card_uv + vec2(0.65, 0.82);
            float corner_value = sdCardValue(corner_pos, value, 0.18);
            if (corner_value < 0.0) card_col = suit_col;

            // Corner suit (below value)
            vec2 corner_suit_pos = card_uv + vec2(0.65, 0.55);
            float corner_suit = sdSuit(corner_suit_pos, suit, 0.1);
            if (corner_suit < 0.0) card_col = suit_col;

            // Bottom-right corner (rotated 180)
            vec2 br_corner = -card_uv + vec2(0.65, 0.82);
            float br_value = sdCardValue(br_corner, value, 0.18);
            if (br_value < 0.0) card_col = suit_col;

            vec2 br_suit_pos = -card_uv + vec2(0.65, 0.55);
            float br_suit = sdSuit(br_suit_pos, suit, 0.1);
            if (br_suit < 0.0) card_col = suit_col;

            // Center suit (large)
            float center_suit = sdSuit(card_uv, suit, 0.35);
            if (center_suit < 0.0) card_col = suit_col;

            // Card edge highlight
            float edge_highlight = smoothstep(0.0, -0.01, card_dist) * 0.1;
            card_col += edge_highlight;

            final_color = vec4(card_col, 1.0);
        }
    }

    // Anti-aliased card edge
    float card_edge = smoothstep(0.003, 0.0, card_dist);

    // Info display: show card name at bottom
    // (Card number / total shown via animation)

    COLOR = final_color;
}
