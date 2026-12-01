// Woodland brook ribbon: banks fade in across the strip's width and at its
// ends, with moving ripples and sparkles. Outputs premultiplied alpha.
import garnet.mesh3d;

struct BrookParameters {
    // Animation time in seconds.
    [Label("Time")] float time;
};

[[vk::binding(9, 0)]] ConstantBuffer<BrookParameters> parameters;

[shader("fragment")]
float4 brookFragment(Varyings input) : SV_Target {
    float3 worldPosition = input.worldPosition;
    float2 texcoord = input.texcoord;
    float t = parameters.time;
    float bend = 0.05 * sin(worldPosition.x * 6.3 + t * 0.2);
    float bank = smoothstep(0.0, 0.26, min(texcoord.x, 1.0 - texcoord.x) + bend);
    float endFade = smoothstep(0.0, 0.10, min(texcoord.y, 1.0 - texcoord.y));
    float ripple = sin(worldPosition.z * 27.0 + worldPosition.x * 7.9 - t * 2.1 + sin(worldPosition.x * 8.0));
    float spark = smoothstep(0.86, 1.0, ripple) * (0.5 + 0.5 * sin(worldPosition.x * 17.0 + t));
    float3 water = lerp(float3(0.085, 0.070, 0.035), float3(0.050, 0.142, 0.121), bank);
    water += float3(0.17, 0.20, 0.14) * spark * 0.54;
    float alpha = bank * endFade * 0.82;
    return float4(water * alpha, alpha);
}
