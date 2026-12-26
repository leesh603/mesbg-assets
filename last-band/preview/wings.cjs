// One painted rider and mount per frame, registered to the breastbone.
// Preserve the same scale across the entire wing cycle and the attack.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs')
const src=PNG.sync.read(fs.readFileSync(path.join(__dirname,'../art/witchking_fellbeast.png')))
const {armour}=require('./fell-gear.cjs')
const sheet=new PNG({width:768,height:640})
const frames=[
  [24,3,665,485,370,303],[652,158,1526,479,1088,302],
  [15,531,648,1011,346,651],[664,549,1521,911,1091,776]
]
const palette=['0d0c19','1d1b2e','2d2b44','403d54','575269','706d82','9893a3','c8c4cf','efede8',
  '48252a','784439','a46a42','d39a69','ffd49f','861c20','d93416','f87527','ffba47','fff5b9']
  .map(s=>[0,2,4].map(i=>parseInt(s.slice(i,i+2),16)))
// Per-material ramps preserve the original value clusters and silhouette.
const membrane=[0x0d0c19,0x1c1828,0x342c38,0x52434a,0x776362,0x9f8775,0xc3b19a,0xd8d7d1,0xf4efe1]
const hide=[0x0d0c19,0x1b192a,0x2a293d,0x414358,0x63657a,0x86899a,0xb4b6bd,0xd3d6d4,0xfff4d8]
const ribs=[0x0d0c19,0x1e192a,0x38313b,0x57474b,0x826b5e,0xb29979,0xdfc19c,0xefe0c8,0xfff4da]
// Masks follow each wing's trailing edge, including the far wing and the
// negative space between the tucked wing and tail during the downstroke.
const wings=[
  [[43,13,243,13,227,97,189,110,172,110,189,150,169,133,147,145,113,164,40,160]],
  [[12,75,160,75,183,137,157,141,131,154,18,176],
   [228,133,280,92,380,94,380,160,289,153,252,134,231,138]],
  [[35,306,44,228,114,192,123,187,143,157,159,143,183,135,189,148,170,184,144,220,153,294,70,318],
   [191,185,216,172,224,162,249,185,277,244,270,315,186,315,197,219]],
  [[0,41,159,41,195,113,181,112,194,149,150,133,114,138,0,142],
   [139,53,279,53,237,102,195,98,178,104]]
]
function inside(x,y,points) {
  let odd=false
  for(let i=0,j=points.length-2;i<points.length;j=i,i+=2){
    const ax=points[i],ay=points[i+1],bx=points[j],by=points[j+1]
    if((ay>y)!==(by>y) && x<ax+(y-ay)*(bx-ax)/(by-ay))odd=!odd
  }
  return odd
}
function material(f,x,y) {
  if(wings[f].some(p=>inside(x,y,p)))return membrane
  if(inside(x,y,[182,185,194,156,207,159,224,171,209,183]))return ribs
  if((x<182 && y>=139) || (x>225 && y>132) || y>182)return hide
}
frames.forEach(([left,top,right,bottom,cx,cy],frame)=>{
  const ox=(frame%2)*384,oy=Math.floor(frame/2)*320
  for(let y=0;y<320;y++)for(let x=0;x<384;x++){
    const rgb=[0,0,0]
    let n=0
    for(let sy=-1;sy<=1;sy++)for(let sx=-1;sx<=1;sx++){
      const a=Math.round(cx+(x-192)*2.5+sx),b=Math.round(cy+(y-152)*2.5+sy)
      if(a<left||a>right||b<top||b>bottom)continue
      // The far wing tip and the other pose's muzzle overlap in X only.
      if(frame===0&&a>=652&&b<330 || frame===1&&a<=665&&b>330)continue
      const index=(b*src.width+a)*4
      if(src.data[index+3]<145)continue
      for(let j=0;j<3;j++)rgb[j]+=src.data[index+j]
      n++
    }
    if(n<3)continue
    let best=Infinity,ink
    for(const color of palette){
      const d=color.reduce((sum,v,k)=>sum+(rgb[k]*1.1/n-v)**2,0)
      if(d<best){best=d;ink=color}
    }
    const ramp=material(frame,x,y),tone=palette.indexOf(ink)
    const at=4*((oy+y)*sheet.width+ox+x)
    if(ramp && tone<9)sheet.data.writeUInt32BE(ramp[tone]*256+255,at)
    else sheet.data.set([...ink,255],at)
  }
  armour(sheet,frame,ox,oy)
})
module.exports=PNG.sync.write(sheet)
