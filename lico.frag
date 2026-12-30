#version 440
// Живой портрет Мари: моргает, говорит, огонёк на наушнике. Координаты в точках OmariRadio.png (1024×1536).
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
 mat4 qt_Matrix;
 float qt_Opacity;
 float shut;
 float talk;
 float lamp;
 float zoom;
 float corner;
 float ring;
 float wink;
 vec2 extent;
 vec2 origin;
};
layout(binding=1) uniform sampler2D portrait;
vec2 dx,dy;
vec3 art(vec2 p){ return textureGrad(portrait,p/vec2(1024.,1536.),dx,dy).rgb; }
// Веко: ресницы едут вниз, над ними кожа.
vec3 lid(vec3 col,vec2 p,vec2 c,float tilt,float halfw,float up,float down,float shut){
 mat2 r=mat2(cos(tilt),-sin(tilt),sin(tilt),cos(tilt));
 vec2 q=r*(p-c);
 float s=1.-(q.x/halfw)*(q.x/halfw);
 if(s<=0.||shut<=.01) return col;
 float top=-up*s, low=down*s*.82;
 float edge=mix(top,low,shut);
 float band=15.*sqrt(s);
 if(q.y<top-band*.5||q.y>edge) return col;
 float lash=smoothstep(edge-band*.55-1.5,edge-band*.55+1.5,q.y);
 // Кожа взята со щеки, с тем же зерном, что у рисунка.
 vec3 skin=art(p-c+vec2(566.,572.))*mix(vec3(.84,.76,.76),vec3(1.),smoothstep(top-6.,top+20.,q.y));
 return mix(skin,vec3(.055,.045,.07),lash);
}
void main(){
 vec2 at=qt_TexCoord0*extent;
 vec2 p=origin+at/zoom;
 dx=dFdx(p)/vec2(1024.,1536.);
 dy=dFdy(p)/vec2(1024.,1536.);
 vec2 m=p-vec2(528.,645.);
 float line=-.235*m.x;
 float w=max(0.,1.-(m.x/30.)*(m.x/30.));
 float gap=talk*13.*w;
 float below=m.y-line;
 vec3 col;
 if(below>0.&&w>0.&&gap>.3){
  float fade=1.-smoothstep(28.,62.,below);
  col=below<gap?mix(vec3(.30,.07,.09),vec3(.62,.2,.2),smoothstep(gap*.45,gap,below)):art(p-vec2(0.,gap*fade));
 } else col=art(p);
 col=lid(col,p,vec2(591.,478.),-.29,54.,24.,33.,max(shut,wink));
 col=lid(col,p,vec2(401.,528.),-.04,50.,26.,33.,shut);
 float d=length(p-vec2(744.,503.));
 col+=vec3(1.,.48,.24)*lamp*(exp(-d*d/900.)*.75+exp(-d*d/90.)*.6);
 vec2 k=min(at,vec2(1e4,extent.y-at.y));
 float a=1.;
 if(k.x<corner&&k.y<corner) a=1.-smoothstep(corner-.5,corner+.5,length(vec2(corner)-k));
 if(ring>.5){ float r=extent.x*.5; a=1.-smoothstep(r-1.2,r-.2,length(at-extent*.5)); }
 fragColor=vec4(col,1.)*a*qt_Opacity;
}
