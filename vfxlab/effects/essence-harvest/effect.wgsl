// A travelling knot of experience starts at a ground plume and narrows
// into the reservoir. Every luminous mote follows an independent phase.
fn channel(x:f32, a:f32, t:f32) -> vec3f {
    let theta=a+2.53*x+0.26*sin(t*1.31+3.8*x);
    let r=0.34*(1.0-x*x)+0.064*sin(3.14159*x);
    let u=fxPolar(theta)*r;
    return vec3f(u.x,0.021+0.412*x+0.051*sin(6.28318*x),u.y);
}

fn pool(p:vec3f, t:f32, height:f32) -> f32 {
    let current=sin(26.0*p.x+t*3.7)*cos(17.0*p.z+2.6*t);
    let swirl=sin(length(p.xz)*52.0-t*5.1);
    return p.y-height+0.012*current+0.006*swirl;
}

fn reservoir(o:vec3f,d:vec3f,t:f32,height:f32,glow:f32,bg:vec3f) -> vec3f {
    let ball=fxBall(o,d,0.169);
    if ball.y<ball.x {return bg;}
    let entry=o+d*ball.x;
    let n=normalize(entry);
    let reflected=reflect(d,n);
    let transmitted=refract(d,n,0.71);
    let end=-2.0*dot(entry,transmitted);
    let ds=end/76.0;
    let water=vec3f(0.013,0.42,0.86);
    let jade=vec3f(0.047,0.96,0.49);
    var sum=vec3f(0);
    var trans=1.0;
    for(var j=0;j<76;j++){
        let p=entry+transmitted*((f32(j)+0.5+0.68*(hash21(floor(d.xy*758.0))-0.5))*ds);
        let depth=pool(p,t,height);
        if depth>0.012 {continue;}
        let foam=exp(-173.0*abs(depth));
        let flow=fbm3(vec3f(24.0*p.x,14.9*p.y-t*2.9,24.0*p.z));
        let cloud=smoothstep(0.21,0.91,flow);
        let cell=p*49.0-vec3f(0,t*4.7,0);
        let id=floor(cell);
        let offset=vec3f(hash21(id.xz),hash21(id.yx),hash21(id.zy))*0.47+0.265;
        let bubbles=fxGlow(length(fract(cell)-offset)-0.104-0.09*offset.z,0.043)
            *step(0.827,hash21(id.xy+id.z*18.3));
        let lum=mix(water,jade,cloud)*(0.38+0.79*cloud)+vec3f(0.49,0.87,0.93)*(foam+bubbles*2.1);
        let fade=exp(-ds*(10.0+8.0*cloud+44.0*foam));
        sum+=lum*trans*(1.0-fade);
        trans*=fade;
    }
    let edge=pow(1.0-clamp(-dot(n,d),0.0,1.0),2.7);
    let lamp=normalize(vec3f(-0.71,0.81,0.28));
    let white=pow(max(0.0,dot(reflected,lamp)),41.0);
    let caustic=0.5+0.5*sin(t*2.6+27.0*entry.y);
    let pane=fxGlow(reflected.x+0.52,0.055)*smoothstep(0.16,0.63,reflected.y)*abs(reflected.z);
    let crystal=water*(edge*0.91+0.019+caustic*0.035)+vec3f(0.67,0.91,0.98)*(pane*0.42+white*0.93);
    return bg*trans+sum+crystal+jade*glow*0.7;
}

fn effect(ro:vec3f,rd:vec3f,time:f32) -> vec3f {
    let phase=fract(time*0.21);
    let fill=smoothstep(0.01,0.62,phase)*(1.0-smoothstep(0.76,0.977,phase));
    let height=-0.151+0.298*fill;
    let flash=exp(-256.0*(phase-0.69)*(phase-0.69));
    let center=vec3f(0,0.405+0.019*sin(2.4*time),0);
    let gold=vec3f(1.0,0.71,0.186);
    let aqua=vec3f(0.042,0.92,0.89);
    let ground=fxPlane(ro,rd,vec3f(0,1,0),0.0);
    let tile=(ro+ground*rd).xz;
    let orb=fxBall(ro-center,rd,0.169);
    let limit=select(5.0,orb.x,orb.y>=orb.x);
    var background=fxFloor(ro,rd,aqua*0.093,0.43);
    var front=vec3f(0);
    if ground>0.0 {
        let r=length(tile);
        background+=aqua*0.37*fxGlow(r-0.346,0.0027);
        for(var j=0;j<4;j++){
            let seed=f32(j)*1.5708;
            let start=channel(0.0,seed,time);
            let offset=length(tile-start.xz);
            background+=mix(aqua,gold,0.39)*(0.65*fxGlow(offset,0.031)+0.71*fxGlow(offset-0.055,0.002));
        }
    }
    for(var j=0;j<4;j++){
        let seed=f32(j)*1.5708;
        let hue=mix(aqua,gold,select(0.0,0.83,j%2==0));
        var start=channel(0.0,seed,time);
        for(var i=1;i<=29;i++){
            let x=f32(i)/29.0;
            let end=channel(x,seed,time);
            let s=fxTrail(ro,rd,start,end);
            start=end;
            if s.x>0.143 {continue;}
            let u=x+(s.y-1.0)/29.0;
            let crest=pow(0.5+0.5*cos(14.0*u-time*8.33+seed),6.0);
            let width=0.0028+0.0042*crest;
            let lum=hue*(0.26+0.41*crest)*fxGlow(s.x,width)*(1.0-smoothstep(0.84,1.0,u))*(1.0-smoothstep(0.064,0.142,s.x));
            if s.z<limit {front+=lum;} else {background+=lum;}
        }
        for(var k=0;k<12;k++){
            let f=f32(k);
            let life=fract(0.61*time+0.618*f+seed);
            let r=0.027*sin(3.14159*life);
            let pos=channel(life,seed,time)+r*vec3f(cos(38.0*life+f),sin(47.0*life),sin(38.0*life+f));
            let offset=pos-ro;
            let spot=sin(3.14159*life)*fxStar(offset,rd,0.0018+0.0035*hash21(vec2f(f,seed)))*hue;
            if dot(offset,rd)<limit {front+=spot;} else {background+=spot;}
        }
    }
    let col=reservoir(ro-center,rd,time,height,flash,background)+front;
    let air=fxGlow(fxRay(center-ro,rd)-0.169,0.003)*aqua*(0.28+0.47*fill);
    var fountains=vec3f(0);
    let delay=clamp((phase-0.605)/0.39,0.0,1.0);
    if delay>0.0 && delay<1.0 {
        for(var i=0;i<46;i++) {
            let seed=f32(i);
            let dir=fxPolar(seed*2.39996);
            let spread=0.28+0.14*hash21(dir);
            let high=0.49+0.30*hash21(vec2f(seed,6));
            let h=0.116+high*delay-1.21*delay*delay;
            let p=center+vec3f(dir.x*spread*delay,h,dir.y*spread*delay);
            let v=vec3f(dir.x*spread,high-2.42*delay,dir.y*spread);
            let s=fxTrail(ro,rd,p,p-v*0.073);
            if s.z<limit && p.y>0.01 {
                fountains+=mix(gold,aqua,hash21(vec2f(seed,12)))*sin(3.14159*delay)*smoothstep(0.01,0.12,p.y)*
                    (fxGlow(s.x,0.0024)*(1.0-s.y)+0.72*fxStar(p-ro,rd,0.003));
            }
        }
    }
    return col+air+fountains;
}
