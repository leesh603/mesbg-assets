// Native sprite coordinates. Register the fittings to the eye and sword guard,
// independently of the wing pivots. The fourth pose stretches out for a bite.
const {PNG}=require('pngjs')
const poses=[
  {eye:[292,191],blade:[223,129,250,117]},
  {eye:[296,193],blade:[221,126,248,113]},
  {eye:[295,194],blade:[220,129,247,119]},
  {eye:[340,147],blade:[240,125,269,117]}
]
function pixels(sheet,ox,oy){
  function dot(x,y,rgb) {
    const i=4*((oy+y)*sheet.width+ox+x)
    sheet.data.writeUInt32BE(rgb*256+255,i)
  }
  function line(ink,x,y,...points){
    for(let i=0;i<points.length;i+=2) {
      const a=points[i],b=points[i+1]
      const n=Math.max(1,Math.abs(a-x),Math.abs(b-y))
      for(let j=0;j<=n;j++)dot(Math.round(x+(a-x)*j/n),Math.round(y+(b-y)*j/n),ink)
      x=a;y=b
    }
  }
  return {line,dot}
}
function armour(sheet,f,ox,oy) {
  const {eye:[x,y],blade:[gx,gy,tx,ty]}=poses[f]
  const {line,dot}=pixels(sheet,ox+x,oy+y)
  const dark=0x0c0b16, iron=0x242432, plane=0x424450, grey=0x747985,
        edge=0xbcc0bd, shine=0xfff0cb
  // Thin fluted brow and nose guard. The jaw and the throat stay exposed.
  if(f===3){
    for(let i=0;i<4;i++)line(iron,-11,-7+i,0,-6+i,9,-4+i,21,1+i)
    line(dark,-16,-8,-6,-6,1,-6,15,-3,23,1,24,5)
    line(iron,-14,-7,-6,-5,1,-5,16,-2,22,1)
    line(grey,-11,-6,-5,-4,1,-4,16,-1,22,2)
    line(edge,-7,-5,-3,-5,1,-5,15,-2,20,0)
    line(plane,-10,-5,-4,-3,3,-3,12,-1,21,2)
    line(dark,-12,-4,-4,-1,2,-2,12,0,23,4)
    line(plane,-12,-5,-5,-2,1,-3,11,-1,22,3)
    line(edge,-10,-4,-4,-2,2,-3,8,-1,15,0,22,3)
    line(shine,1,-3,4,-2)
    line(dark,-5,-1,-8,4,-2,2)
    line(grey,-5,-1,-7,3,-3,2)
    dot(-5,1,shine)
  }else{
    for(let i=0;i<5;i++)line(iron,-12,-14+i,-2,-10+i,4,-7+i,14,6+i)
    line(dark,-13,-18,-3,-12,2,-10)
    line(edge,-11,-16,-2,-11)
    line(plane,-10,-15,0,-9)
    line(dark,-15,-16,-5,-12,2,-9,8,-4,13,3,17,10,18,16)
    line(iron,-14,-15,-6,-11,1,-9,8,-3,15,7,17,13)
    line(plane,-13,-14,-5,-11,2,-8,8,-2,14,6,17,14)
    line(edge,-11,-14,-4,-11,2,-8,7,-4,10,0)
    line(grey,-9,-12,-1,-8,4,-5,11,3,16,11)
    line(iron,-10,-12,-4,-8,0,-7,7,-1,13,6,17,13)
    line(iron,-14,-11,-5,-6,2,-5,9,2,16,11)
    line(dark,-16,-10,-6,-4,2,-2,8,3,16,12,18,16)
    line(plane,-16,-11,-7,-6,2,-4,8,1,16,11)
    line(edge,-12,-9,-6,-6,1,-4,6,0,12,7,17,13)
    line(shine,-3,-5,1,-4,4,-2)
    line(grey,-8,-7,-5,-11)
    dot(-5,-8,shine)
    line(shine,12,7,15,10)
    line(dark,-6,-4,-9,3,-1,3)
    line(plane,-5,-4,-7,2,-2,2)
    line(edge,-6,-4,-8,2,-4,2)
    dot(-5,-1,shine)
  }
  // Narrow open eye slit beneath the brow.
  line(dark,-3,-1,1,-1,4,2)
  line(dark,-2,0,2,0)
  line(0xbc3a1e,-2,0,1,1)
  dot(0,0,0xffe597)
  const sword=pixels(sheet,ox,oy)
  for(let i=0;i<=tx-gx;i++){
    const v=i/(tx-gx),row=Math.round(gy+v*(ty-gy)),col=gx+i
    if(v<.9)sword.dot(col,row+1,0x414156)
    if(v<.7)sword.dot(col,row+2,0x161221)
    sword.dot(col,row,v<.88?0xabbac6:shine)
    if(v<.88)sword.dot(col,row-1,0xfff9dd)
  }
}
// 8 frames of flame on a separate clock. Emit along the upper cutting edge,
// leaving the cool steel visible below. Each flame bends into the slipstream.
function flames() {
  const out=new PNG({width:64*8,height:48*4})
  for(const [f,{blade:[gx,gy,tx,ty]}] of poses.entries()){
    for(let frame=0;frame<8;frame++){
      const {dot}=pixels(out,frame*64-212,f*48-92)
      const wave=frame*Math.PI/4
      const embers=[0x9f2116,0xe1370d,0xff7611,0xffc32e,0xfff9ac]
      const fire=new Map()
      function heat(x,y,n){
        const index=y*384+x
        if((fire.get(index)??-1)>=n)return
        fire.set(index,n)
        dot(x,y,embers[n])
      }
      function edge(x){return Math.round(gy+(ty-gy)*(x-gx)/(tx-gx))-2}
      for(let x=gx+1;x<tx;x++){
        const y=edge(x)
        heat(x,y,4)
        heat(x,y-1,2)
        if(x%3!==1)heat(x,y-2,1)
      }
      for(const [i,offset] of [3,8,13,19,24,27].entries()){
        const x=gx+offset,y=edge(x)
        const phase=wave*2+i*2.3
        const h=Math.round([6,10,7,13,8,5][i]+2*Math.sin(phase)+1.5*Math.cos(wave+i))
        for(let j=0;j<h;j++){
          const z=j/h
          const lean=Math.round(z*(3+Math.cos(wave+i))+Math.sin(phase+z*6)*z*1.7)
          const w=Math.floor(3.3*(1-z)**1.5)
          for(let k=-w;k<=w;k++){
            const col=x-lean+k
            if(col<=gx||col>=tx||y-j>edge(col))continue
            heat(col,y-j,Math.max(0,4-Math.floor(z*4.5+Math.abs(k)*.96)))
          }
        }
        if(i%2){
          const t=(frame+i*3)%8
          if(t<6)heat(x-3-t,y-9-t,3-Math.floor(t/2))
        }
      }
    }
  }
  return PNG.sync.write(out)
}
module.exports={armour,flames}
