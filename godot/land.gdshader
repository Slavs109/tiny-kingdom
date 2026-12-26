shader_type canvas_item;
// Brings a painted landscape to life: water runs, falls fall, lava creeps, leaves and grass bend in the wind.
uniform bool town=true;
uniform bool earthy=false;
uniform bool rich=true;
uniform float gale=1.0;
uniform vec2 extent=vec2(2560.0,1760.0);
uniform vec4 frame=vec4(0.0,0.0,1.0,1.0);   // the part of the picture in use: x, y, w, h
uniform vec4 pool=vec4(0.0);                // still water: left, top, right, bottom
uniform vec4 fall_a=vec4(0.0);
uniform vec4 fall_b=vec4(0.0);
uniform bool hot=false;
varying vec4 tint;
void vertex(){ tint=COLOR; }
float hash(vec2 p){ p=fract(p*vec2(123.34,345.45)); p+=dot(p,p+34.345); return fract(p.x*p.y); }
float noise(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }
float inside(vec4 r, vec2 p, float soft){ vec2 a=smoothstep(r.xy,r.xy+soft,p)*(1.0-smoothstep(r.zw-soft,r.zw,p)); return a.x*a.y; }
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	if(!rich){ COLOR=c*tint; }
	else if(town){
		vec2 p=UV*extent;
		float wet=smoothstep(0.10,0.24,c.b-c.r)*smoothstep(0.30,0.50,c.b);
		if(wet>0.01){
			// the current runs down the map and carries the light with it
			vec2 q=p+vec2(3.4*sin(p.y*0.045-TIME*2.1),2.6*sin(p.x*0.060+TIME*1.7))*wet;
			vec3 w=texture(TEXTURE,q/extent).rgb;
			c.rgb=mix(c.rgb,w,step(0.10,w.b-w.r)*wet);
			float run=noise(vec2(p.x*0.034+0.5*sin(p.y*0.02),p.y*0.013-TIME*0.95));
			float fine=noise(vec2(p.x*0.110,p.y*0.036-TIME*1.9));
			c.rgb+=wet*(vec3(0.16,0.20,0.20)*smoothstep(0.56,0.86,run)+vec3(0.34,0.36,0.34)*smoothstep(0.76,0.95,fine*0.62+run*0.40)-vec3(0.05,0.04,0.02)*smoothstep(0.45,0.15,run));
		} else {
			float green=smoothstep(0.04,0.16,c.g-c.r)*smoothstep(0.15,0.35,c.g-c.b);
			float gust=noise(vec2(p.x*0.0045-TIME*0.34*gale,p.y*0.0070-TIME*0.10*gale));
			float comb=0.5+0.5*sin(p.x*0.16+p.y*0.05-TIME*4.0*gale+6.0*gust);
			c.rgb*=1.0+green*(0.13*smoothstep(0.50,0.82,gust)*(0.55+0.45*comb)-0.03);
		}
		if(earthy){
			float l=dot(c.rgb,vec3(0.299,0.587,0.114));
			float grain=noise(p*0.19)*0.65+noise(p*0.035)*0.35;
			c.rgb=mix(c.rgb,vec3(l),0.22)*vec3(1.02,0.98,0.88)*(0.93+0.14*grain);
		}
		COLOR=c*tint;
	} else {
		vec2 u=(UV-frame.xy)/frame.zw;
		// leaves at the top corners, flowers and grass along the bottom
		float leaves=(1.0-smoothstep(0.26,0.50,u.y))*max(1.0-smoothstep(0.10,0.27,u.x),smoothstep(0.76,0.92,u.x));
		float blades=smoothstep(0.80,0.90,u.y);
		vec2 bend=vec2(sin(TIME*1.3*gale+u.y*13.0+u.x*21.0)*0.0022+sin(TIME*2.7*gale+u.x*47.0)*0.0009,cos(TIME*1.7*gale+u.x*29.0)*0.0012)*leaves*gale;
		bend.x+=(sin(TIME*1.9*gale+u.x*31.0)*0.0034+sin(TIME*3.3+u.x*77.0)*0.0012)*blades*(1.0-u.y)*7.0*gale;
		float water=inside(pool,u,0.012);
		if(water>0.0) bend+=water*vec2(0.0016*sin(u.y*330.0-TIME*2.6),0.0010*sin(u.x*70.0+TIME*1.9));
		vec2 v=clamp(u+bend,vec2(0.002),vec2(0.998));
		c=texture(TEXTURE,frame.xy+v*frame.zw);
		if(water>0.0){
			float blue=smoothstep(-0.02,0.10,c.b-c.r);
			float glint=noise(vec2(u.x*64.0+sin(TIME*0.7)*1.4,u.y*300.0-TIME*0.8));
			c.rgb+=water*blue*vec3(0.24,0.26,0.24)*smoothstep(0.70,0.94,glint)*(0.55+0.45*sin(TIME*2.0+u.x*60.0));
		}
		float down=max(inside(fall_a,u,0.006),inside(fall_b,u,0.006));
		if(down>0.0){
			float pour=noise(vec2(u.x*260.0,u.y*34.0-TIME*4.2));
			c.rgb+=down*smoothstep(0.42,0.75,c.b)*vec3(0.30)*(pour-0.42);
		}
		if(hot){
			float lava=smoothstep(0.52,0.80,c.r)*smoothstep(0.16,0.42,c.r-c.b)*smoothstep(0.10,0.30,c.r-c.g*0.75);
			float creep=noise(vec2(u.x*46.0,u.y*22.0-TIME*0.75))*0.65+noise(vec2(u.x*120.0,u.y*60.0-TIME*1.5))*0.35;
			c.rgb+=lava*(vec3(0.42,0.30,0.06)*(creep-0.42)*1.7+vec3(0.05,0.02,0.0)*sin(TIME*1.7+u.x*9.0));
		}
		COLOR=c*tint;
	}
}
