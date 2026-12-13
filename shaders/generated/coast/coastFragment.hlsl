cbuffer CoastParameters_std140 : register(b9, space0)
{
    float parameters_time : packoffset(c0);
    float parameters_place : packoffset(c0.y);
};


static float3 input_worldPosition;
static float4 entryPointParam_coastFragment;

struct SPIRV_Cross_Input
{
    float3 input_worldPosition : TEXCOORD0;
    float3 garnet_link1 : TEXCOORD1;
    float2 garnet_link2 : TEXCOORD2;
    float4 garnet_link3 : TEXCOORD3;
    float3 garnet_link4 : TEXCOORD4;
    float2 garnet_link5 : TEXCOORD5;
    float2 garnet_link6 : TEXCOORD6;
    float2 garnet_link7 : TEXCOORD7;
    float4 garnet_link8 : TEXCOORD8;
    float4 garnet_link9 : TEXCOORD9;
    float4 garnet_link10 : TEXCOORD10;
    float4 garnet_link_position : SV_Position;
};

struct SPIRV_Cross_Output
{
    float4 entryPointParam_coastFragment : SV_Target0;
};

void frag_main()
{
    float _58 = sin(((input_worldPosition.z * 2.400000095367431640625f) + (0.769999980926513671875f * sin((input_worldPosition.x * 0.810000002384185791015625f) + (parameters_time * 0.3400000035762786865234375f)))) - (parameters_time * 0.7200000286102294921875f));
    float _73 = sin(((input_worldPosition.x * 8.19999980926513671875f) + (input_worldPosition.z * 9.5f)) + (2.900000095367431640625f * sin((input_worldPosition.z * 4.19999980926513671875f) - (parameters_time * 0.4600000083446502685546875f))));
    bool _89 = parameters_place < 0.5f;
    float shore;
    if (_89)
    {
        shore = 0.86000001430511474609375f;
    }
    else
    {
        shore = 1.63999998569488525390625f;
    }
    float _98 = shore;
    if (parameters_place == 4.0f)
    {
        shore = ((5.3299999237060546875f + (0.680000007152557373046875f * sin(input_worldPosition.x * 0.37999999523162841796875f))) + (0.189999997615814208984375f * sin((input_worldPosition.x * 0.939999997615814208984375f) + 0.4000000059604644775390625f))) + ((0.4900000095367431640625f + (0.14000000059604644775390625f * cos(input_worldPosition.x * 0.37000000476837158203125f))) * 0.86206901073455810546875f);
    }
    else
    {
        shore = (5.099999904632568359375f + (0.4000000059604644775390625f * sin(input_worldPosition.x * 0.4099999964237213134765625f))) + _98;
    }
    float _132 = input_worldPosition.z - shore;
    float _149 = exp(abs((_132 - (0.0900000035762786865234375f * cos(input_worldPosition.x * 1.71000003814697265625f))) - (0.10999999940395355224609375f * sin(parameters_time * 1.4500000476837158203125f))) * (-6.0f));
    float3 _179 = lerp(lerp(float3(0.017999999225139617919921875f, 0.0949999988079071044921875f, 0.123000003397464752197265625f), float3(0.054999999701976776123046875f, 0.2800000011920928955078125f, 0.2800000011920928955078125f), ((0.4799999892711639404296875f + (0.20000000298023223876953125f * _58)) + (0.1599999964237213134765625f * _73)).xxx), float3(0.189999997615814208984375f, 0.2800000011920928955078125f, 0.2199999988079071044921875f), ((exp(max(0.0f, _132) * (-1.42999994754791259765625f)) * smoothstep(2.0f, 4.599999904632568359375f, input_worldPosition.z)) * 0.709999978542327880859375f).xxx);
    float _203 = exp(abs((input_worldPosition.z - ((-7.980000019073486328125f) - (1.2999999523162841796875f * sin(input_worldPosition.x * 0.37000000476837158203125f)))) - (0.1500000059604644775390625f * sin(parameters_time + (1.39999997615814208984375f * input_worldPosition.x)))) * (-1.89999997615814208984375f));
    float surf;
    float3 base;
    if (parameters_place == 1.0f)
    {
        base = lerp(_179, float3(0.20000000298023223876953125f, 0.2199999988079071044921875f, 0.17000000178813934326171875f), (_203 * 0.709999978542327880859375f).xxx);
        surf = max(_149, (_203 * smoothstep(0.25f, 0.949999988079071044921875f, _73)) * 0.430000007152557373046875f);
    }
    else
    {
        base = _179;
        surf = _149;
    }
    float3 far;
    if (_89)
    {
        far = float3(0.624000012874603271484375f, 0.745999991893768310546875f, 0.722999989986419677734375f);
    }
    else
    {
        far = float3(0.6549999713897705078125f, 0.8190000057220458984375f, 0.811999976634979248046875f);
    }
    entryPointParam_coastFragment = float4(lerp((base + (float3(0.189999997615814208984375f, 0.2700000107288360595703125f, 0.2199999988079071044921875f) * (smoothstep(0.87999999523162841796875f, 1.0f, _58) * smoothstep(0.540000021457672119140625f, 0.980000019073486328125f, _73)))) + (float3(0.2800000011920928955078125f, 0.3499999940395355224609375f, 0.300000011920928955078125f) * surf), far, smoothstep(5.5f, 34.0f, -input_worldPosition.z).xxx), 1.0f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    input_worldPosition = stage_input.input_worldPosition;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.entryPointParam_coastFragment = entryPointParam_coastFragment;
    return stage_output;
}
