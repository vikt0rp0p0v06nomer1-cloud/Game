shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float grade_strength : hint_range(0.0, 1.0) = 0.65;
uniform float grain_strength : hint_range(0.0, 0.04) = 0.012;

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 centered = uv * 2.0 - 1.0;
    float radius2 = dot(centered * vec2(0.88, 1.0), centered * vec2(0.88, 1.0));
    float vignette = smoothstep(1.48, 0.30, radius2);
    vec3 source = texture(screen_texture, uv).rgb;
    vec3 cold_grade = source * vec3(0.965, 1.005, 1.045);
    cold_grade = (cold_grade - 0.5) * 1.055 + 0.5;
    cold_grade = mix(cold_grade, vec3(dot(cold_grade, vec3(0.299,0.587,0.114))), 0.055);
    float grain = (hash12(uv * vec2(1280.0,720.0) + TIME * 37.0) - 0.5) * grain_strength;
    vec3 graded = mix(source, cold_grade, grade_strength);
    graded *= mix(0.82, 1.0, vignette);
    graded += grain;
    COLOR = vec4(graded, 1.0);
}