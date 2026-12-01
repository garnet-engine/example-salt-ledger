// Backdrop sky for exterior districts: a vertical gradient from the
// district's sky colour with drifting value-noise mist banks.
import garnet.mesh3d;

struct SkyParameters {
    // The district's clear colour; the gradient brightens it near the
    // horizon and cools it overhead.
    [Color] [Label("Sky")] float3 sky;
};

[[vk::binding(9, 0)]] ConstantBuffer<SkyParameters> parameters;

float lattice(float2 p) {
    return frac(sin(dot(p, float2(39.37, 89.12))) * 1731.941);
}

float field(float2 p) {
    float2 i = floor(p), f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(lattice(i), lattice(i + float2(1, 0)), f.x),
                lerp(lattice(i + float2(0, 1)), lattice(i + float2(1)), f.x), f.y);
}

[shader("fragment")]
float4 skyFragment(Varyings input) : SV_Target {
    float3 worldPosition = input.worldPosition;
    float h = smoothstep(-2.0, 26.0, worldPosition.y);
    float3 base = lerp(parameters.sky * 1.12, parameters.sky * float3(0.44, 0.65, 0.82), h);
    float2 q = worldPosition.xy * float2(0.036, 0.19);
    float mist = 0.56 * field(q) + 0.28 * field(q * 2.11) + 0.16 * field(q * 4.07);
    float bank = smoothstep(0.43, 0.75, mist) * smoothstep(0.03, 0.53, h);
    return float4(lerp(base, float3(0.91, 0.84, 0.73), bank * 0.51), 1.0);
}
