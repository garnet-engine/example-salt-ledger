cbuffer SkyParameters_std140 : register(b9, space0)
{
    float3 parameters_sky : packoffset(c0);
};


static float3 input_worldPosition;
static float4 entryPointParam_skyFragment;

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
    float4 entryPointParam_skyFragment : SV_Target0;
};

void frag_main()
{
    float _11 = smoothstep(-2.0f, 26.0f, input_worldPosition.y);
    float2 q = input_worldPosition.xy * float2(0.03599999845027923583984375f, 0.189999997615814208984375f);
    float2 _124 = floor(q);
    float2 _125 = frac(q);
    float2 _130 = (_125 * _125) * (3.0f.xx - (_125 * 2.0f));
    float _134 = _130.x;
    float2 _88 = q * 2.1099998950958251953125f;
    float2 _170 = floor(_88);
    float2 _171 = frac(_88);
    float2 _176 = (_171 * _171) * (3.0f.xx - (_171 * 2.0f));
    float _180 = _176.x;
    float2 _94 = q * 4.070000171661376953125f;
    float2 _216 = floor(_94);
    float2 _217 = frac(_94);
    float2 _222 = (_217 * _217) * (3.0f.xx - (_217 * 2.0f));
    float _226 = _222.x;
    float _100 = smoothstep(0.430000007152557373046875f, 0.75f, ((0.560000002384185791015625f * lerp(lerp(frac(sin(dot(_124, float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), frac(sin(dot(_124 + float2(1.0f, 0.0f), float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), _134), lerp(frac(sin(dot(_124 + float2(0.0f, 1.0f), float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), frac(sin(dot(_124 + 1.0f.xx, float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), _134), _130.y)) + (0.2800000011920928955078125f * lerp(lerp(frac(sin(dot(_170, float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), frac(sin(dot(_170 + float2(1.0f, 0.0f), float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), _180), lerp(frac(sin(dot(_170 + float2(0.0f, 1.0f), float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), frac(sin(dot(_170 + 1.0f.xx, float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), _180), _176.y))) + (0.1599999964237213134765625f * lerp(lerp(frac(sin(dot(_216, float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), frac(sin(dot(_216 + float2(1.0f, 0.0f), float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), _226), lerp(frac(sin(dot(_216 + float2(0.0f, 1.0f), float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), frac(sin(dot(_216 + 1.0f.xx, float2(39.369998931884765625f, 89.12000274658203125f))) * 1731.9410400390625f), _226), _222.y)));
    entryPointParam_skyFragment = float4(lerp(lerp(parameters_sky * 1.12000000476837158203125f, parameters_sky * float3(0.439999997615814208984375f, 0.64999997615814208984375f, 0.819999992847442626953125f), _11.xxx), float3(0.910000026226043701171875f, 0.839999973773956298828125f, 0.730000019073486328125f), ((_100 * smoothstep(0.02999999932944774627685546875f, 0.5299999713897705078125f, _11)) * 0.5099999904632568359375f).xxx), 1.0f);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    input_worldPosition = stage_input.input_worldPosition;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.entryPointParam_skyFragment = entryPointParam_skyFragment;
    return stage_output;
}
