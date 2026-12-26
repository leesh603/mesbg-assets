// Pose order and 114 px baseline match band.png. Every source uses the same
// eight drawings: rest, stride, strike, recoil, brace, windup, follow, stride.
const {PNG}=require('pngjs')
const fs=require('node:fs')
const read=file=>PNG.sync.read(fs.readFileSync(__dirname+'/'+file))
const catalog={}
// Locate connected silhouettes, not equally spaced grid cells. Weapons often
// extend into the next cell and can overlap another bounding box.
function islands(src,rows){
  const {width:w,height:h,data}=src, tag=new Int32Array(w*h), list=[]
  let index=0
  for(let i=0;i<w*h;i++){
    if(tag[i]||data[4*i+3]<148)continue
    const stack=[i]
    let l=w,t=h,r=0,b=0,n=0
    index++
    while(stack.length){
      const j=stack.pop()
      if(tag[j]||!(data[4*j+3]>=148))continue
      tag[j]=index;n++
      const x=j%w,y=(j/w)|0
      l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y)
      stack.push(j-w,j+w)
      if(x>0)stack.push(j-1)
      if(x<w-1)stack.push(j+1)
    }
    if(n>2000)list.push({l,t,r,b,index,row:Math.floor((t+b)*rows/(2*h))})
  }
  return {tag,list:list.sort((a,b)=>a.row-b.row||a.l-b.l)}
}
const clamp=(x,min,max)=>Math.min(max,Math.max(min,x))
const anchored=[215,618,1032,1584,205,632,1027,1554]
function sample(src,tag,box,height,pivot,narrow){
  const {l,t,r,b,index}=box
  const pitch=Math.max((b+1-t)/height,(r-l+1)/149)
  pivot=clamp(Math.round(pivot),r-76*pitch,l+76*pitch)
  const frame=Buffer.alloc(160*120*4)
  const ink=[]
  for(let y=0;y<height;y++)for(let x=Math.max(-77,Math.floor((l-pivot)/pitch));x<=Math.min(76,Math.ceil((r-pivot)/pitch));x++){
    const dots=[]
    for(let j=0;j<4;j++)for(let k=0;k<4;k++){
      const a=Math.floor(pivot+(x+(k+.5)/4)*pitch)
      const b1=Math.floor(t+(y+(j+.5)/4)*(b+1-t)/height)
      const i=b1*src.width+a
      if(tag[i]===index){
        const [R,G,B]=[src.data[4*i],src.data[4*i+1],src.data[4*i+2]]
        dots.push([R,G,B,R+G*2+B])
      }
    }
    if(dots.length<6)continue
    dots.sort((a,b)=>a[3]-b[3])
    const mid=dots[Math.floor(dots.length*.52)]
    const same=dots.filter(v=>Math.abs(v[3]-mid[3])<115)
    const dst=4*((114-height+y)*160+80+x)
    for(let j=0;j<3;j++){
      const c=same.reduce((s,d)=>s+d[j],0)/same.length
      frame[dst+j]=clamp(Math.round(c*(narrow?1.34:1.16)-(narrow?16:10)),0,255)
    }
    frame[dst+3]=255
    ink.push(dst)
  }
  for(const i of ink)for(const j of [i+4,i-4,i-640,i+640]){
    if(!frame[j+3])frame.writeUInt32BE(0x100f1eff,j)
  }
  return frame
}
function sheet(file,names,heights){
  const src=read('art/field/'+file+'.png')
  const solo=names.length===1
  const {tag,list}=islands(src,solo?2:4)
  if(list.length!==names.length*8)throw Error(file+': '+list.length+' figures')
  names.forEach((name,row)=>{
    const boxes=list.slice(8*row,8*row+8)
    const scale=heights[row]/(boxes[0].b+1-boxes[0].t)
    const frames=boxes.map((box,j)=>{
      const h=clamp(Math.round((box.b+1-box.t)*scale),30,110)
      let pivot=(box.l+box.r)/2
      if(solo && !['knight','highKing','marshal','scoutHorse','whiteHorse'].includes(file)){
        pivot=anchored[j]*src.width/1774
      }else if(['footpike','orcPike','standard','woods','cross','hill','small','longbow','ranger2','lancer'].includes(name)){
        pivot=box.l+(box.r-box.l)*[.42,.46,.36,.52,.46,.47,.39,.52][j]
      }
      return sample(src,tag,box,h,pivot,!solo)
    })
    catalog[name]={frames,height:heights[row]}
  })
}
function load(){
  const original=read('game/band.png')
  const heights=[75,85,70,70,65,67,87,75,96,60,75,83,95,90,80,96,84,70,75]
  const keys=['captain','wraith','shield','bow','orc','orcBow','chief','gold','steed','goblin','brute','wargRider','troll','giant','mage','rider','king','round','uruk']
  keys.forEach((key,i)=>{
    const frames=Array.from({length:8},(_,j)=>{
      const frame=new PNG({width:160,height:120})
      PNG.bitblt(original,frame,160*j,120*i,160,120,0,0)
      return frame.data
    })
    catalog[key]={frames,height:heights[i]}
  })
  for(const [name,h] of Object.entries({ranger:75,prince:76,knight:96,spear:74,dwarf:61,elf:75,mace:82,axe:76,south:72,hood:73,grey:79,highKing:98,marshal:101,shieldLord:75,whiteHorse:96,scoutHorse:96,orcSpear:73,greenSpear:73,lady:75,sunSpear:73,forestBow:75}))
    sheet(name,[name],[h])
  sheet('soldiers',['footpike','orcPike','woods','hill'],[70,69,70,62])
  sheet('scouts',['ranger2','longbow','small','cross'],[73,75,51,71])
  sheet('wild',['wolf','eagle','spider','oak'],[57,79,58,95])
  sheet('horse',['lancer','blackHorse','horseBow','standard'],[106,96,96,104])
  sheet('leviathan',['dragon','firelord','mammoth','wyvern'],[93,102,100,83])
  sheet('rare',['bear','bat','water','camel'],[73,57,76,98])
  sheet('mounts',['goat','boar','cart','hare'],[91,86,86,72])
  return catalog
}
module.exports=load
