var<private> bob:f32;
var<private> announce:f32;
var<private> spin:mat2x2f;

fn signPoint(p:vec3f)->vec3f {
    let v=spin*p.xz;
    return vec3f(v.x,p.y-0.478-bob,v.y);
}

fn errandSurface(p:vec3f)->vec2f {
    let y=p.y;
    let a=abs(p.x);
    let b=abs(p.z);
    let hill=length(vec3f(p.x,(y+0.39)*0.97,p.z))-0.473;
    let foundation=max(hill,-y);
    let lower=fxBox(p-vec3f(0,0.148,0),vec3f(0.17,0.096,0.107))-0.007;
    let upper=max(max(0.714*(0.82*a+y-0.374),0.229-y),b-0.112);
    let wooden=fxBox(vec3f(a-0.163,y-0.163,b-0.106),vec3f(0.011,0.093,0.012));
    let timber=fxBox(p-vec3f(0,0.238,0),vec3f(0.18,0.009,0.117));
    let facade=fxBox(vec3f(a-0.101,y-0.151,b-0.11),vec3f(0.033,0.037,0.005));
    let frame=fxBox(vec3f(a-0.101,y-0.151,b-0.114),vec3f(0.028,0.032,0.006));
    let entry=max(length(vec2f(p.x,max(0.0,y-0.174)))-0.046,b-0.119);
    let pane=max(length(vec2f(p.x,y-0.288))-0.029,b-0.119);
    let door=max(entry,0.085-y);
    let q=fxRotate(0.679)*vec2f(a-0.102,y-0.31);
    let roof=fxBox(vec3f(q,p.z),vec3f(0.14,0.017,0.152))-0.004;
    let edge=fxBox(vec3f(q,b-0.153),vec3f(0.141,0.022,0.007))-0.003;
    let stack=fxBox(p-vec3f(0.152,0.308,-0.075),vec3f(0.023,0.079,0.022))-0.003;
    let pot=fxBox(p-vec3f(0.152,0.389,-0.075),vec3f(0.029,0.009,0.029))-0.003;
    var hit=vec2f(min(lower,upper),1);
    if foundation<hit.x {hit=vec2f(foundation,2);}
    let sidePane=fxBox(vec3f(a-0.177,y-0.147,b-0.047),vec3f(0.008,0.034,0.024));
    let sideFrame=fxBox(vec3f(a-0.176,y-0.147,b-0.047),vec3f(0.005,0.039,0.029));
    let beam=min(sideFrame,min(min(min(wooden,timber),min(facade,door)),edge));
    if beam<hit.x {hit=vec2f(beam,3);}
    if roof<hit.x {hit=vec2f(roof,4);}
    let window=min(sidePane,min(frame,pane));
    if window<hit.x {hit=vec2f(window,5);}
    if min(stack,pot)<hit.x {hit=vec2f(min(stack,pot),6);}
    let v=signPoint(p);
    let size=0.17+0.83*announce;
    let w=v/size;
    let dotShape=length(w)-0.031;
    let mark=fxBox(w-vec3f(0,0.118,0),vec3f(0.021+0.134*(w.y-0.052),0.056,0.022))-0.006;
    let glyph=min(dotShape,mark)*size;
    if glyph<hit.x {hit=vec2f(glyph,7);}
    return hit;
}

fn errand(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let gold=vec3f(1.0,0.63,0.18);
    let phase=fract(0.24*time);
    announce=smoothstep(0.04,0.291,phase)*(1.0-smoothstep(0.759,0.98,phase));
    bob=0.014*sin(5.37*time)+0.013*announce;
    spin=fxRotate(fxTau*smoothstep(0.073,0.364,phase)+0.41*sin(time*1.39));
    let sky=vec3f(0.12,0.61,0.74);
    let oak=vec3f(0.49,0.206,0.065);
    let grass=vec3f(0.21,0.49,0.16);
    let turn=fxRotate(0.51*sin(time*1.125));
    let eye=ro-vec3f(0);
    let xo=turn*eye.xz;
    let xd=turn*rd.xz;
    let o=vec3f(xo.x,eye.y,xo.y);
    let d=vec3f(xd.x,rd.y,xd.y);
    var col=fxFloor(ro,rd,grass*0.29,0.341);

    let span=boxRange(o,d,vec3f(-0.32,0,-0.32),vec3f(0.32,0.713,0.32));
    var depth=span.x;
    var last=7.0;
    for(var i=0;i<91 && depth<span.y;i++){
        let p=o+d*depth;
        let hit=errandSurface(p);
        if hit.x<0.00036 {
            last=depth;
            let e=vec2f(0.00055,-0.00055);
            let n=normalize(e.xyy*errandSurface(p+e.xyy).x+e.yyx*errandSurface(p+e.yyx).x+
                            e.yxy*errandSurface(p+e.yxy).x+e.xxx*errandSurface(p+e.xxx).x);
            let light=max(0.0,dot(n,normalize(vec3f(-0.67,0.78,0.48))));
            let rim=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.0);
            let mat=i32(hit.y);
            col=fxBrass(n,d,gold)+gold*(0.14+0.23*light);
            col=vec3f(0.97,0.77,0.46)*(0.42+0.56*light+0.17*noise3(p*171.0));
            if mat==2 {
                let foliage=fbm3(p*87.0);
                col=grass*(0.39+light*0.39+0.67*foliage);
                if abs(p.x)<0.051+0.017*noise3(p*42.0) && abs(p.z)>0.115 {
                    col=vec3f(0.76,0.56,0.37)*(0.61+0.31*foliage);
                }
                let cell=floor(39.0*p.xz);
                let dotPos=fract(39.0*p.xz)-0.5;
                if abs(p.x)>0.065 && hash21(cell)>0.77 {
                    let petal=fxFold(dotPos,5.0);
                    if length(petal.xy-vec2f(0.105,0.0))<0.097 {col=select(gold,vec3f(1,0.78,0.57),hash21(cell)>0.90);}
                }
                col*=0.45+0.55*smoothstep(0.0,0.052,max(abs(p.x)-0.17,abs(p.z)-0.115));
            }
            if mat==3 {
                col=oak*(0.55+0.52*light+0.16*noise3(p*154.0));
                if abs(p.x)<0.047 && p.y<0.228 {
                    col*=1.0-0.51*fxGlow(abs(fract(p.x*54.0)-0.5),0.051);
                    col+=gold*fxGlow(length(vec2f(abs(p.x)-0.027,p.y-0.139)),0.005);
                }
            }
            if mat==4 {
                let r=floor(abs(p.x)*32.0+0.5);
                let pitch=abs(fract(abs(p.x)*32.0)-0.5);
                let tile=abs(fract(22.0*p.z+0.5*r)-0.5);
                let seam=min(pitch,tile);
                col=sky*(0.46+light*0.38)*(0.41+0.59*smoothstep(0.0,0.081,seam));
            }
            if mat==5 {
                var q=select(vec2f(abs(p.x)-0.101,p.y-0.151),vec2f(p.x,p.y-0.288),p.y>0.233);
                if abs(p.x)>0.179 {q=vec2f(abs(p.z)-0.047,p.y-0.147);}
                col=gold*(0.83+0.61*announce);
                if min(abs(q.x),abs(q.y))<0.003 {col=oak*0.61;}
            }
            if mat==6 {
                let grout=abs(fract(45.0*p.y)-0.5);
                col=vec3f(0.68,0.24,0.107)*(0.46+0.46*light+0.23*smoothstep(0.0,0.088,grout));
            }
            if mat==7 {col=fxBrass(n,d,gold)+gold*(0.45+0.46*announce)+vec3f(0.32*rim);}
            break;
        }
        depth+=hit.x*0.83;
    }
    let base=vec3f(0,0.478+bob,0)-o;
    if dot(base,d)<last+0.034 {col+=gold*fxStar(base,d,0.019)*announce;}
    for(var i=0;i<32;i++){
        let k=f32(i);
        let age=fract(hash21(vec2f(k,7))+time*0.57);
        let r=0.074+0.15*age;
        let q=fxPolar(k*2.39996+age*4.0)*r;
        let delta=vec3f(q.x,0.38+age*0.266,q.y)-o;
        if dot(delta,d)<last {col+=gold*fxStar(delta,d,0.0038)*sin(age*3.14159)*announce;}
    }
    for(var i=0;i<11;i++){
        let age=fract(f32(i)/11.0+time*0.58);
        let c=vec3f(0.151+0.13*age*age+0.012*sin(time*2.6+age*8.7),0.398+0.223*age,-0.075);
        let delta=c-o;
        if dot(delta,d)<last {
            let width=0.013+age*0.031;
            let density=exp(-pow(fxRay(delta,d)/width,2.0));
            col+=vec3f(0.53,0.61,0.75)*density*(1.0-age)*0.36;
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let footprint = 0.24*(dpdx(rd) + dpdy(rd));
    return 0.5*(errand(ro,normalize(rd+footprint),time) + errand(ro,normalize(rd-footprint),time));
}
