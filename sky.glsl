#version 330 core
in vec3 worldPosition;
uniform vec4 userParameters;
out vec4 pixel;

float lattice(vec2 p) {
  return fract(sin(dot(p, vec2(39.37, 89.12))) * 1731.941);
}
float field(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f*f*(3.-2.*f);
  return mix(mix(lattice(i), lattice(i+vec2(1,0)), f.x),
             mix(lattice(i+vec2(0,1)), lattice(i+vec2(1)), f.x), f.y);
}
void main() {
  float h = smoothstep(-2.,26.,worldPosition.y);
  vec3 base = mix(userParameters.rgb*1.12, userParameters.rgb*vec3(.44,.65,.82),h);
  vec2 q = worldPosition.xy*vec2(.036,.19);
  float mist = .56*field(q) + .28*field(q*2.11) + .16*field(q*4.07);
  float bank = smoothstep(.43,.75,mist)*smoothstep(.03,.53,h);
  pixel = vec4(mix(base,vec3(.91,.84,.73),bank*.51),1.);
}
