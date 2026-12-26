// One painted rider and mount per frame, registered to the breastbone.
// Preserve the same scale across the entire wing cycle and the attack.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs')
const src=PNG.sync.read(fs.readFileSync(path.join(__dirname,'../art/witchking_fellbeast.png')))
const sheet=new PNG({width:768,height:640})
const frames=[
  [24,3,665,485,370,303],[652,158,1526,479,1088,302],
  [15,531,648,1011,346,651],[664,549,1521,911,1091,776]
]
const palette=['0d0c19','1d1b2e','2d2b44','403d54','575269','706d82','9893a3','c8c4cf','efede8',
  '48252a','784439','a46a42','d39a69','ffd49f','861c20','d93416','f87527','ffba47','fff5b9']
  .map(s=>[0,2,4].map(i=>parseInt(s.slice(i,i+2),16)))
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
    sheet.data.set([...ink,255],4*((oy+y)*sheet.width+ox+x))
  }
})
module.exports=PNG.sync.write(sheet)
