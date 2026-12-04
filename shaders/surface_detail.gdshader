shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.72, 0.82, 0.88, 1.0);
uniform float noise_scale = 1.7;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.88;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float snow_layer : hint_range(0.0, 1.0) = 0.0;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.55;
uniform float bump_strength : hint_range(0.0, 0.08) = 0.025;
varying vec3 world_position;
float hash31(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}
float noise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(hash31(i), hash31(i + vec3(1.0,0.0,0.0)), f.x);
    float b = mix(hash31(i + vec3(0.0,1.0,0.0)), hash31(i + vec3(1.0,1.0,0.0)), f.x);
    float c = mix(hash31(i + vec3(0.0,0.0,1.0)), hash31(i + vec3(1.0,0.0,1.0)), f.x);
    float d = mix(hash31(i + vec3(0.0,1.0,1.0)), hash31(i + vec3(1.0,1.0,1.0)), f.x);
    return mix(mix(a,b,f.y), mix(c,d,f.y), f.z);
}
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    vec3 p = world_position * noise_scale;
    float broad = noise3(p * 0.72);
    float grain = noise3(p * 8.0);
    float micro = noise3(p * 23.0);
    float height_detail = (grain - 0.5) * 0.65 + (micro - 0.5) * 0.22;
    float variation = (broad - 0.5) * 0.30 + (grain - 0.5) * detail_strength * 0.28;
    vec3 color = base_color.rgb * (1.0 + variation);
    if (snow_layer > 0.5) {
        float frost = smoothstep(0.70, 0.94, micro);
        float wind_ripple = 0.96 + 0.04 * sin(world_position.x * 3.1 + broad * 5.0);
        color *= wind_ripple * (0.93 + broad * 0.13);
        color = mix(color, color * vec3(0.72,0.83,0.92), frost * 0.22);
        ROUGHNESS = clamp(roughness_value + (grain - 0.5) * 0.12, 0.62, 1.0);
    } else {
        float wear = smoothstep(0.78, 0.98, micro);
        color *= 1.0 - wear * 0.12;
        ROUGHNESS = clamp(roughness_value + (grain - 0.5) * 0.20, 0.08, 1.0);
    }
    float bump = bump_strength * (0.35 + detail_strength);
    NORMAL = normalize(NORMAL + vec3(-dFdx(height_detail), -dFdy(height_detail), 0.0) * bump * 18.0);
    ALBEDO = color;
    METALLIC = clamp(metallic_value + (broad - 0.5) * 0.08 * metallic_value, 0.0, 1.0);
    SPECULAR = mix(0.22, 0.68, metallic_value);
}
