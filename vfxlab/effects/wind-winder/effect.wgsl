fn mill(p:vec3f,t:f32) -> vec2f {
    let r=length(p.xz);
    let oct=fxFold(p.xz,8.0);
    let base=max(oct.x-0.231,abs(p.y-0.069)-0.043)-0.008;
    let vent=max(abs(oct.y)-0.026,abs(p.y-0.069)-0.014);
    let shell=max(base,-vent);
    let armor=max(oct.x-0.248,abs(abs(p.y-0.069)-0.041)-0.008);
    let rail=length(vec2f(r-0.218,p.y-0.147))-0.012;
    let spindle=max(r-0.048,abs(p.y-0.158)-0.05);
    let rim=length(vec2f(r-0.055,p.y-0.201))-0.009;
    let q=fxFold(fxRotate(-5.7*t+1.42*r)*p.xz,7.0);
    let u=vec3f(q.x-0.128,p.y-0.162+0.54*q.y,q.y);
    let fin=max(abs(u.x)-0.071,max(abs(u.y)-0.006,abs(u.z)-0.028-0.11*u.x))*0.64;
    let source=min(length(p-vec3f(0,0.208,0))-0.044,max(r-0.212,abs(p.y-0.069)-0.017));
    let enameled=min(shell,spindle);
    let trim=min(min(armor,rail),rim);
    var hit=select(vec2f(enameled,1),vec2f(trim,2),trim<enameled);
    if fin<hit.x {hit=vec2f(fin,3);}
    if source<hit.x {hit=vec2f(source,4);}
    return hit;
}

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f {
    let teal=vec3f(0.014,0.89,0.70);
    let gold=vec3f(1.0,0.72,0.27);
    let band=boxRange(ro,rd,vec3f(-0.278,0,-0.278),vec3f(0.278,0.269,0.278));
    var d=band.x;
    var limit=8.0;
    var col=fxFloor(ro,rd,teal*0.10,0.33);
    for(var i=0;i<95 && d<band.y;i++){
        let p=ro+d*rd;
        let hit=mill(p,t);
        if hit.x<0.00053 {
            let e=vec2f(0.00084,-0.00084);
            let n=normalize(e.xyy*mill(p+e.xyy,t).x+e.yxy*mill(p+e.yxy,t).x
                +e.yyx*mill(p+e.yyx,t).x+e.xxx*mill(p+e.xxx,t).x);
            let material=select(select(vec3f(0.046,0.208,0.207),gold,hit.y==2),vec3f(0.50,0.72,0.76),hit.y==3);
            col=fxBrass(n,rd,material);
            col+=teal*max(dot(n,normalize(vec3f(0,0.34,0)-p)),0.0)*0.33;
            if hit.y==1 && p.y>0.028 && p.y<0.106 {
                let tile=fxFold(p.xz,8);
                let seam=abs(abs(tile.y)-0.071)+max(0.0,abs(p.y-0.069)-0.019);
                col+=gold*fxGlow(seam,0.0019);
            }
            if hit.y==3 {
                let trail=abs(length(p.xz)-0.175);
                col+=teal*fxGlow(trail,0.0024)*0.72;
            }
            if hit.y==4 {col=teal*(0.57+0.67*max(0.0,-dot(n,rd)));}
            limit=d;
            break;
        }
        d+=hit.x*0.77;
    }
    // Integrate emission from the air sheets. The waviness is advected
    // with the spin to avoid texture swimming when the taper changes.
    let area=boxRange(ro,rd,vec3f(-0.39,0.17,-0.39),vec3f(0.39,0.765,0.39));
    let span=min(limit,area.y)-area.x;
    if span>0.0 {
        let step=span/105.0;
        let jitter=0.16+0.68*hash21(floor(rd.xy*frame.size*3.26));
        var veil=vec3f(0);
        for(var i=0;i<105;i++) {
            let p=ro+rd*(area.x+step*(jitter+f32(i)));
            let h=(p.y-0.183)/0.515;
            let center=0.078*h*fxPolar(t*1.33-5.1*h);
            let q=fxRotate(-t*4.25-8.1*h)*(p.xz-center);
            let turb=fbm3(vec3f(q*16.0,5.3*h-3.1*t));
            let angle=atan2(q.y,q.x);
            let r=length(q);
            let radius=0.162-0.07*sin(h*3.8)+0.104*h*h;
            let lane=0.028*sin(2.0*angle+4*turb)+0.051*(turb-0.5);
            let distance=r-radius-lane;
            let density=exp(-129.0*abs(distance))*(0.22+0.71*turb);
            let froth=exp(-23.0*abs(distance))*smoothstep(0.39,0.85,turb);
            let fade=smoothstep(0.0,0.13,h)*(1.0-smoothstep(0.61,1.0,h));
            veil+=mix(teal,vec3f(0.71,1.0,0.99),turb)*fade*step*(13.0*density+5.6*froth);
        }
        col+=veil;
    }
    for(var i=0;i<76;i++){
        let f=f32(i);
        let seed=hash21(vec2f(4,f));
        let age=fract(0.72*t+0.618*f);
        let phase=age*8.4+seed*fxTau;
        let radius=0.17+0.134*age+0.047*cos(6.7*age);
        let u=fxPolar(phase)*radius;
        let point=vec3f(u.x,0.181+0.507*age,u.y);
        let back=point-vec3f(-u.y*8.4,0.507,u.x*8.4)*0.021;
        let ray=fxTrail(ro,rd,point,back);
        if ray.z<limit {
            let life=sin(3.14159*age)*(1.0-0.83*ray.y);
            col+=mix(gold,teal,seed)*fxGlow(ray.x,0.0026)*life;
        }
    }
    return col;
}

fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
