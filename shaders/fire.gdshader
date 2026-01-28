shader_type canvas_item;

// Fire shader with animated flames
uniform vec4 base_color : source_color = vec4(1.0, 0.3, 0.0, 1.0);
uniform vec4 tip_color : source_color = vec4(1.0, 0.9, 0.2, 1.0);
uniform vec4 background_color : source_color = vec4(0.05, 0.02, 0.0, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 1.2;
uniform float speed : hint_range(0.0, 3.0) = 1.5;
uniform float flame_height : hint_range(0.1, 1.0) = 0.7;
uniform float distortion : hint_range(0.0, 1.0) = 0.4;
uniform float scale : hint_range(1.0, 15.0) = 5.0;
uniform float flicker : hint_range(0.0, 1.0) = 0.3;

// Hash functions for noise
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
    float frequency = 1.0;

    for (int i = 0; i < 6; i++) {
        value += amplitude * noise(p * frequency);
        amplitude *= 0.5;
        frequency *= 2.0;
    }
    return value;
}

void fragment() {
    vec2 uv = UV;
    float time = TIME * speed;

    // Center the flame horizontally
    vec2 centered_uv = uv - vec2(0.5, 0.0);

    // Create upward movement
    vec2 noise_uv = centered_uv * scale;
    noise_uv.y -= time * 2.0;

    // Add horizontal distortion that increases with height
    float dist_noise = fbm(vec2(uv.y * 3.0, time * 0.5));
    noise_uv.x += dist_noise * distortion * (1.0 - uv.y);

    // Get fire noise
    float fire_noise = fbm(noise_uv);
    float fire_noise2 = fbm(noise_uv * 1.5 + vec2(50.0, time));
    fire_noise = (fire_noise + fire_noise2 * 0.5) / 1.5;

    // Create flame shape - narrow at top, wide at bottom
    float flame_width = 0.5 - uv.y * 0.4;
    float dist_from_center = abs(centered_uv.x);
    float flame_shape = smoothstep(flame_width, flame_width * 0.3, dist_from_center);

    // Vertical gradient for flame height
    float height_gradient = smoothstep(flame_height + 0.3, 0.0, uv.y);

    // Combine noise with shape
    float flame = fire_noise * flame_shape * height_gradient * intensity;

    // Add flicker effect
    float flicker_value = 1.0 + sin(time * 15.0) * flicker * 0.2 +
                          sin(time * 23.0) * flicker * 0.1;
    flame *= flicker_value;

    // Create color gradient based on flame intensity
    float color_mix = smoothstep(0.0, 0.8, flame);
    vec4 flame_color = mix(base_color, tip_color, color_mix);

    // Add glow at the base
    float glow = smoothstep(0.5, 0.0, uv.y) * smoothstep(0.4, 0.0, dist_from_center) * 0.3;

    // Final composition
    vec4 final_color = mix(background_color, flame_color, clamp(flame + glow, 0.0, 1.0));

    // Add bright core
    float core = flame * flame * 0.5;
    final_color.rgb += vec3(core);

    final_color.a = 1.0;
    COLOR = final_color;
}
