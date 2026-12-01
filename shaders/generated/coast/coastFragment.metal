#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct CoastParameters_std140
{
    float time;
    float place;
};

struct coastFragment_out
{
    float4 entryPointParam_coastFragment [[color(0)]];
};

struct coastFragment_in
{
    float3 input_worldPosition [[user(locn0)]];
};

fragment coastFragment_out coastFragment(coastFragment_in in [[stage_in]], constant CoastParameters_std140& parameters [[buffer(9)]])
{
    coastFragment_out out = {};
    float _58 = sin(((in.input_worldPosition.z * 2.400000095367431640625) + (0.769999980926513671875 * sin((in.input_worldPosition.x * 0.810000002384185791015625) + (parameters.time * 0.3400000035762786865234375)))) - (parameters.time * 0.7200000286102294921875));
    float _73 = sin(((in.input_worldPosition.x * 8.19999980926513671875) + (in.input_worldPosition.z * 9.5)) + (2.900000095367431640625 * sin((in.input_worldPosition.z * 4.19999980926513671875) - (parameters.time * 0.4600000083446502685546875))));
    bool _89 = parameters.place < 0.5;
    float shore;
    if (_89)
    {
        shore = 0.86000001430511474609375;
    }
    else
    {
        shore = 1.63999998569488525390625;
    }
    float _98 = shore;
    if (parameters.place == 4.0)
    {
        shore = ((5.3299999237060546875 + (0.680000007152557373046875 * sin(in.input_worldPosition.x * 0.37999999523162841796875))) + (0.189999997615814208984375 * sin((in.input_worldPosition.x * 0.939999997615814208984375) + 0.4000000059604644775390625))) + ((0.4900000095367431640625 + (0.14000000059604644775390625 * cos(in.input_worldPosition.x * 0.37000000476837158203125))) * 0.86206901073455810546875);
    }
    else
    {
        shore = (5.099999904632568359375 + (0.4000000059604644775390625 * sin(in.input_worldPosition.x * 0.4099999964237213134765625))) + _98;
    }
    float _132 = in.input_worldPosition.z - shore;
    float _149 = exp(abs((_132 - (0.0900000035762786865234375 * cos(in.input_worldPosition.x * 1.71000003814697265625))) - (0.10999999940395355224609375 * sin(parameters.time * 1.4500000476837158203125))) * (-6.0));
    float3 _179 = mix(mix(float3(0.017999999225139617919921875, 0.0949999988079071044921875, 0.123000003397464752197265625), float3(0.054999999701976776123046875, 0.2800000011920928955078125, 0.2800000011920928955078125), float3((0.4799999892711639404296875 + (0.20000000298023223876953125 * _58)) + (0.1599999964237213134765625 * _73))), float3(0.189999997615814208984375, 0.2800000011920928955078125, 0.2199999988079071044921875), float3((exp(precise::max(0.0, _132) * (-1.42999994754791259765625)) * smoothstep(2.0, 4.599999904632568359375, in.input_worldPosition.z)) * 0.709999978542327880859375));
    float _203 = exp(abs((in.input_worldPosition.z - ((-7.980000019073486328125) - (1.2999999523162841796875 * sin(in.input_worldPosition.x * 0.37000000476837158203125)))) - (0.1500000059604644775390625 * sin(parameters.time + (1.39999997615814208984375 * in.input_worldPosition.x)))) * (-1.89999997615814208984375));
    float surf;
    float3 base;
    if (parameters.place == 1.0)
    {
        base = mix(_179, float3(0.20000000298023223876953125, 0.2199999988079071044921875, 0.17000000178813934326171875), float3(_203 * 0.709999978542327880859375));
        surf = precise::max(_149, (_203 * smoothstep(0.25, 0.949999988079071044921875, _73)) * 0.430000007152557373046875);
    }
    else
    {
        base = _179;
        surf = _149;
    }
    float3 far;
    if (_89)
    {
        far = float3(0.624000012874603271484375, 0.745999991893768310546875, 0.722999989986419677734375);
    }
    else
    {
        far = float3(0.6549999713897705078125, 0.8190000057220458984375, 0.811999976634979248046875);
    }
    out.entryPointParam_coastFragment = float4(mix((base + (float3(0.189999997615814208984375, 0.2700000107288360595703125, 0.2199999988079071044921875) * (smoothstep(0.87999999523162841796875, 1.0, _58) * smoothstep(0.540000021457672119140625, 0.980000019073486328125, _73)))) + (float3(0.2800000011920928955078125, 0.3499999940395355224609375, 0.300000011920928955078125) * surf), far, float3(smoothstep(5.5, 34.0, -in.input_worldPosition.z))), 1.0);
    return out;
}

