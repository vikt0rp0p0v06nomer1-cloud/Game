shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.72, 0.82, 0.88, 1.0);
uniform float noise_scale = 1.7;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.88;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float snow_layer : hint_range(0.0, 1.0) = 0.0;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.35;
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
    float n000 = hash31(i);
    float n100 = hash31(i + vec3(1.0,0.0,0.0));
    float n010 = hash31(i + vec3(0.0,1.0,0.0));
    float n110 = hash31(i + vec3(1.0,1.0,0.0));
    float n001 = hash31(i + vec3(0.0,0.0,1.0));
    float n101 = hash31(i + vec3(1.0,0.0,1.0));
    float n011 = hash31(i + vec3(0.0,1.0,1.0));
    float n111 = hash31(i + vec3(1.0,1.0,1.0));
    return mix(mix(mix(n000,n100,f.x),mix(n010,n110,f.x),f.y),
               mix(mix(n001,n101,f.x),mix(n011,n111,f.x),f.y),f.z);
}
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float broad = noise3(world_position * noise_scale);
    float fine = noise3(world_position * noise_scale * 7.0);
    float grain = noise3(world_position * noise_scale * 28.0);
    float variation = (broad - 0.5) * 0.22 + (fine - 0.5) * detail_strength * 0.22;
    vec3 color = base_color.rgb * (1.0 + variation);
    if (snow_layer > 0.5) {
        float fleck = smoothstep(0.72, 0.94, grain);
        color *= 0.94 + broad * 0.12;
        color = mix(color, color * vec3(0.74,0.82,0.88), fleck * 0.16);
        ROUGHNESS = clamp(roughness_value + (fine - 0.5) * 0.12, 0.55, 1.0);
    } else {
        ROUGHNESS = clamp(roughness_value + (fine - 0.5) * 0.16, 0.08, 1.0);
    }
    ALBEDO = color;
    METALLIC = metallic_value;
    SPECULAR = mix(0.22, 0.62, metallic_value);
}
