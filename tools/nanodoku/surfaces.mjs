// Bake a deterministic 4 x 2 RGB atlas. Node 22+, no native libraries.
import {writeFileSync} from 'node:fs';
import {crc32, deflateSync} from 'node:zlib';
const {abs, floor, sin, cos, min, max, exp, hypot, atan2} = Math;
const side = 384, width = side*4, height = side*2;
const clamp = t => max(0,min(1,t));
const smooth = t => t*t*(3-2*t);
function hash(i,j) {
  let n = Math.imul(i,1597334677) ^ Math.imul(j,3812015801);
  n = Math.imul(n^(n>>>16),2246822519);
  return ((n^(n>>>13))>>>0)/4294967296;
}
const mix=(a,b,t)=>a+t*(b-a);
function noise(x,y) {
  const i=floor(x),j=floor(y),u=smooth(x-i),v=smooth(y-j);
  return mix(mix(hash(i,j),hash(i+1,j),u),mix(hash(i,j+1),hash(i+1,j+1),u),v);
}
function cloud(x,y) {
  let n=0;
  for(let f=1;f<=32;f*=2) n+=(noise(f*x,f*y)-.5)/f;
  return n;
}
const band=(x,w)=>exp(-(x*x)/(w*w));
function crystal(x,y) {
  let first=9,second=9,facet=0;
  const i=floor(x),j=floor(y);
  for(let r=j-1;r<=j+1;r++)for(let c=i-1;c<=i+1;c++){
    const d=hypot(c+.14+.72*hash(c,r)-x,r+.14+.72*hash(c+12,r)-y);
    if(d<first){second=first;first=d;facet=hash(c-15,r+10);}
    else second=min(second,d);
  }
  return [second-first,facet];
}
// Shadows, midtones and specular highlights for each region.
const ramps=[
  [0x087c87,0x55e1cd,0xecffff], [0x8a3214,0xf1874b,0xffead2],
  [0x452077,0xa87bef,0xf8dfff], [0xa0590b,0xffc13b,0xfff6c3],
  [0x064c9f,0x278fe8,0xc0faff], [0x951d52,0xf66396,0xffe4ea],
  [0x286536,0x8adb53,0xeaffe1], [0x384560,0xa7b3c2,0xffffff],
];
function finish(id,x,y){
  const grain=hash(floor(x*side),floor(y*side))-.5;
  const a=x+.56*y;
  const light=.1*(1-x-y)+.13*band(a-.31,.22);
  if(id===1||id===3||id===7){
    // Lathe rings for copper, long brushed striations for gold and titanium.
    const r=hypot(x-.5,y-.5),theta=atan2(y-.5,x-.5);
    const stroke=id===1?r:y+.15*x;
    const brushing=noise(x*6,stroke*255)-.5;
    const glint=id===1 ? .21*cos(2*theta+.8)+.08*cos(4*theta):.26*band(a-.46,.14)-.18*band(a-.8,.12)+.19*band(a-1.23,.13);
    return .51+glint+.12*brushing+.045*grain+light*.55;
  }
  const n=cloud(x*3+id,y*3);
  if(id===4){
    // A refracted caustic web with secondary ripples.
    const u=x*4+.26*sin(y*10+x*4)+.14*sin(y*18-x*9);
    const v=y*4+.27*cos(x*9+y*5)+.12*sin(x*22+y*11);
    const [d]=crystal(u,v);
    return .41+.18*n+.14*band(d,.22)+.29*band(d,.056)+light+.017*grain;
  }
  if(id===0||id===2){
    const ice=id===0;
    const [d,facet]=crystal(3.4*x+(ice ? .21*n:0),3.6*y+(ice ? .27*n:0));
    const [d2,f2]=crystal(6*x+3,6*y);
    const fractures=ice ? .27*band(d,.024)+.11*band(d2,.017):.08*band(d,.04);
    return .5+light+fractures+.23*(facet-.5)+.13*(f2-.5)+.19*n+.028*grain;
  }
  if(id===6){
    const t=34*hypot(x+.12,y-.27)+6*n;
    return .51+light+.09*sin(t)+.08*cos(2.15*t)+.08*n+.02*grain;
  }
  // Rose quartz
  const vein=cloud(2*x+.4*n,1.6*y)+y-x*.6-.12;
  return .5+light+.22*n+.23*band(vein,.045)+.025*grain;
}
const pixels=Buffer.alloc((width*3+1)*height);
for(let y=0;y<height;y++)for(let x=0;x<width;x++){
  const id=floor(y/side)*4+floor(x/side);
  const t=clamp(finish(id,x%side/side,y%side/side))*2;
  const k=t>=1?1:0, ramp=ramps[id];
  for(let c=0;c<3;c++){
    const channel=i=>(ramp[i]>>>(16-8*c))&255;
    pixels[y*(width*3+1)+1+3*x+c]=Math.round(mix(channel(k),channel(k+1),t-k));
  }
}
const word=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b;};
function chunk(tag,bytes){
  const payload=Buffer.concat([Buffer.from(tag),bytes]);
  return Buffer.concat([word(bytes.length),payload,word(crc32(payload))]);
}
writeFileSync(process.argv[2]??'surfaces.png',Buffer.concat([
  Buffer.from('89504e470d0a1a0a','hex'),
  chunk('IHDR',Buffer.concat([word(width),word(height),Buffer.from([8,2,0,0,0])])),
  chunk('IDAT',deflateSync(pixels,{level:9})),chunk('IEND',Buffer.alloc(0)),
]));
