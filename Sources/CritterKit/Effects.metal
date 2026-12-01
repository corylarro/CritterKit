#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Noise for ragged, organic fronts
static float ck_hash(float2 p) { return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }
static float ck_noise(float2 p) {
    float2 i = floor(p), f = fract(p);
    float a = ck_hash(i), b = ck_hash(i + float2(1, 0)), c = ck_hash(i + float2(0, 1)), d = ck_hash(i + float2(1, 1));
    float2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
static float ck_fbm(float2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) { v += a * ck_noise(p); p *= 2.03; a *= 0.5; }
    return v;
}

/// Burns a view away from `origin`. progress 0 = untouched, 1 = gone.
[[ stitchable ]] half4 critterBurn(float2 pos, SwiftUI::Layer layer, float2 size, float2 origin,
                                   float progress, float time, half4 hot, half4 deep, float charAmt) {
    half4 c = layer.sample(pos);
    float d = distance(pos, origin) / length(size);
    float n = ck_fbm(pos / 34.0 + float2(0.0, time * 0.25));
    float when = d * 0.78 + n * 0.42;
    float edge = progress * 1.45 - when;
    const float band = 0.11;
    if (edge > band) return half4(0.0);
    if (edge > 0.0) {
        float k = edge / band;
        half3 fire = mix(hot.rgb, deep.rgb, half(k));
        half a = max(c.a, half(0.85)) * half(1.0 - k * k);
        return half4(fire * a, a);
    }
    float charZone = smoothstep(-0.07, 0.0, edge) * charAmt;
    half3 col = mix(c.rgb, half3(0.07, 0.045, 0.035) * c.a, half(charZone * 0.9));
    col += hot.rgb * half(smoothstep(-0.025, 0.0, edge)) * c.a * 0.7h;
    return half4(col, c.a);
}

/// A bright gleam sweeping diagonally across the view, only where the view is drawn.
[[ stitchable ]] half4 critterShine(float2 pos, SwiftUI::Layer layer, float2 size, float progress) {
    half4 c = layer.sample(pos);
    float2 uv = pos / size;
    float lane = (uv.x * 0.75 + uv.y * 0.45);
    float center = progress * 1.9 - 0.45;
    float band = exp(-pow((lane - center) * 9.0, 2.0)) + 0.35 * exp(-pow((lane - center + 0.16) * 18.0, 2.0));
    c.rgb += half3(1.0, 0.97, 0.85) * half(band * 0.75) * c.a;
    return c;
}

/// Frost creeping over the view from `origin`: icy tint, feathery crystals, a bright frozen edge.
/// progress 0 = clear, 1 = frozen solid. cracks 0…1 draws fracture lines once frozen.
[[ stitchable ]] half4 critterFreeze(float2 pos, SwiftUI::Layer layer, float2 size, float2 origin,
                                     float progress, float cracks) {
    half4 c = layer.sample(pos);
    if (c.a < 0.01h) return c;
    float d = distance(pos, origin) / length(size);
    float n = ck_fbm(pos / 22.0);
    float when = d * 0.8 + n * 0.35;
    float frozen = smoothstep(when - 0.05, when + 0.02, progress * 1.25);
    // crystalline texture: sharp ridges from folded noise
    float crystal = 1.0 - abs(ck_fbm(pos / 9.0) * 2.0 - 1.0);
    crystal = pow(crystal, 6.0);
    half3 ice = half3(0.82, 0.93, 1.0);
    half3 col = mix(c.rgb, (c.rgb * 0.45h + ice * 0.55h) * c.a, half(frozen * 0.85));
    col += half3(0.9, 0.97, 1.0) * half(crystal * frozen * 0.55) * c.a;
    // bright rim at the frost front
    float rim = smoothstep(0.06, 0.0, abs(progress * 1.25 - when)) * (1.0 - step(0.999, progress));
    col += half3(0.85, 0.95, 1.0) * half(rim * 0.8) * c.a;
    // cracks: thin dark-and-bright lines along noise ridges
    if (cracks > 0.0) {
        float r = abs(ck_fbm(pos / 46.0 + 3.7) - 0.5);
        float line = smoothstep(0.018 * cracks, 0.0, r) * step(d, cracks * 1.2);
        col = mix(col, half3(1.0, 1.0, 1.0) * c.a, half(line * 0.85));
    }
    return half4(col, c.a);
}
