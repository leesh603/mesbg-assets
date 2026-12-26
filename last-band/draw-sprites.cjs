// Original 3/4-view pixel sprites. Run with Node and pngjs; the game uses the baked atlas.
// Each cell is 64x48. Origin on the ground between the boots at (32,44).
const {PNG} = require('pngjs')
const fs = require('node:fs')
const sheet = new PNG({width:64*9,height:48*7})
const ink = '100f1a'
const steel = ['252639','44495d','767e91','aebac8','f7f5e6']
const iron = ['241d28','49363a','775956','a68a72','dec4a2']
const wood = ['2d1d21','63362a','a8592d','e89e4a','ffdf85']
const cloth = [
  ['10183f','142e75','214fae','4385df','93d8ff'],
  ['0e0c18','201d30','393349','584966','91829c'],
  ['17172d','24253e','383c5b','565e80','8e9fc0'],
  ['141a24','212e3e','33485c','506880','8eaec0'],
  ['281d22','482d2b','754039','ad664b','e4a26a'],
  ['271b22','513229','8c5331','c4864e','f4c988'],
  ['2c101d','651424','ac222b','ee4935','ffaf65']
]
for(let row=0;row<7;row++) for(let f=0;f<9;f++){
  const prince=row===0, king=row===1, evil=row>=4, chief=row===6, bow=row===3||row===5
  const wind=f===4, thrust=f===5, low=f===6, hurt=f===7, guard=f===8
  const step=f===2||f===3, breathe=f===1
  const metal=evil?iron:steel
  const palette={'#':ink,'@':'06050d','*':'fffbe6','!':'ff4d1e'}
  function ramp(keys,colors){[...keys].forEach((c,i)=>palette[c]=colors[i])}
  ramp('12345',metal);ramp('abcde',cloth[row]);ramp('pqrst',wood)
  ramp('hijkl',evil?['33221b','524528','878043','c2b568','f0df91']:['301925','71372a','b76338','ec9659','ffdda2'])
  const points=new Map()
  function put(x,y,c){
    x=Math.round(x);y=Math.round(y)
    if(c===' '||c==='.')return
    if(x<=-32||x>=31||y<=-10||y>=37)throw Error('outside sprite cell')
    points.set((y+10)*64+x+32,c)
  }
  function sprite(x,y,rows){
    rows.forEach((r,j)=>[...r].forEach((c,i)=>put(x+i,y+j,c)))
  }
  function line(x,y,u,v,c,w=1){
    const n=Math.max(1,Math.abs(u-x),Math.abs(v-y))
    for(let j=0;j<=n;j++)for(let a=0;a<w;a++)for(let b=0;b<w;b++)
      put(x+(u-x)*j/n+a-Math.floor(w/2),y+(v-y)*j/n+b-Math.floor(w/2),c)
  }
  function limb(x,y,u,v,dark=false){
    line(x,y,u,v,'#',6);line(x,y,u,v,'1',5);line(x,y-1,u,v-1,dark?'2':'3',3)
    line(x-1,y-1,u-1,v-1,dark?'3':'4')
  }
  const sink=Number(step||breathe)+Number(guard||low)+2*Number(thrust)
  const x=thrust?4:low?3:wind?-2:hurt?-3:0, y=sink+(evil&&!chief?2:0)
  const hx=x+(evil?3:1), hy=y-(king?2:prince||chief?1:0)
  // Trailing cloth uses staggered bands with slashed edges.
  const end=king?30:prince||chief?28:evil?22:26
  for(let j=10;j<end;j++){
    const fall=j-10, wave=Math.round(Math.sin((j+f*3)*.42)*1.4)
    const tail=-6-Math.floor(fall*(king?.8:.52))+wave-(step||thrust?3:0)
    for(let i=tail;i<=1;i++){
      const fold=(i+Math.floor(fall*.52)+36)%7
      if(j>end-4&&fold<j-end+4)continue
      put(x+i,y+j,i===tail?(prince?'4':'a'):('abccbaa'[fold]))
    }
  }
  if(chief){
    line(x-6,y+20,x-9,y-2,'p',3);line(x-6,y+20,x-9,y-2,'s')
    sprite(x-21,y-1,['.........ccs','...ccccddcdc','cddcccccbbbc','.cbbcdctccbc','..bccctttccc','.bccctctctcc','cccbbcctcccb','..bbbccccbbb','.bb..bcbb..b','.....b'])
    put(x-9,y-3,'t')
  }
  if(bow){
    line(x-6,y+17,x-10,y+6,'p',5)
    for(let i=0;i<3;i++){
      line(x-9+i*2,y+9,x-12+i*2,y+2,'s')
      line(x-12+i*2,y+3,x-13+i*2,y+1,'4')
    }
  }
  // Feet stay on a common baseline. Walking alternates the passing leg.
  for(const side of [1,-1]){
    const back=side===1
    const foot=side*(step?(f===2?2:7):thrust?9:5)+(step?1:0)
    const lift=step&&((f===2)===back)?2:0
    const knee=foot+(back?1:2)
    limb(x+side*3,20+sink,knee,26-lift,back)
    limb(knee,26-lift,foot,31-lift,back)
    sprite(foot-2,29-lift,['#3321','#2111','#3422.','.231113.','12222221','########'])
    sprite(knee-2,24-lift,['.2321','34532','23211','.11'])
  }
  sprite(x-6,y+9,[
    '..11aaaa111','a23332111122a','134432234321a','1233213432111',
    'a122abcdeba11','a112abccbaa11','a1211abbaa211','ab1231112321a',
    'abbb111112aaa','ppqrrpppstspp','11211111srs11','bbccbaa11aaab',
    'bccbbbaa1aabc','cdcbacba1aaac','cbbaaacaa1abc','baa..aba.1.ab'])
  if(prince||row===2) sprite(x-1,y+11,prince?
    ['cc45ccc','cc554c5','cccc455','c55555c','cc444cc','ccddcdc']:
    ['...4...','..454..','.4.4.4.','..545..','...4...','..434..'])
  if(king)for(let i=-5;i<=5;i+=2)line(x+i,y+17,x+i*1.5-2,y+27+(i+6)%4,i%3?'b':'a',2)
  // Far arm with shield, flail or drawn bow.
  const hand=x+(thrust?(king?9:12):guard?9:7), arm=y+(thrust?19:17)
  if(!bow)limb(x+4,y+11,hand,arm,true)
  if(prince||row===2){
    sprite(hand-3,arm-5,[
      '....554','..452ab54','452bcccc34','42bcceccb4','3abc5cc5b3',
      '3ab55c55b3','3abcc55ba3','.3a5555a3','.3abbcca3','..3abb13',
      '..3abb13','...3aa3','....33','....3'])
  }
  if(king){
    line(hand-2,arm+1,hand+6,arm-2,'1',3);line(hand,arm,hand+6,arm-2,'4')
    const tip=hand+(thrust?9:8)+(breathe?1:0)
    const drop=arm+(thrust?2:8)
    line(hand+6,arm-2,tip,drop,'1',2)
    for(let j=0;j<=8;j+=2)put(hand+6+(tip-hand-6)*j/8,arm-2+(drop-arm+2)*j/8,'4')
    sprite(tip-4,drop-3,['....4','.4.252.4','..33432','.2453212','531342113','..21122','.3.212.3','....1'])
  }
  if(bow){
    const aiming=wind||thrust
    const tx=x+(aiming?17:14), ty=y+(aiming?12:16)
    const string=wind?x:thrust?x+6:x+2
    limb(x+4,y+11,tx-1,ty,true)
    for(const sign of [-1,1]){
      line(tx-6,ty+sign*12,string,ty,'4')
      line(tx-6,ty+sign*12,tx-1,ty+sign*7,'q',3)
      line(tx-6,ty+sign*12,tx-1,ty+sign*7,'t')
      line(tx-1,ty+sign*7,tx+1,ty,'r',3)
      line(tx-1,ty+sign*7,tx+1,ty,'s')
    }
    if(!low&&!hurt){
      line(string-2,ty,tx+6,ty,'s')
      sprite(tx+5,ty-1,['4','554','4'])
    }
  }
  // Faces and headgear.
  const heads=[
    ['...hiiiiih','..ijjjijjih','.ijiijihiji','hjjihhkllki','ijihhkllklk','iihhkjhhkjh','ihihik#lk#k','hiihhjklljk','ihiihijhhji','hiihhhiijih','hhihahhhhaa'],
    ['.....4','.....4','.....43','..3..43..3','..23.53.23','3.34243232','2334455432','.243111232','.12@@3@@2','.12@@4@@2','.12@@3@@1','.11@@2@@1','..1@@1@@','..aa@@@a'],
    ['...3443','..3454432','.345345432','2344354432','3454344432','2223454321','12#1222111','12##k#kh1','121#ijji1','.121###1'],
    ['...3443','..3454432','.345345432','2344354432','3454344432','22234543211','12#jkllkj','12#ih#kh#','121ikkklj','.121jhhj'],
    ['...2332','..2343322','.234343211','2334343321','3233432321','1322321211','12h#k1k#h','12ijj1jjk','121jkkji1','.111hh11'],
    ['...bccbb','..cddccbb','.cdccddcbb','bcdcbbccbb','bccbhhhccb','bcahijjhhb','bca@skjs@a','bbahjkkji','abahiillj','.baahiji'],
    ['..23332','.23444332','2333433321','3233432321','1323432211','1212312111','12h!h1h!h','12ijk1jji','121jkkji1','.111hh11']
  ]
  sprite(hx-5,hy+(king?-4:0),heads[row])
  if(chief) sprite(hx-8,hy-2,['5.............5','4.............4','34...........43','.34.........43','..32.......23'])
  // Near arm. Weapon arcs from a high wind-up through a horizontal strike.
  const gx=x+(bow?(wind?0:thrust?6:2):wind?-5:thrust?7:low?8:guard?1:evil?2:-5)
  const gy=y+(bow?(wind||thrust?12:17):wind?4:thrust?14:low?21:guard?16:18)
  limb(x-6,y+12,x-7,y+16)
  limb(x-7,y+16,gx,gy)
  sprite(x-10,y+9,['..34543','.3454432','345332111','23211121','1323432','.23212'])
  if(evil&&!bow)sprite(x-10,y+8,['.4...4','..4..3','.232332','3..3'])
  if(!bow){
    const dx=wind?13:thrust?16:low?12:hurt?-11:guard?11:evil?13:-5
    const dy=wind?-9:thrust?-1:low?9:hurt?-7:guard?-13:evil?7:-16
    const px=Math.round(-dy/Math.hypot(dx,dy)), py=Math.round(dx/Math.hypot(dx,dy))
    const reach=king&&!thrust?1.2:1
    const sx=gx+dx*.21, sy=gy+dy*.21
    const ex=gx+dx*reach, ey=gy+dy*reach
    line(gx-dx*.17,gy-dy*.17,sx,sy,'q',2)
    line(sx,sy,ex,ey,king?'!':'3',evil?4:3)
    line(sx,sy,ex,ey,king?'s':'5',2)
    line(sx-px,sy-py,ex,ey,king?'t':'4')
    if(king){
      for(let i=0;i<5;i++){
        const a=.27+i*.18
        const ox=gx+dx*a,oy=gy+dy*a
        line(ox,oy,ox-2,oy-2-(i+f)%3,'!')
        line(ox,oy,ox-1,oy-2,'s')
      }
      line(sx,sy,ex,ey,'*')
    }
    line(sx-px*3,sy-py*3,sx+px*3,sy+py*3,'p',3)
    line(sx-px*3,sy-py*3,sx+px*3,sy+py*3,king?'4':'s')
  }
  sprite(gx-2,gy-2,['.343','34532','23221','.111'])
  const out=new Map()
  for(const [i,c] of points){
    for(const n of [i-1,i+1,i-64,i+64])out.set(n,'#')
  }
  for(const [i,c] of points)out.set(i,c)
  for(const [i,c] of out){
    if(i<0||i>=64*48||i%64===0||i%64===63||!palette[c])throw Error([row,f,i,c])
    const dest=((row*48+(i>>6))*sheet.width+f*64+i%64)*4
    sheet.data.writeUInt32BE(parseInt(palette[c]+'ff',16),dest)
  }
}
fs.writeFileSync(__dirname+'/game/band.png',PNG.sync.write(sheet))
