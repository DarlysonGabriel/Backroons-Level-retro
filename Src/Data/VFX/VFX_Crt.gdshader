shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

group_uniforms Pixelizacao;
uniform vec2 screen_resolution = vec2(1920.0, 1080.0);
uniform float pixel_size : hint_range(1.0, 20.0) = 4.0;
uniform float color_levels : hint_range(2.0, 32.0) = 12.0;

group_uniforms Imagem;
uniform float gamma : hint_range(0.5, 2.0) = 1.0;
uniform float contrast : hint_range(0.5, 2.0) = 1.0;
uniform float glow_strength : hint_range(0.0, 0.2) = 0.04;

group_uniforms CRT.Tela;
uniform float curvature : hint_range(0.0, 0.20) = 0.025;
uniform float vignette_strength : hint_range(0.0, 2.0) = 0.55;
uniform float distortion_strength : hint_range(0.0, 0.02) = 0.0005;

group_uniforms CRT.Scanlines;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.20;
uniform float scanline_density : hint_range(100.0, 12000.0) = 8000.0;

group_uniforms CRT.Sinal;
uniform float chromatic_aberration : hint_range(0.0, 0.02) = 0.002;
uniform float noise_strength : hint_range(0.0, 0.1) = 0.008;
uniform float flicker_strength : hint_range(0.0, 0.1) = 0.008;

const float DISTORTION_FREQUENCY = 12.0;
const float DISTORTION_SPEED = 0.8;
const float GLOW_OFFSET = 0.0015;
const float FLICKER_SPEED = 45.0;
const float INTERFERENCE_FREQUENCY = 250.0;
const float INTERFERENCE_SPEED = 5.0;
const float INTERFERENCE_STRENGTH = 0.015;
const float VIGNETTE_POWER = 0.35;
const float EDGE_FADE = 0.025;


vec2 crt_curve(vec2 uv)
{
    vec2 centered = uv * 2.0 - 1.0;

    float bend_x = abs(centered.y) * curvature;
    centered.x *= 1.0 + bend_x * bend_x;

    float bend_y = abs(centered.x) * curvature;
    centered.y *= 1.0 + bend_y * bend_y;

    return (centered + 1.0) * 0.5;
}


vec2 snap_to_grid(vec2 uv, vec2 grid)
{
    return floor(uv * grid) / grid;
}


vec3 sample_scene(vec2 uv, vec2 pixel_uv, vec2 grid)
{
    vec3 center = textureLod(screen_texture, pixel_uv, 0.0).rgb;

    if (chromatic_aberration <= 0.0)
    {
        return center;
    }

    vec2 shift = vec2(chromatic_aberration, 0.0);
    float red = textureLod(screen_texture, snap_to_grid(uv + shift, grid), 0.0).r;
    float blue = textureLod(screen_texture, snap_to_grid(uv - shift, grid), 0.0).b;

    return vec3(red, center.g, blue);
}


vec3 sample_glow(vec2 uv, vec2 grid)
{
    vec2 shift = vec2(GLOW_OFFSET, 0.0);
    vec3 right = textureLod(screen_texture, snap_to_grid(uv + shift, grid), 0.0).rgb;
    vec3 left = textureLod(screen_texture, snap_to_grid(uv - shift, grid), 0.0).rgb;

    return (right + left) * 0.5;
}


float random_noise(vec2 uv)
{
    return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}


float scanline_factor(float y)
{
    float wave = sin(y * scanline_density) * 0.5 + 0.5;
    return mix(1.0 - scanline_strength, 1.0, wave);
}


float interference_amount(float y)
{
    return smoothstep(0.8, 1.0, sin(y * INTERFERENCE_FREQUENCY + TIME * INTERFERENCE_SPEED));
}


float vignette_factor(vec2 uv)
{
    vec2 edge = uv * (1.0 - uv);
    float amount = pow(clamp(edge.x * edge.y * 16.0, 0.0, 1.0), VIGNETTE_POWER);

    return mix(1.0, amount, vignette_strength);
}


float edge_factor(vec2 uv)
{
    vec2 fade_in = smoothstep(0.0, EDGE_FADE, uv);
    vec2 fade_out = 1.0 - smoothstep(1.0 - EDGE_FADE, 1.0, uv);

    return fade_in.x * fade_in.y * fade_out.x * fade_out.y;
}


vec3 render_crt(vec2 uv)
{
    vec2 grid = screen_resolution / pixel_size;
    vec2 pixel_uv = snap_to_grid(uv, grid);

    vec3 color = sample_scene(uv, pixel_uv, grid);

    if (abs(gamma - 1.0) > 0.0001)
    {
        color = pow(max(color, vec3(0.0)), vec3(gamma));
    }

    color = floor(color * color_levels) / color_levels;
    color = (color - 0.5) * contrast + 0.5;

    color *= scanline_factor(uv.y);
    color *= 1.0 + sin(TIME * FLICKER_SPEED) * flicker_strength;

    if (noise_strength > 0.0)
    {
        float grain = random_noise(pixel_uv * screen_resolution + vec2(TIME));
        color += (grain * 2.0 - 1.0) * noise_strength;
    }

    color *= 1.0 - interference_amount(uv.y) * INTERFERENCE_STRENGTH;

    if (glow_strength > 0.0)
    {
        color += sample_glow(uv, grid) * glow_strength;
    }

    return color * vignette_factor(uv) * edge_factor(uv);
}


void fragment()
{
    vec2 uv = crt_curve(SCREEN_UV);
    uv.x += sin(uv.y * DISTORTION_FREQUENCY + TIME * DISTORTION_SPEED) * distortion_strength;

    bool inside_screen = all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)));
    vec3 color = vec3(0.0);

    if (inside_screen)
    {
        color = render_crt(uv);
    }

    COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}