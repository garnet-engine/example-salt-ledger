#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct BrookParameters_std140
{
    float time;
};

struct brookFragment_out
{
    float4 entryPointParam_brookFragment [[color(0)]];
};

struct brookFragment_in
{
    float3 input_worldPosition [[user(locn0)]];
    float2 input_texcoord [[user(locn2)]];
};

fragment brookFragment_out brookFragment(brookFragment_in in [[stage_in]], constant BrookParameters_std140& parameters [[buffer(9)]])
{
    brookFragment_out out = {};
    float _37 = smoothstep(0.0, 0.2599999904632568359375, precise::min(in.input_texcoord.x, 1.0 - in.input_texcoord.x) + (0.0500000007450580596923828125 * sin((in.input_worldPosition.x * 6.30000019073486328125) + (parameters.time * 0.20000000298023223876953125))));
    float alpha = (_37 * smoothstep(0.0, 0.100000001490116119384765625, precise::min(in.input_texcoord.y, 1.0 - in.input_texcoord.y))) * 0.819999992847442626953125;
    out.entryPointParam_brookFragment = float4((mix(float3(0.085000000894069671630859375, 0.070000000298023223876953125, 0.0350000001490116119384765625), float3(0.0500000007450580596923828125, 0.14200000464916229248046875, 0.120999999344348907470703125), float3(_37)) + ((float3(0.17000000178813934326171875, 0.20000000298023223876953125, 0.14000000059604644775390625) * (smoothstep(0.86000001430511474609375, 1.0, sin((((in.input_worldPosition.z * 27.0) + (in.input_worldPosition.x * 7.900000095367431640625)) - (parameters.time * 2.099999904632568359375)) + sin(in.input_worldPosition.x * 8.0))) * (0.5 + (0.5 * sin((in.input_worldPosition.x * 17.0) + parameters.time))))) * 0.540000021457672119140625)) * alpha, alpha);
    return out;
}

