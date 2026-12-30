#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
 mat4 qt_Matrix;
 float qt_Opacity;
 float shift;
 float clockTime;
 float energy;
 float listening;
 float speaking;
 vec2 extent;
};
void main(){
 vec2 p=qt_TexCoord0*extent;
 vec2 b=min(p,extent-p);
 float d=min(b.x,b.y);
 if(d>72.){fragColor=vec4(0.);return;}
 float w=extent.x,h=extent.y;
 float u=(b.x<b.y?(p.x<w*.5?2.*(w+h)-p.y:w+p.y):(p.y<h*.5?p.x:2.*w+h-p.x))/(2.*(w+h));
 float angle=6.283185*(u-shift);
 float band=.84*exp(2.6*(cos(2.*angle)-1.))+.08*(1.+cos(18.84956*u-2.4*clockTime));
 float amp=min(1.,1.65*(.12+.26*energy+band*(.22+.40*energy)));
 float wave=.5+.5*cos(angle);
 float warm=(.82+.18*wave)*listening+smoothstep(.15,.85,wave)*speaking;
 vec3 tint=mix(vec3(.267,.361,.957),vec3(1.,.478,.239),clamp(warm,0.,1.));
 float a=amp*(.69*(1.-smoothstep(1.2,1.8,d))+.30*exp(-d/18.5)*(1.-smoothstep(50.,72.,d)));
 fragColor=vec4(tint,1.)*a*qt_Opacity;
}
