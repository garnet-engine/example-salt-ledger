#version 330 core
in vec2 texcoord;
in vec3 worldPosition;
uniform vec4 userParameters;
out vec4 pixel;
void main() {
  float t = userParameters.x;
  float bend = .05*sin(worldPosition.x*6.3+t*.2);
  float bank = smoothstep(0.,.26, min(texcoord.x,1.-texcoord.x)+bend);
  float endFade = smoothstep(0.,.10,min(texcoord.y,1.-texcoord.y));
  float ripple = sin(worldPosition.z*27. + worldPosition.x*7.9 - t*2.1 + sin(worldPosition.x*8.));
  float spark = smoothstep(.86,1.,ripple)*(.5+.5*sin(worldPosition.x*17.+t));
  vec3 water = mix(vec3(.085,.070,.035),vec3(.050,.142,.121),bank);
  water += vec3(.17,.20,.14)*spark*.54;
  float alpha = bank*endFade*.82;
  pixel = vec4(water*alpha,alpha);
}
