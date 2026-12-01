#version 330

layout(std140) uniform garnet_block9
{
    float time;
} parameters;

in vec3 garnet_varying0;
in vec2 garnet_varying2;
layout(location = 0) out vec4 entryPointParam_brookFragment;

void main()
{
    float _37 = smoothstep(0.0, 0.2599999904632568359375, min(garnet_varying2.x, 1.0 - garnet_varying2.x) + (0.0500000007450580596923828125 * sin((garnet_varying0.x * 6.30000019073486328125) + (parameters.time * 0.20000000298023223876953125))));
    float alpha = (_37 * smoothstep(0.0, 0.100000001490116119384765625, min(garnet_varying2.y, 1.0 - garnet_varying2.y))) * 0.819999992847442626953125;
    entryPointParam_brookFragment = vec4((mix(vec3(0.085000000894069671630859375, 0.070000000298023223876953125, 0.0350000001490116119384765625), vec3(0.0500000007450580596923828125, 0.14200000464916229248046875, 0.120999999344348907470703125), vec3(_37)) + ((vec3(0.17000000178813934326171875, 0.20000000298023223876953125, 0.14000000059604644775390625) * (smoothstep(0.86000001430511474609375, 1.0, sin((((garnet_varying0.z * 27.0) + (garnet_varying0.x * 7.900000095367431640625)) - (parameters.time * 2.099999904632568359375)) + sin(garnet_varying0.x * 8.0))) * (0.5 + (0.5 * sin((garnet_varying0.x * 17.0) + parameters.time))))) * 0.540000021457672119140625)) * alpha, alpha);
}

