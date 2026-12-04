shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.06, 0.07, 0.075, 1.0);
uniform float roughness_value : hint_range(0.05, 1.0) = 0.55;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.2;
uniform float grain_scale : hint_range(4.0, 180.0) = 54.0;
uniform float grain_strength : hint_range(0.0, 0.35) = 0.10;
uniform float scratch_strength : hint_range(0.0, 0.3) = 0.08;
uniform float camo_strength : hint_range(0.0, 0.4) = 0.0;
uniform vec4 camo_color : source_color = vec4(0.12, 0.15, 0.13, 1.0);

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
    vec2 uv = UV;
    float broad = noise2(uv * 8.0);
    float mid = noise2(uv * grain_scale);
    float fine = noise2(uv * grain_scale * 2.7);
    float grain = (mid - 0.5) * grain_strength + (fine - 0.5) * grain_strength * 0.34;
    float camo = smoothstep(0.53, 0.72, noise2(uv * 13.0 + vec2(broad * 2.0)));
    vec3 albedo = base_color.rgb + vec3(grain);
    albedo = mix(albedo, camo_color.rgb, camo * camo_strength);
    float scratch_line = smoothstep(0.985, 1.0, sin(uv.y * 420.0 + noise2(uv * 19.0) * 8.0) * 0.5 + 0.5);
    float scratches = scratch_line * scratch_strength;
    albedo *= 1.0 - scratches;
    float wear = smoothstep(0.78, 0.98, noise2(uv * 37.0 + vec2(2.1, 7.3)));
    albedo = mix(albedo, vec3(0.31, 0.33, 0.32), wear * 0.10 * metallic_value);
    ALBEDO = max(albedo, vec3(0.0));
    METALLIC = metallic_value;
    ROUGHNESS = clamp(roughness_value + (fine - 0.5) * 0.10 + scratches * 0.15, 0.05, 1.0);
}
