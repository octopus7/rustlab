const ink=vec3f(.18,.026,.028);
const silk=vec3f(1.45,.98,.56);
const gilt=vec3f(1.63,.76,.135);

fn shade(ro:vec3f,rd:vec3f,t:f32)->vec3f{
    let beat=.5-.5*cos(1.46*t);
    let open=smoothstep(.065,.866,beat);
    let half=.175+1.023*open;
    let width=half/7.;
    let yaw=.46*sin(.76*t);
    let tilt=.19*cos(.92*t)+.13;
    let pivot=vec3f(0,.143+.025*sin(1.46*t),0);
    let c=ro-pivot;
    let a=fxRotate(yaw)*c.xz;
    let b=fxRotate(yaw)*rd.xz;
    let origin=vec3f(a.x,fxRotate(tilt)*vec2f(c.y,a.y));
    let dir=vec3f(b.x,fxRotate(tilt)*vec2f(rd.y,b.y));
    var col=fxFloor(ro,rd,vec3f(.16,.05,.014),.32);
    var near=1e5;
    for(var i=0;i<14;i++){
        let j=f32(i);
        let angle=(j-6.5)*width;
        let signFold=select(1.,-1.,(i%2)==0);
        let unroll=fxRotate(angle);
        let o=vec3f(unroll*origin.xy,origin.z);
        let d=vec3f(unroll*dir.xy,dir.z);
        let slope=signFold*(.28+1.35*(1.-open));
        let normal=normalize(vec3f(-slope,0,1));
        let z=fxPlane(o,d,normal,0.);
        if z>0. && z<near{
            let p=o+z*d;
            if p.y>.011 && p.y<.421 && abs(p.x)<p.y*tan(.5*width){
                let flatAngle=(j-6.5)*.171143;
                let q=fxRotate(-flatAngle)*vec2f(p.x*tan(.0855715)/tan(.5*width),p.y);
                let r=p.y;
                let v=abs(p.x)/(p.y*tan(.5*width));
                let theta=atan2(q.x,q.y);
                let mountain=.286+.046*sin(7.*theta+1.)+.018*cos(13.*theta)+.01*sin(32.*theta);
                let wave=.235+.025*cos(8.*theta-.8)+.006*sin(38.*theta);
                let sun=length(q-vec2f(.067,.322));
                var dye=mix(silk,vec3f(1.15,.065,.022),1.-smoothstep(.073,.075,sun));
                dye=mix(dye,vec3f(.64,.137,.066),1.-smoothstep(mountain,mountain+.003,r));
                dye=mix(dye,ink,1.-smoothstep(wave,wave+.003,r));
                let gilded=min(min(abs(r-.408),abs(r-.184)),min(abs(r-wave),abs(sun-.081)));
                let grain=.90+.12*noise3(vec3f(q*331.,0));
                let light=.54+.54*abs(dot(normal,normalize(vec3f(.64,.38,1))));
                if r>.17{
                    col=dye*grain*light;
                    if r>.412 || r<.178 || gilded<.0016 || v>.927{
                        col=fxBrass(normal*sign(-dot(normal,d)),d,gilt)*1.32;
                    }
                    near=z;
                }else if v<.13 || abs(j-6.5)>6. {
                    col=fxBrass(normal*sign(-dot(normal,d)),d,gilt);
                    near=z;
                }
            }
        }
        let point=fxRotate(-angle)*vec2f(0,.421);
        let delta=vec3f(point,0)-origin;
        col+=gilt*(.13+.88*pow(.5+.5*cos(6.*t-j),5.))*fxStar(delta,dir,.0027);
    }
    let h=fxBall(origin,dir,.038);
    if h.x>0. && h.x<h.y && h.x<near{
        let n=normalize(origin+h.x*dir);
        col=fxBrass(n,dir,select(gilt,ink,abs(n.z)>.79));
        near=h.x;
    }
    let end=vec3f(.019*sin(2.92*t),-.072,.023*cos(t));
    let cord=fxTrail(origin,dir,vec3f(0),end);
    if cord.z<near && cord.x<.0034{col=gilt*.76;}
    let bead=fxBall(origin-end,dir,.012);
    if bead.y>bead.x && bead.x<near{
        col=fxBrass(normalize(origin+bead.x*dir-end),dir,gilt);
        near=bead.x;
    }
    for(var k=0;k<9;k++){
        let j=f32(k);
        let tail=end+vec3f(.012*sin(j)+.018*sin(2.92*t-.54),-.039,.01*cos(j));
        let silkCord=fxTrail(origin,dir,end,tail);
        if silkCord.z<near{col+=vec3f(.48,.037,.009)*fxGlow(silkCord.x,.00165);}
    }
    for(var k=0;k<27;k++){
        let j=f32(k);
        let age=fract(.382*j+.67*t);
        let r=.394+age*(.095+.034*sin(j));
        let phi=half*(hash21(vec2f(72.,j))-.5)*1.97+.26*age;
        let pos=vec3f(fxRotate(phi)*vec2f(0,r),age*.203*sin(j*7.)) - vec3f(0,age*age*.225,0);
        let blade=vec3f(fxPolar(j+9.*age),sin(t+j))*.009;
        let w=fxTrail(origin,dir,pos-blade,pos+blade);
        if w.z<near{
            col+=vec3f(1.78,.41+.31*cos(j),.073)*fxGlow(w.x,.0034)*sin(age*3.14)*(.29+.71*open);
        }
    }
    return col;
}
fn effect(ro: vec3f, rd: vec3f, time: f32) -> vec3f {
    let e = 0.23 * (dpdx(rd) - dpdy(rd));
    return 0.5 * (shade(ro, normalize(rd+e), time) + shade(ro, normalize(rd-e), time));
}
