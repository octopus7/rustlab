fn counter(row:f32,k:f32,t:f32)->vec3f{
    let wave=0.5+0.5*sin(2.46*t+1.31*row);
    let count=wave*7.2;
    let slide=1.0-smoothstep(k-0.3,k+0.6,count);
    let y=(row-2.5)*0.082;
    let x=-0.301+0.065*k+0.213*slide;
    return vec3f(x,y,slide);
}

fn abacus(p:vec3f)->vec2f{
    let q=abs(p);
    let row=round(p.y/0.082-0.5)+0.5;
    let rod=max(length(vec2f(p.y-row*0.082,p.z))-0.006,q.x-0.342);
    let horizontal=fxBox(q-vec3f(0,0.256,0),vec3f(0.358,0.015,0.023))-0.006;
    let vertical=fxBox(q-vec3f(0.351,0,0),vec3f(0.013,0.271,0.022))-0.006;
    let fitting=fxBox(q-vec3f(0.349,0.252,0),vec3f(0.022,0.026,0.03))-0.006;
    let pin=length(q-vec3f(0.351,0.253,0.035))-0.011;
    let wood=min(horizontal,vertical);
    let brass=min(min(fitting,pin),max(rod,q.y-0.218));
    return vec2f(min(wood,brass),select(1.0,2.0,brass<wood));
}

fn fortune(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let brass=vec3f(1.0,0.67,0.26);
    let jade=vec3f(0.12,0.83,0.58);
    let ivory=vec3f(1.0,0.87,0.56);
    let sun=normalize(vec3f(-0.67,0.62,0.48));
    let pivot=vec3f(0,0.315+0.024*sin(1.62*time),0);
    let yaw=fxRotate(0.39*sin(0.86*time));
    let angle=fxRotate(0.15*cos(1.57*time));
    let up=fxRotate(-0.18);
    let rel=(ro-pivot)/0.878;
    let a=vec3f(yaw*rel.xz,rel.y).xzy;
    let b=vec3f(yaw*rd.xz,rd.y).xzy;
    let c=vec3f(angle*a.xy,a.z);
    let v=vec3f(angle*b.xy,b.z);
    let o=vec3f(c.x,up*c.yz);
    let d=vec3f(v.x,up*v.yz);
    let bounds=boxRange(o,d,vec3f(-0.39,-0.31,-0.08),vec3f(0.39,0.31,0.08));
    var z=bounds.x;
    var depth=7.0;
    var col=fxFloor(ro,rd,jade*0.13,0.37);
    for(var i=0;i<77 && z<bounds.y;i++){
        let p=o+z*d;
        let hit=abacus(p);
        if hit.x<0.00028 {
            depth=z;
            let e=vec2f(0.00054,-0.00054);
            let n=normalize(e.xyy*abacus(p+e.xyy).x+e.yyx*abacus(p+e.yyx).x
                +e.yxy*abacus(p+e.yxy).x+e.xxx*abacus(p+e.xxx).x);
            let grain=fbm3(p*vec3f(19,121,18));
            let wood=mix(vec3f(0.23,0.043,0.038),vec3f(0.62,0.18,0.064),grain);
            col=wood*(0.46+0.66*max(0.0,dot(n,sun)));
            if hit.y==2.0 {col=fxBrass(n,d,brass);}
            else{col+=brass*fxGlow(abs(p.y)-0.256,0.002);}
            break;
        }
        z+=0.81*hit.x;
    }
    var glow=vec3f(0);
    for(var j=0;j<6;j++){
        let row=f32(j);
        for(var i=0;i<7;i++){
            let k=f32(i);
            let bead=counter(row,k,time);
            let at=vec3f(bead.xy,0);
            let local=o-at;
            let size=vec3f(0.029,0.038,0.038);
            let ray=d/size;
            let hit=fxBall(local/size,normalize(ray),1.0);
            let dist=hit.x/length(ray);
            if hit.x<hit.y && dist<depth {
                depth=dist;
                let q=(local+dist*d)/size;
                let n=normalize(q/size);
                let vein=fbm3(q*3.8+vec3f(k,row,0));
                let tint=select(jade,vec3f(0.98,0.21,0.09),i==4);
                let stone=mix(tint,ivory,0.71*smoothstep(0.52,0.84,vein));
                let sheen=0.46+0.52*max(dot(n,sun),0.0);
                col=stone*sheen*(0.61+0.64*vein);
                col+=ivory*0.64*pow(max(dot(reflect(d,n),sun),0.0),18.0);
                col+=brass*fxGlow(abs(q.x)-0.61,0.041)*0.61;
                col+=jade*0.23*(1.0-bead.z);
            }
            let energy=4.0*bead.z*(1.0-bead.z);
            let end=vec3f(-0.301+0.065*k+0.213*select(1.0,0.0,cos(2.46*time+1.31*row)<0.0),bead.y,0);
            let streak=fxTrail(o,d,at,end);
            if streak.z<depth+0.012 {glow+=jade*fxGlow(streak.x,0.0036)*energy;}
            let seed=hash21(vec2f(k,row));
            let f=fract(time*0.77+seed);
            let star=at+vec3f(0.064*cos(k+time+f*5.37),0.19*f,0.169*f);
            if dot(star-o,d)<depth {
                let path=fxTrail(o,d,at,star);
                glow+=brass*fxStar(star-o,d,0.0033)*sin(f*3.14159);
                glow+=ivory*fxGlow(path.x,0.0016)*energy*path.y*0.49;
            }
        }
    }
    return col+glow;
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let aa=0.198*(dpdx(rd)+dpdy(rd));
    return 0.5*(fortune(ro,normalize(rd+aa),time)+fortune(ro,normalize(rd-aa),time));
}
