// Sea surface for coastal districts: long waves with glints, a surf line at
// the district's shore, shallows, an optional rear strand and distance haze.
import garnet.mesh3d;

struct CoastParameters {
    // Animation time in seconds.
    [Label("Time")] float time;
    // District index: 0 and 1 place the shore at different depths (1 also
    // draws the rear strand) and 4 uses the Needle Rise shoreline.
    [Range(0, 7)] [Label("Place")] float place;
};

[[vk::binding(9, 0)]] ConstantBuffer<CoastParameters> parameters;

[shader("fragment")]
float4 coastFragment(Varyings input) : SV_Target {
    float2 p = input.worldPosition.xz;
    float t = parameters.time;
    float place = parameters.place;
    float longwave = sin(p.y * 2.4 + 0.77 * sin(p.x * 0.81 + t * 0.34) - t * 0.72);
    float grain = sin(p.x * 8.2 + p.y * 9.5 + 2.9 * sin(p.y * 4.2 - t * 0.46));
    float glint = smoothstep(0.88, 1.0, longwave) * smoothstep(0.54, 0.98, grain);
    float shore = 5.1 + 0.4 * sin(p.x * 0.41) + (place < 0.5 ? 0.86 : 1.64);
    if (place == 4.0) {
        shore = 5.33 + 0.68 * sin(p.x * 0.38) + 0.19 * sin(p.x * 0.94 + 0.4) + (0.49 + 0.14 * cos(p.x * 0.37)) / 1.16;
    }
    float surf = exp(-abs(p.y - shore - 0.09 * cos(p.x * 1.71) - 0.11 * sin(t * 1.45)) * 6.0);
    float3 base = lerp(float3(0.018, 0.095, 0.123), float3(0.055, 0.28, 0.28), 0.48 + 0.20 * longwave + 0.16 * grain);
    float shallows = exp(-max(0.0, p.y - shore) * 1.43) * smoothstep(2.0, 4.6, p.y);
    base = lerp(base, float3(0.19, 0.28, 0.22), shallows * 0.71);
    float rearBank = -(4.9 + 1.3 * sin(p.x * 0.37) + 3.08);
    float strand = exp(-abs(p.y - rearBank - 0.15 * sin(t + 1.4 * p.x)) * 1.9);
    if (place == 1.0) {
        base = lerp(base, float3(0.20, 0.22, 0.17), strand * 0.71);
        surf = max(surf, strand * smoothstep(0.25, 0.95, grain) * 0.43);
    }
    float haze = smoothstep(5.5, 34.0, -p.y);
    float3 far = place < 0.5 ? float3(0.624, 0.746, 0.723) : float3(0.655, 0.819, 0.812);
    return float4(lerp(base + float3(0.19, 0.27, 0.22) * glint + float3(0.28, 0.35, 0.30) * surf, far, haze), 1.0);
}
