// Sword effect layer for the original dismounted rider. Coordinates are
// registered separately to the blade in every one of its eight drawings.
const {PNG}=require('pngjs')
const fs=require('node:fs')
const path=require('node:path')
const blades=[
  [66,79,82,104], [72,77,96,93], [69,81,84,102], [66,81,81,98],
  [79,99,97,111], [72,37,97,31], [101,97,124,111], [70,80,90,87]
]
const width=160,height=120
const shade=[0x91201e,0xce3521,0xfe601e,0xffad28,0xffec8e]
const out=path.join(__dirname,'../game/foot-fire.png')
function paint(){
  const flame=new PNG({width:width*8,height:height*8})
  for(const [pose,[ax,ay,bx,by]] of blades.entries()){
    const dx=bx-ax,dy=by-ay,n=Math.ceil(Math.hypot(dx,dy))
    for(let f=0;f<8;f++){
      const phase=Math.PI*f/4
      function dot(x,y,color){
        x=Math.round(x);y=Math.round(y)
        if(x<0||x>=width||y<0||y>=height)throw Error('Sword FX outside cell '+pose)
        const i=(f*height+y)*flame.width+pose*width+x
        flame.data.writeUInt32BE(color*256+255,i*4)
      }
      // Wind blows away from the sword guard. A hot core, cooler red
      // tips and a handful of embers move independently of the steel.
      for(let i=1;i<n;i++){
        const q=i/n,x=ax+q*dx,y=ay+q*dy
        const wave=Math.sin(phase-i*.92+pose)*.5+.5
        const gust=Math.cos(2*phase-i*.41)*.5+.5
        const rise=Math.floor((2+6*wave**2+2*gust)*Math.min(1,i/6))
        for(let j=rise;j>0;j--){
          const t=j/rise
          const patch=(j*.43+Math.sin(j*.58-i*.48+phase)*j*.22)
          dot(x+patch,y-j,shade[Math.min(4,Math.floor(4.85*(1-t)))])
          if(j<rise*.7)dot(x+patch-.9,y-j,shade[Math.ceil(4*(1-t))])
        }
        if(i%6===0){
          const age=(f+i)%8
          if(age<6)dot(x+3+age*.8,y-8-age,age<3?0xffcc5d:0xe25118)
        }
      }
      // The metal edge remains readable at all phases of the fire.
      for(let i=0;i<=n;i++){
        const x=ax+dx*i/n,y=ay+dy*i/n
        if(i<n-1){
          dot(x-dy/n,y+dx/n,0x625567)
          dot(x+dy/n,y-dx/n,0xffe28a)
        }
        dot(x,y,i%8<4?0xf8f6e5:0xc9d2df)
      }
    }
  }
  return flame
}
if(require.main===module)fs.writeFileSync(out,PNG.sync.write(paint()))
module.exports={paint}
