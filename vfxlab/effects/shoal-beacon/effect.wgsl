fn pole(p:vec3f)->vec2f {
    let r=length(p.xz);
    let shaft=max(r-1.114+0.098*p.y,max(0.42-p.y,p.y-4.619));
    let balcony=max(r-1.193,abs(p.y-4.578)-0.139);
    let glass=max(r-0.712,abs(p.y-5.171)-0.557);
    let cage=fxFold(p.xz,10.0);
    let strut=max(length(cage.xy-vec2f(0.732,0))-0.046,abs(p.y-5.143)-0.573);
    let rail=max(length(cage.xy-vec2f(1.097,0))-0.033,abs(p.y-4.881)-0.216);
    let rim=length(vec2f(r-1.097,p.y-5.071))-0.039;
    let roof=max(0.623*r+p.y-6.318,5.674-p.y);
    let spike=fxRod(p,vec3f(0,6.23,0),vec3f(0,6.716,0))-0.047;
    let rock=fxFold(p.xz,13.0);
    let size=0.324+0.534*hash21(vec2f(rock.z,18.46));
    let base=max(r-1.86+0.293*p.y,p.y-size+0.213*abs(rock.y));
    var hit=vec2f(shaft,1.0);
    let brass=min(min(min(rim,rail),strut),min(balcony,spike));
    if(brass<hit.x){hit=vec2f(brass,2.0);}
    if(glass<hit.x){hit=vec2f(glass,3.0);}
    if(roof<hit.x){hit=vec2f(roof,4.0);}
    if(base<hit.x){hit=vec2f(base,5.0);}
    return hit;
}
fn effect(ro:vec3f,rd:vec3f,time:f32)->vec3f {
    let o=ro*10.694;
    var col=studio(rd);
    var end=100.0;
    let axis=fxPolar(1.173*time-2.031);
    if(rd.y< -0.0001){
        end=-o.y/rd.y;
        let q=o.xz+end*rd.xz;
        let r=length(q);
        let n=fbm(q*3.114+vec2f(1.37*time,-0.631*time));
        let foam=pow(0.5+0.5*cos(11.091*r+5.717*n+4.871*time),6.0);
        let mirror=pow(clamp(abs(dot(axis,q))/max(r,0.01),0.0,1.0),17.0);
        let sea=vec3f(0.017,0.223,0.449)*(0.643+n)+vec3f(0.398,0.838,0.994)*foam*n;
        col+=(sea+vec3f(0.912,0.521,0.087)*n*mirror)*(1.0-smoothstep(2.61,4.417,r+0.422*n));
    }
    let b=boxRange(o,rd,vec3f(-2,0,-2),vec3f(2,6.84,2));
    var s=b.x;
    for(var i=0;i<104 && s<min(end,b.y);i++){
        let p=o+rd*s;
        let h=pole(p);
        if(h.x<0.0023){
            end=s;
            let e=vec2f(0.004,-0.004);
            let n=normalize(e.xyy*pole(p+e.xyy).x+e.yxy*pole(p+e.yxy).x+e.yyx*pole(p+e.yyx).x+e.xxx*pole(p+e.xxx).x);
            let key=0.37+0.62*max(0.0,dot(n,normalize(vec3f(-0.66,0.584,0.588))));
            let wash=noise3(p*24.41);
            let red=vec3f(0.837,0.092,0.081);
            let white=vec3f(0.917,0.872,0.768);
            let stripe=select(red,white,fract(p.y*0.649)>0.5);
            col=stripe*(0.891+0.147*wash)*key;
            if(h.y==1.0){
                let q=fxFold(p.xz,5.0);
                let lamp=abs(fract(p.y*0.652)-0.748);
                if(abs(q.y)<0.137 && lamp<0.134){col=select(vec3f(0.19,0.103,0.057),vec3f(1.0,0.686,0.197),abs(q.y)<0.091 && lamp<0.101);}
            }
            if(h.y==2.0){col=fxBrass(n,rd,vec3f(0.593,0.399,0.16));}
            if(h.y==3.0){col=vec3f(1.0,0.729,0.237)*(0.749+0.681*abs(dot(n.xz,axis)));}
            if(h.y==4.0){col=fxBrass(n,rd,red);}
            if(h.y==5.0){col=fxBrass(n,rd,vec3f(0.158,0.226,0.287))*(0.731+0.317*wash);}
            break;
        }
        s+=0.73*h.x;
    }
    let lens=vec3f(0,5.173,0);
    let beam=boxRange(o-lens,rd,vec3f(-4.631,-1.02,-4.631),vec3f(4.631,1.02,4.631));
    let extent=min(end,beam.y)-beam.x;
    if(extent>0.0){
        let ds=extent/64.0;
        var light=0.0;
        for(var i=0;i<64;i++){
            let p=o+rd*(beam.x+ds*(f32(i)+0.5))-lens;
            let z=abs(dot(p.xz,axis));
            let width=0.224+0.158*z;
            let r=length(vec2f(p.y,dot(p.xz,vec2f(axis.y,-axis.x))));
            let cone=exp(-2.73*r*r/(width*width));
            light+=ds*cone*(1.0-smoothstep(1.043,4.526,z))*(0.573+0.417*noise3(p*4.7+time));
        }
        col+=vec3f(1.0,0.701,0.271)*light*1.53;
    }
    col+=vec3f(1.0,0.687,0.218)*fxGlow(fxRay(lens-o,rd),0.583)*0.41;
    for(var i=0;i<163;i++){
        let k=f32(i);
        let u=fract(time*0.853+0.618034*k);
        let q=fxPolar(k*5.131+0.542*time)*(2.88-1.39*u);
        let p=vec3f(q.x,0.023+u*(1.0-u)*(1.731+4.284*hash21(vec2f(k,9.3))),q.y);
        let m=fxTrail(o,rd,p,p+vec3f(-0.047*q.x,0.131-0.261*u,-0.047*q.y));
        if(m.z<end && m.x<0.447){col+=vec3f(0.337,0.816,1.0)*fxGlow(m.x,0.036)*sin(3.14159*u);}
    }
    // Three gulls ride the updraft around the lantern.
    for(var j=0;j<3;j++){
        let k=f32(j);
        let a=0.823*time+1.219*k;
        let q=fxPolar(a)*(2.617+0.33*sin(k*5.17+time));
        let center=vec3f(q.x,3.63+0.51*sin(2.247*time+k)+0.421*k,q.y);
        let wing=vec3f(cos(a),0,sin(a));
        let flap=sin(5.471*time+2.14*k);
        for(var side=0;side<2;side++){
            let axisWing=wing*select(-1.0,1.0,side==0);
            let bend=center+axisWing*0.226+vec3f(0,0.14+0.097*flap,0);
            let tip=center+axisWing*0.461+vec3f(0,0.184*flap+0.071,0);
            let link=fxTrail(o,rd,center,bend);
            let outer=fxTrail(o,rd,bend,tip);
            let gap=min(link.x,outer.x);
            if(link.z<end && gap<0.123){col+=vec3f(0.718,0.874,0.97)*exp(-gap*gap*1037.0);}
        }
    }
    return col;
}
