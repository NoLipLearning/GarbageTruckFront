shader_type spatial;
uniform vec3 base : source_color = vec3(0.1,0.3,0.15);
uniform float metal = 0.0;
uniform float rough = 0.35;
uniform float dirt = 0.5;
uniform float spec = 0.5;
uniform float yoff = 0.0;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=abs(NORMAL); }
vec3 tri(sampler2D t, float s){ vec3 w=pow(on,vec3(4.0)); w/=(w.x+w.y+w.z);
 return texture(t,op.zy*vec2(1.0,-1.0)*s).rgb*w.x+texture(t,op.xz*s).rgb*w.y+texture(t,op.xy*vec2(1.0,-1.0)*s).rgb*w.z; }
void fragment(){
 float g=tri(grime,0.33).g; float g2=tri(grime,1.3).g;
 float streak=mix(texture(grime,vec2((op.x+op.z)*1.7,op.y*0.10)).g,0.5,on.y);
 float low=smoothstep(1.9,0.35,op.y+yoff+(g-0.5)*1.2);
 float d=clamp(low*0.75+(0.62-streak)*1.1+(0.5-g2)*0.7,0.0,1.0)*dirt;
 vec3 dust=mix(vec3(0.17,0.135,0.10),vec3(0.05,0.042,0.036),g2);
 ALBEDO=mix(base*(0.9+0.2*g),dust,d);
 ROUGHNESS=clamp(mix(rough+(0.5-g2)*0.25,0.92,d),0.05,1.0); METALLIC=metal*(1.0-d); SPECULAR=spec;
}
