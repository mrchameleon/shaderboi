shader_type canvas_item;

// Smoke shader with animated rising smoke effect
uniform vec4 smoke_color : source_color = vec4(0.4, 0.4, 0.45, 1.0);
uniform vec4 background_color : source_color = vec4(0.1, 0.1, 0.12, 1.0);
uniform float density : hint_range(0.0, 2.0) = 1.0;
uniform float speed : hint_range(0.0, 3.0) = 1.0;
uniform float turbulence : hint_range(0.0, 2.0) = 0.8;
uniform float rise_speed : hint_range(0.0, 2.0) = 0.5;
uniform float scale : hint_range(1.0, 20.0) = 6.0;
uniform float softness : hint_range(0.0, 1.0) = 0.5;

// Simplex-style noise functions
vec3 mod289(vec3 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec2 mod289_2(vec2 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec3 permute(vec3 x) { return mod289(((x * 34.0) + 1.0) * x); }

float snoise(vec2 v) {
    const vec4 C = vec4(0.211324865405187, 0.366025403784439,
                        -0.577350269189626, 0.024390243902439);
    vec2 i  = floor(v + dot(v, C.yy));
    vec2 x0 = v - i + dot(i, C.xx);
    vec2 i1 = (x0.x > x0.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    vec4 x12 = x0.xyxy + C.xxzz;
    x12.xy -= i1;
    i = mod289_2(i);
    vec3 p = permute(permute(i.y + vec3(0.0, i1.y, 1.0)) + i.x + vec3(0.0, i1.x, 1.0));
    vec3 m = max(0.5 - vec3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
    m = m * m;
    m = m * m;
    vec3 x = 2.0 * fract(p * C.www) - 1.0;
    vec3 h = abs(x) - 0.5;
    vec3 ox = floor(x + 0.5);
    vec3 a0 = x - ox;
    m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);
    vec3 g;
    g.x = a0.x * x0.x + h.x * x0.y;
    g.yz = a0.yz * x12.xz + h.yz * x12.yw;
    return 130.0 * dot(m, g);
}

float fbm(vec2 p, float time) {
    float value = 0.0;
    float amplitude = 0.5;
    float frequency = 1.0;
    // Add movement over time
    p.y -= time * rise_speed;

    for (int i = 0; i < 5; i++) {
        // Add turbulent horizontal movement
        float turb_offset = snoise(vec2(p.y * 0.5, time * 0.5)) * turbulence;
        vec2 offset_p = p + vec2(turb_offset, 0.0);
        value += amplitude * snoise(offset_p * frequency);
        amplitude *= 0.5;
        frequency *= 2.0;
    }
    return value;
}

void fragment() {
    vec2 uv = UV;
    float time = TIME * speed;

    // Scale UV for noise sampling
    vec2 noise_uv = uv * scale;

    // Get layered noise values
    float noise1 = fbm(noise_uv, time);
    float noise2 = fbm(noise_uv * 1.5 + vec2(100.0, 0.0), time * 1.2);
    float combined_noise = (noise1 + noise2 * 0.5) / 1.5;

    // Create smoke density with vertical gradient (more smoke at bottom)
    float vertical_gradient = 1.0 - pow(uv.y, 0.7);
    float smoke = combined_noise * vertical_gradient * density;

    // Soften the smoke edges
    smoke = smoothstep(-softness, softness + 0.5, smoke);

    // Mix background and smoke colors
    vec4 final_color = mix(background_color, smoke_color, smoke);
    final_color.a = 1.0;

    COLOR = final_color;
}
