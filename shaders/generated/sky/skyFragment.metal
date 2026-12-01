#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SkyParameters_std140
{
    float3 sky;
};

struct skyFragment_out
{
    float4 entryPointParam_skyFragment [[color(0)]];
};

struct skyFragment_in
{
    float3 input_worldPosition [[user(locn0)]];
};

fragment skyFragment_out skyFragment(skyFragment_in in [[stage_in]], constant SkyParameters_std140& parameters [[buffer(9)]])
{
    skyFragment_out out = {};
    float _11 = smoothstep(-2.0, 26.0, in.input_worldPosition.y);
    float2 q = in.input_worldPosition.xy * float2(0.03599999845027923583984375, 0.189999997615814208984375);
    float2 _124 = floor(q);
    float2 _125 = fract(q);
    float2 _130 = (_125 * _125) * (float2(3.0) - (_125 * 2.0));
    float _134 = _130.x;
    float2 _88 = q * 2.1099998950958251953125;
    float2 _170 = floor(_88);
    float2 _171 = fract(_88);
    float2 _176 = (_171 * _171) * (float2(3.0) - (_171 * 2.0));
    float _180 = _176.x;
    float2 _94 = q * 4.070000171661376953125;
    float2 _216 = floor(_94);
    float2 _217 = fract(_94);
    float2 _222 = (_217 * _217) * (float2(3.0) - (_217 * 2.0));
    float _226 = _222.x;
    float _100 = smoothstep(0.430000007152557373046875, 0.75, ((0.560000002384185791015625 * mix(mix(fract(sin(dot(_124, float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), fract(sin(dot(_124 + float2(1.0, 0.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), _134), mix(fract(sin(dot(_124 + float2(0.0, 1.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), fract(sin(dot(_124 + float2(1.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), _134), _130.y)) + (0.2800000011920928955078125 * mix(mix(fract(sin(dot(_170, float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), fract(sin(dot(_170 + float2(1.0, 0.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), _180), mix(fract(sin(dot(_170 + float2(0.0, 1.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), fract(sin(dot(_170 + float2(1.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), _180), _176.y))) + (0.1599999964237213134765625 * mix(mix(fract(sin(dot(_216, float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), fract(sin(dot(_216 + float2(1.0, 0.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), _226), mix(fract(sin(dot(_216 + float2(0.0, 1.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), fract(sin(dot(_216 + float2(1.0), float2(39.369998931884765625, 89.12000274658203125))) * 1731.9410400390625), _226), _222.y)));
    out.entryPointParam_skyFragment = float4(mix(mix(parameters.sky * 1.12000000476837158203125, parameters.sky * float3(0.439999997615814208984375, 0.64999997615814208984375, 0.819999992847442626953125), float3(_11)), float3(0.910000026226043701171875, 0.839999973773956298828125, 0.730000019073486328125), float3((_100 * smoothstep(0.02999999932944774627685546875, 0.5299999713897705078125, _11)) * 0.5099999904632568359375)), 1.0);
    return out;
}

