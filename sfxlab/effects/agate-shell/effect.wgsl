fn curl(t:f32)->f32{
    return smoothstep(-0.38,0.64,cos(1.45*t+0.34));
}

fn rollPhase(t:f32)->f32{
    let cycle=fract((t*1.45+0.34)/fxTau+0.5);
    return 2.0*fxTau*smoothstep(0.315,0.685,cycle);
}

fn guardian(p:vec3f,t:f32)->vec2f{
    let a=curl(t);
    let s=1.0-a;
    let spin=fxRotate(rollPhase(t));
    let u=vec3f(spin*p.xy,p.z);
    let armor=vec3f(u.x/(1.0+0.25*s),u.y+0.014*s,u.z);
    let band=round(armor.x/0.054);
    let g=abs(armor.x-0.054*band)-0.025;
    let hull=length(armor)-0.223;
    let lip=-0.022*s-u.y-0.231*a;
    let segment=max(max(hull,g),lip)-0.0023;
    let base=length(vec3f(p.x*0.86,p.y+0.027,p.z))-0.181;
    var hit=vec2f(segment,1);
    if base<hit.x {hit=vec2f(base,0);}
    let q=p-vec3f(0.251*s,-0.013*s,0);
    let skull=length(q*vec3f(1.07,1.04,1.0))-0.103;
    let nose=fxRod(q,vec3f(0.052,-0.014,0),vec3f(0.127,-0.078,0))-0.088+0.426*clamp(q.x,0.0,0.127);
    let snout=min(skull,nose);
    if snout<hit.x {hit=vec2f(snout,2);}
    let muzzle=length(q-vec3f(0.135,-0.083,0))-0.035;
    if muzzle<hit.x {hit=vec2f(muzzle,3);}
    let lens=vec3f(q.xy,abs(q.z))-vec3f(0.047,0.019,0.086);
    let eye=length(lens)-0.021;
    if eye<hit.x {hit=vec2f(eye,4);}
    let earL=vec3f(q.xy,abs(q.z))-vec3f(0.013,0.102,0.071);
    let flap=fxRotate(-0.56)*earL.xy;
    let ear=length(vec3f(flap.x,flap.y*0.41,earL.z))-0.034;
    if ear<hit.x {hit=vec2f(ear,5);}
    let offset=sign(p.x*p.z);
    let step=sin(t*9.37)*offset;
    let foot=vec3f(abs(p.x)-s*0.148,p.y+s*(0.155+0.023*step),abs(p.z)-0.092*s);
    let stride=fxRotate(0.44*step)*foot.xy;
    let paw=length(vec3f(stride.x,stride.y*0.59,foot.z))-0.053;
    if paw<hit.x {hit=vec2f(paw,2);}
    let nail=vec3f(foot.x-0.033*sign(p.x),foot.y+0.058,abs(foot.z)-0.016);
    let claw=length(nail*vec3f(0.59,1,1))-0.017;
    if claw<hit.x {hit=vec2f(claw,6);}
    let tailX=clamp(-p.x-0.178,0.0,0.204*s);
    let tailAt=vec3f(-0.178-tailX,-0.034-0.69*tailX,sin(4.6*t)*tailX*0.35);
    let tail=length(p-tailAt)-s*(0.056-0.223*tailX+0.004*sin(188.0*tailX));
    if tail<hit.x {hit=vec2f(tail,0);}
    return hit;
}

fn agate(p:vec3f,d:vec3f,n:vec3f,id:f32,t:f32)->vec3f{
    let light=normalize(vec3f(-0.51,0.76,0.62));
    let a=curl(t);
    let sun=0.46+0.59*max(0.0,dot(n,light));
    let shine=pow(max(0.0,dot(reflect(d,n),light)),33.0);
    let fres=pow(1.0-abs(dot(d,n)),3.0);
    let honey=vec3f(1.0,0.66,0.21);
    let blue=vec3f(0.09,0.47,0.72);
    let surface=fbm3(p*46.0);
    var col=vec3f(0.39,0.28,0.21)*(0.54+0.89*surface);
    if id==1.0 {
        let u=vec3f(fxRotate(rollPhase(t))*p.xy,p.z);
        let local=vec3f(u.x/(1.25-0.25*a),u.y+0.014*(1.0-a),u.z);
        let band=local.x/0.054;
        let q=fxFold(local.yz,12.0);
        let cell=vec2f(fract(band+0.5)-0.5,q.y*6.38);
        let swirl=fbm3(local*26.0);
        let ring=length(cell)+0.17*swirl;
        let scallop=0.5+0.5*sin(52.0*ring+1.67*q.z);
        let gem=mix(vec3f(0.028,0.074,0.19),blue,swirl+0.27*scallop);
        col=mix(gem,vec3f(0.71,0.93,0.89),0.64*pow(scallop,4.0));
        col+=honey*fxGlow(abs(cell.x)-0.458,0.029);
        col+=honey*0.68*fxGlow(ring-0.31,0.021)*a;
    }
    if id==2.0 {col=vec3f(0.62,0.34,0.22)*(0.58+0.73*surface);}
    if id==3.0 {col=vec3f(0.082,0.038,0.056);}
    if id==4.0 {col=honey*(0.13+1.63*fxGlow(length(n.xy)-0.69,0.21));}
    if id==5.0 {col=vec3f(0.73,0.32,0.19);}
    if id==6.0 {col=vec3f(0.91,0.74,0.48);}
    return col*sun+vec3f(0.89,0.94,1.0)*(0.73*shine+0.32*fres);
}

fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f{
    let a=curl(time);
    let jump=0.088*a*sin(time*7.97);
    let center=vec3f(0.066*a*sin(time*4.1),0.249+0.005*sin(18.74*time)+0.057*a+jump,0);
    let o=ro-center;
    let d=rd;
    let bound=boxRange(o,d,vec3f(-0.43,-0.302,-0.28),vec3f(0.43,0.289,0.28));
    var z=bound.x;
    var depth=5.0;
    let gold=vec3f(1.0,0.53,0.13);
    var col=fxFloor(ro,rd,gold*0.13,0.38);
    for(var i=0;i<175 && z<bound.y;i++){
        let p=o+z*d;
        let hit=guardian(p,time);
        if hit.x<0.00034 {
            let e=vec2f(0.00064,-0.00064);
            let n=normalize(e.xyy*guardian(p+e.xyy,time).x+e.yyx*guardian(p+e.yyx,time).x
                +e.yxy*guardian(p+e.yxy,time).x+e.xxx*guardian(p+e.xxx,time).x);
            col=agate(p,d,n,hit.y,time);
            depth=z;
            break;
        }
        z+=max(0.0003,0.52*hit.x);
    }
    for(var j=0;j<81;j++){
        let k=f32(j);
        let seed=hash21(vec2f(41,k));
        let f=fract(time*(1.1+0.41*seed)+hash21(vec2f(4,k)));
        let x=0.15*sign(sin(k*4.7))*(1.0-a)-(0.35+0.13*a)*f;
        let p=vec3f(x,0.021+(0.58+0.74*a)*f*(1.0-f)*seed,(hash21(vec2f(k,33))-0.5)*0.34);
        if dot(p-ro,rd)<depth {
            let dist=fxRay(p-ro,rd);
            col+=gold*fxGlow(dist,0.002+0.002*seed)*(1.0-f)*(0.47+a);
        }
    }
    return col;
}
