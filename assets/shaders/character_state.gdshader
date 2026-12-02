shader_type canvas_item;
uniform float frost : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform float casting : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec4 pixel = COLOR;
    // One source-pixel warm rim against dark shelves, dark rim on lit floors.
    // Sample within the current sprite cell, so atlas neighbours cannot bleed.
    vec2 step_uv = TEXTURE_PIXEL_SIZE;
    vec2 frame_size = vec2(36.0, 38.0) * step_uv;
    vec2 cell_start = floor(UV / frame_size) * frame_size;
    vec2 lo = cell_start + step_uv * 0.5;
    vec2 hi = cell_start + frame_size - step_uv * 0.5;
    float around = max(max(texture(TEXTURE,clamp(UV+vec2(step_uv.x,0.0),lo,hi)).a,
                           texture(TEXTURE,clamp(UV-vec2(step_uv.x,0.0),lo,hi)).a),
                       max(texture(TEXTURE,clamp(UV+vec2(0.0,step_uv.y),lo,hi)).a,
                           texture(TEXTURE,clamp(UV-vec2(0.0,step_uv.y),lo,hi)).a));
    if (pixel.a < 0.1 && around > 0.1) {
        pixel = vec4(0.23,0.16,0.22,0.95);
    }
    float facets = step(0.77, fract((floor(UV.x * 36.0) + floor(UV.y * 38.0)) / 9.0));
    pixel.rgb = mix(pixel.rgb, vec3(0.58, 0.79, 0.88), frost * (0.38 + facets * 0.3));
    pixel.rgb = mix(pixel.rgb, vec3(0.94, 0.67, 0.62), hurt * 0.55);
    pixel.rgb += vec3(0.11, 0.07, 0.16) * casting * 0.35;
    COLOR = pixel;
}
