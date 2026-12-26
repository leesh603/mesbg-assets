// Register to the saddle, not to the moving wing tips. The mounted
// sprite shares the foot Witch-king's pixels from the existing atlas.
const fs=require('node:fs'),path=require('node:path'),{PNG}=require('pngjs')
const read=file=>PNG.sync.read(fs.readFileSync(path.join(__dirname,file)))
const beast=read('../art/witchking_fellbeast.png')
const band=read('../game/band.png')
const sheet=new PNG({width:640,height:448})
const frames=[
  [12,6,633,461,394,271],[636,169,1523,477,1130,271],
  [10,591,650,1000,384,621],[669,552,1526,883,1135,701]
]
const ramp=[0x100f1eff,0x1d1c2dff,0x343345ff,0x4b495aff,0x676477ff,
  0x8b8896ff,0xb2afaeff,0xe5dccbff,0xffeedaff]
function render(i,[l,t,r,b,cx,cy]){
  const ox=(i%2)*320+160,oy=Math.floor(i/2)*224+101
  const put=(x,y,rgba)=>sheet.data.writeUInt32BE(rgba,4*((oy+y)*sheet.width+ox+x))
  for(let y=-100;y<122;y++)for(let x=-159;x<159;x++){
    let n=0,light=0,warm=0
    for(let v=-1;v<=2;v++)for(let u=-1;u<=2;u++){
      const a=Math.round(cx+x*3.35+u),h=Math.round(cy+y*3.35+v)
      if(a<l||h<t||a>r||h>b)continue
      const k=(h*beast.width+a)*4
      if(beast.data[k+3]<150)continue
      light+=beast.data[k+1]
      warm+=beast.data[k]-beast.data[k+2]
      n++
    }
    if(n<4)continue
    const tone=Math.max(0,Math.min(8,Math.round((light/n-14)/20)))
    put(x,y,warm/n>36?0xb43b2bff:ramp[tone])
  }
  // Bent knee, greave and toe, behind the blade on the saddle's near side.
  const leg=[
    '  000000000',' 01233332100','012346754210','012234543210',
    ' 0112222110',' 001343210',' 012564310',' 01233210',
    ' 01343210',' 01222100',' 0133210',' 0122110',
    ' 01121100',' 0134322100',' 01234554310',' 00112222210','  000000000'
  ]
  leg.forEach((row,y)=>[...row].forEach((digit,x)=>{
    if(digit!==' ')put(x+2,y+11,ramp[Number(digit)])
  }))
  // Sit the existing fighter astride the saddle. Trim the standing feet
  // along the hem, preserving the blade and hanging flail.
  for(let y=28;y<110;y++)for(let x=46;x<112;x++){
    const blade=y<=106&&Math.abs(x-(64+(y-79)*.7))<3.2
    const hem=91+Math.max(0,11-Math.abs(x-71))+(x%5<2?2:0)
    if(y>hem&&!blade&&(x<96||y>106))continue
    const rgba=band.data.readUInt32BE(4*((120+y)*band.width+x))
    if(rgba&255)put(x-79,y-84,rgba)
  }
}
frames.forEach((box,i)=>render(i,box))
module.exports=PNG.sync.write(sheet)
