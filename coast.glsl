#version 330 core
in vec3 worldPosition;
uniform vec4 userParameters;
out vec4 pixel;
void main() {
  vec2 p = worldPosition.xz;
  float t = userParameters.x;
  float longwave = sin(p.y*2.4 + 0.77*sin(p.x*0.81 + t*0.34) - t*0.72);
  float grain = sin(p.x*8.2 + p.y*9.5 + 2.9*sin(p.y*4.2-t*0.46));
  float glint = smoothstep(0.88,1.0,longwave)*smoothstep(0.54,0.98,grain);
  float shore = 5.1 + .4*sin(p.x*.41) + (userParameters.y < .5 ? .86 : 1.64);
  if (userParameters.y == 4.) {
    shore = 5.33 + .68*sin(p.x*.38) + .19*sin(p.x*.94+.4) + (.49+.14*cos(p.x*.37))/1.16;
  }
  float surf = exp(-abs(p.y-shore-0.09*cos(p.x*1.71)-0.11*sin(t*1.45))*6.0);
  vec3 base = mix(vec3(0.018,0.095,0.123),vec3(0.055,0.28,0.28),0.48+0.20*longwave+0.16*grain);
  float shallows = exp(-max(0.,p.y-shore)*1.43) * smoothstep(2.,4.6,p.y);
  base = mix(base,vec3(.19,.28,.22),shallows*.71);
  float rearBank = -(4.9+1.3*sin(p.x*.37)+3.08);
  float strand = exp(-abs(p.y-rearBank-.15*sin(t+1.4*p.x))*1.9);
  if (userParameters.y==1.) {
    base = mix(base,vec3(.20,.22,.17),strand*.71);
    surf = max(surf,strand*smoothstep(.25,.95,grain)*.43);
  }
  float haze = smoothstep(5.5,34.0,-p.y);
  pixel = vec4(mix(base+vec3(0.19,0.27,0.22)*glint+vec3(0.28,0.35,0.30)*surf,(userParameters.y < .5 ? vec3(.624,.746,.723) : vec3(.655,.819,.812)),haze),1.0);
}
