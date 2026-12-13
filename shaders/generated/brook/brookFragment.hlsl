cbuffer BrookParameters_std140 : register(b9, space0)
{
    float parameters_time : packoffset(c0);
};


static float3 input_worldPosition;
static float2 input_texcoord;
static float4 entryPointParam_brookFragment;

struct SPIRV_Cross_Input
{
    float3 input_worldPosition : TEXCOORD0;
    float3 garnet_link1 : TEXCOORD1;
    float2 input_texcoord : TEXCOORD2;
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
    float4 entryPointParam_brookFragment : SV_Target0;
};

void frag_main()
{
    float _37 = smoothstep(0.0f, 0.2599999904632568359375f, min(input_texcoord.x, 1.0f - input_texcoord.x) + (0.0500000007450580596923828125f * sin((input_worldPosition.x * 6.30000019073486328125f) + (parameters_time * 0.20000000298023223876953125f))));
    float alpha = (_37 * smoothstep(0.0f, 0.100000001490116119384765625f, min(input_texcoord.y, 1.0f - input_texcoord.y))) * 0.819999992847442626953125f;
    entryPointParam_brookFragment = float4((lerp(float3(0.085000000894069671630859375f, 0.070000000298023223876953125f, 0.0350000001490116119384765625f), float3(0.0500000007450580596923828125f, 0.14200000464916229248046875f, 0.120999999344348907470703125f), _37.xxx) + ((float3(0.17000000178813934326171875f, 0.20000000298023223876953125f, 0.14000000059604644775390625f) * (smoothstep(0.86000001430511474609375f, 1.0f, sin((((input_worldPosition.z * 27.0f) + (input_worldPosition.x * 7.900000095367431640625f)) - (parameters_time * 2.099999904632568359375f)) + sin(input_worldPosition.x * 8.0f))) * (0.5f + (0.5f * sin((input_worldPosition.x * 17.0f) + parameters_time))))) * 0.540000021457672119140625f)) * alpha, alpha);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    input_worldPosition = stage_input.input_worldPosition;
    input_texcoord = stage_input.input_texcoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.entryPointParam_brookFragment = entryPointParam_brookFragment;
    return stage_output;
}
