// Build locomotion separately so attack and portrait frames keep their pivots.
// Both players sample the same atlas at 16 evenly spaced points per stride.
const fs=require('node:fs')
const {PNG}=require('pngjs')
const band=PNG.sync.read(fs.readFileSync(__dirname+'/game/band.png'))
const atlas=new PNG({width:160*17,height:240})
const ink=0x100f1e
const gold=[0x4f302d,0xa4621d,0xd69430,0xffdf84]
const shadowGold=[0x2e1c25,0x754536,0xa4621d,0xf6be53]
const ivory=[0x939eb1,0xf1c58a,0xffe1ae,0xfff9e9]
const grey=[0x323246,0x4b4e64,0x939eb1,0xf1c58a]
const tau=Math.PI*2
const round=Math.round
function paint(index,riding){
  const phase=index/16,theta=tau*phase
  const ox=160*index,oy=riding?120:0
  const standing=index===16
  const bob=standing?0:round(Math.cos(2*theta)*(riding ? .68:1.15))
  function dot(x,y,col){
    if(x<0||x>=160||y<0||y>=120)throw Error('stride overflow')
    atlas.data.writeUInt32BE(col*256+255,4*((oy+y)*atlas.width+ox+x))
  }
  // Tapered pixel strokes with a one-dot border and directional highlights.
  function stroke(a,b,r,s,col) {
    const [x,y]=a,dx=b[0]-x,dy=b[1]-y
    const length=Math.max(1,Math.hypot(dx,dy))
    for(let i=0;i<=length+1;i++){
      const t=Math.min(1,i/length),radius=r+(s-r)*t
      const u=round(x+dx*t),v=round(y+dy*t)
      for(let j=-Math.ceil(radius);j<=radius;j++)
        for(let k=-Math.ceil(radius);k<=radius;k++)
          if(k*k+j*j<=radius*radius)dot(u+k,v+j,col)
    }
  }
  function segment(a,b,r,s,colors){
    stroke(a,b,r+1,s+1,ink)
    stroke(a,b,r,s,colors[0])
    stroke([a[0],a[1]-1],b,r-.7,s-.7,colors[1])
    const off=p=>[p[0]-1,p[1]-1]
    stroke(off(a),off(b),r-1.4,s-1.3,colors[2])
    stroke(off(a),[round((a[0]+b[0])/2)-1,round((a[1]+b[1])/2)-1],.65,.6,colors[3])
  }
  // The support foot travels backwards at the actor's exact ground speed.
  // Only the returning foot rises and swings ahead.
  function step(offset,reach,clearance){
    const t=(phase+offset)%1
    if(t<.5)return {x:reach*(1-4*t),h:0}
    const swing=(t-.5)*2
    return {x:-reach*Math.cos(swing*Math.PI),h:Math.sin(swing*Math.PI)*clearance}
  }
  function boot(near){
    const p=step(near ? .5:0,14.5,8)
    const hip=[near?77:85,82+bob]
    const ankle=[round(80+p.x),round(109-p.h)]
    const knee=[round(hip[0]*.52+ankle[0]*.48+2+.83*p.h),round(95+bob-p.h*.49)]
    const metal=near?gold:shadowGold
    segment(hip,knee,5,4,grey)
    segment(knee,ankle,4,2.8,metal)
    segment([knee[0],knee[1]-2],[knee[0]+1,knee[1]],3,3,metal)
    segment(ankle,[ankle[0]+5,ankle[1]+2],3.6,2,metal)
    stroke([ankle[0]-2,ankle[1]+4],[ankle[0]+6,ankle[1]+4],.8,.8,ink)
  }
  function hoof(near,front){
    // Four beats, with each hind hoof leading its fore hoof by a quarter.
    const p=step((near?0:.5)+(front ? .25:0),19,front?10:7)
    const x=front?98:61
    // Overlap is defined by the narrow contour, never a different coat.
    const coat=ivory
    if(standing){p.x=near?-5:4;p.h=0}
    const root=[x,83+bob]
    const joint=[round(x+p.x*.53+(front?1:-4)+p.h*(front ? .9:.4)),round(95+bob-p.h*.6)]
    const fetlock=[round(x+p.x),round(106-p.h)]
    const toe=[fetlock[0]+3,fetlock[1]+5]
    segment(root,joint,5.6,3.4,coat)
    segment(joint,fetlock,3,2.3,coat)
    stroke(joint,joint,3.0,3.0,coat[2])
    stroke([joint[0]-1,joint[1]-1],joint,1,1,coat[3])
    segment(fetlock,[toe[0]-1,toe[1]-2],2.8,2.6,coat)
    stroke(fetlock,fetlock,2.2,2.2,coat[2])
    segment([toe[0]-2,toe[1]-1],[toe[0]+3,toe[1]],3,2.1,shadowGold)
    stroke([toe[0]-4,toe[1]+2],[toe[0]+4,toe[1]+2],.5,.5,ink)
  }
  function copy(accept,dx=0,dy=bob){
    const row=riding?8:7
    for(let y=0;y<115;y++)for(let x=30;x<127;x++){
      if(!accept(x,y))continue
      const src=4*((row*120+y)*band.width+x)
      if(band.data[src+3])dot(x+dx,y+dy,band.data.readUInt32BE(src)>>>8)
    }
  }
  if(riding){
    hoof(false,false);hoof(false,true)
    // Tail, then near-side limbs, with the barding over their roots.
    copy((x,y)=>x<53&&y>=74,-round(2*Math.sin(theta)))
    hoof(true,false);hoof(true,true)
    copy((x,y)=>y<83||x<56&&y<89||x>=66&&x<89&&y<92||x>=98&&y<89)
  }else{
    copy((x,y)=>x<=65&&y>=72&&y<108&&(y<103||x<63),-1-round(Math.sin(theta)))
    stroke([70,82],[78,98],7,6,ink)
    stroke([70,82],[78,98],6,5,0x323246)
    boot(false);boot(true)
    copy((x,y)=>y<72||y<88&&x>60||x>=76&&x<91&&y<90)
    // Low guard. The point follows the weight transfer without a high swing.
    const tip=[89+round(2*Math.cos(theta)),106+bob+round(Math.sin(theta)*2)]
    stroke([69,85+bob],tip,3.1,1.2,ink)
    stroke([69,85+bob],tip,2,.4,0x939eb1)
    stroke([70,84+bob],[tip[0],tip[1]-1],1.3,.5,0xe1e9ee)
    stroke([66,87+bob],[72,81+bob],1.4,1.4,ink)
    stroke([66,87+bob],[72,81+bob],.8,.8,0xffdf84)
  }
}
for(let i=0;i<16;i++){paint(i,false);paint(i,true)}
// A matching planted stance avoids a colour flash at stop and start.
paint(16,true)
fs.writeFileSync(__dirname+'/game/stride.png',PNG.sync.write(atlas))
