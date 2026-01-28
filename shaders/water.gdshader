shader_type canvas_item;

// Water shader with animated waves and caustics
uniform vec4 shallow_color : source_color = vec4(0.2, 0.6, 0.8, 1.0);
uniform vec4 deep_color : source_color = vec4(0.0, 0.2, 0.4, 1.0);
uniform vec4 foam_color : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform float wave_speed : hint_range(0.0, 3.0) = 1.0;
uniform float wave_scale : hint_range(1.0, 20.0) = 8.0;
uniform float wave_height : hint_range(0.0, 1.0) = 0.3;
uniform float foam_amount : hint_range(0.0, 1.0) = 0.4;
uniform float caustic_intensity : hint_range(0.0, 1.0) = 0.5;
uniform float depth_gradient : hint_range(0.0, 2.0) = 1.0;
uniform float sparkle : hint_range(0.0, 1.0) = 0.3;

// Noise functions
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

// Voronoi for caustics
float voronoi(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    float min_dist = 1.0;

    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 neighbor = vec2(float(x), float(y));
            vec2 point = hash(i + neighbor) * vec2(hash(i + neighbor + vec2(50.0, 50.0)));
            vec2 diff = neighbor + point - f;
            float dist = length(diff);
            min_dist = min(min_dist, dist);
        }
    }

    return min_dist;
}

void fragment() {
    vec2 uv = UV;
    float time = TIME * wave_speed;

    // Create wave distortion
    vec2 wave_uv = uv * wave_scale;
    float wave1 = sin(wave_uv.x + time * 1.5) * cos(wave_uv.y * 0.5 + time);
    float wave2 = sin(wave_uv.x * 0.7 - time) * sin(wave_uv.y * 0.8 + time * 0.7);
    float waves = (wave1 + wave2) * 0.5 * wave_height;

    // Add noise-based waves
    float noise_wave = fbm(wave_uv + vec2(time * 0.3, time * 0.2)) - 0.5;
    waves += noise_wave * wave_height * 0.5;

    // Distort UV for ripple effect
    vec2 distorted_uv = uv + vec2(waves * 0.02, waves * 0.02);

    // Depth gradient (deeper at bottom/center)
    float depth = uv.y * depth_gradient;
    depth += fbm(uv * 3.0 + time * 0.1) * 0.2;
    depth = clamp(depth, 0.0, 1.0);

    // Base water color
    vec4 water_color = mix(shallow_color, deep_color, depth);

    // Add caustics
    vec2 caustic_uv = distorted_uv * wave_scale * 1.5;
    caustic_uv += vec2(time * 0.5, time * 0.3);
    float caustic1 = voronoi(caustic_uv);
    float caustic2 = voronoi(caustic_uv * 1.3 + vec2(time * 0.2, -time * 0.1));
    float caustics = (caustic1 + caustic2) * 0.5;
    caustics = pow(caustics, 1.5) * caustic_intensity;

    // Apply caustics (more visible in shallow areas)
    water_color.rgb += caustics * (1.0 - depth * 0.5);

    // Add foam on wave peaks
    float foam_threshold = 1.0 - foam_amount;
    float foam = smoothstep(foam_threshold, foam_threshold + 0.2, waves + 0.5 + noise_wave);
    foam *= smoothstep(0.3, 0.0, uv.y); // More foam at top
    water_color = mix(water_color, foam_color, foam * 0.7);

    // Add sparkles/highlights
    float sparkle_noise = noise(distorted_uv * 50.0 + time * 2.0);
    sparkle_noise = pow(sparkle_noise, 8.0) * sparkle;
    water_color.rgb += vec3(sparkle_noise);

    // Subtle wave highlight
    float highlight = smoothstep(0.3, 0.5, waves + 0.5) * 0.15 * (1.0 - depth);
    water_color.rgb += vec3(highlight);

    water_color.a = 1.0;
    COLOR = water_color;
}
