// Assemble the hand-registered poses into the fixed-size Godot atlas.
// Run with node last-band/draw-sprites.cjs from the repository root.
const fs = require('node:fs')
const {PNG} = require('pngjs')
const cell = {width:160, height:120, baseline:114}
const art = new Map()
function source(name){
  if(!art.has(name)) art.set(name,PNG.sync.read(fs.readFileSync(__dirname+'/art/'+name+'.png')))
  return art.get(name)
}
// Bounds on the sheet, foot pivot, standing/posed height excluding
// accessories, skull top, chin and horizontal source pixels per dot.
// Positions are independent of crown spikes, banners and raised weapons.
const heads = [15,15,14,14,13,13,14,15,15]
const poses = [
  ['company',[
    [11,11,242,295,144,75,12,81,4.25],[313,25,574,295,442,70,27,101,4.3],
    [590,60,966,293,720,61,62,126,4.3],[982,25,1204,292,1100,70,27,87,4.2]]],
  ['company',[
    [10,898,250,1218,131,75,937,1009,4.1],[282,903,551,1212,442,69,945,1017,4.2],
    [567,914,997,1218,718,66,961,1030,4.2],[976,910,1246,1218,1120,69,949,1009,4.2]]],
  ['company',[
    [35,318,230,599,130,70,320,390,4.3],[317,335,539,598,434,65,337,407,4.25],
    [585,359,962,597,697,59,361,427,4.3],[985,337,1191,597,1094,66,339,396,4.3]]],
  ['company',[
    [15,619,221,889,132,70,621,683,4.0],[300,630,541,886,429,65,632,694,4.0],
    [593,617,906,889,744,62,644,698,4.0],[972,634,1212,888,1100,66,636,689,4.0]]],
  ['raiders',[
    [46,37,253,327,150,65,39,134,5.6],[376,42,638,324,507,62,44,138,5.6],
    [683,62,1125,324,815,56,64,151,5.6],[1148,41,1407,324,1287,63,43,109,5.6]]],
  ['raiders',[
    [46,368,271,665,147,65,378,471,5.4],[385,369,646,665,513,63,382,472,5.4],
    [701,381,1045,665,844,60,403,484,5.4],[1130,382,1407,666,1288,62,384,453,5.4]]],
  ['raiders',[
    [15,682,258,1047,153,70,760,825,4.65],[352,696,629,1045,509,66,780,843,4.65],
    [649,700,1125,1045,805,61,792,854,4.8],[1110,706,1420,1044,1302,66,744,806,4.65]]],
  ['glorfindel_foot',[
    [33,28,326,388,215,75,30,102,4.95],[459,63,766,388,618,68,65,138,4.95],
    [872,99,1375,385,1032,60,101,171,4.95],[1398,44,1721,388,1584,72,46,107,4.95],
    [19,555,409,853,205,62,557,630,4.95],[448,449,782,853,632,74,502,573,4.95],
    [849,544,1302,853,1027,61,565,640,4.95],[1333,506,1754,764,1554,54,508,579,4.95]]],
  ['glorfindel_mounted',[
    [27,47,381,406,201,96,49,109,4.1],[443,51,822,397,649,91,53,112,4.1],
    [866,67,1333,392,1097,86,69,131,4.1],[1377,34,1734,404,1521,99,36,90,4.1],
    [14,499,364,855,184,91,516,575,4.1],[418,450,774,856,572,94,503,561,4.1],
    [815,526,1235,853,1040,85,534,599,4.1],[1282,526,1759,825,1533,79,531,592,4.1]]]
]
const company = require('./company-poses.cjs')
const firstNew = poses.length
for(const unit of company){
  if(unit.poses.length!==8)throw Error(unit.id)
  poses.push([unit.sheet,unit.poses.map(box=>[...box,unit.pitch])])
  heads.push(unit.head)
}
const atlas = new PNG({width:cell.width*8,height:cell.height*poses.length})
// Shared ramps keep the dots in moving cloth, steel and skin consistent.
// Quantize after coverage sampling, with no dithering or translucent edges.
const ramps = {
  iron: '100f1e 201e31 323246 4b4e64 69728a 939eb1 bcc8d7 e1e9ee fff9e9',
  hide: '2e1c25 4f302d 754536 a26745 cf9360 f1c58a ffe1ae',
  blue: '101a3a 172f68 234895 3267c1 528fe2 8cc7ff',
  ash:  '211c33 38304b 514567 78658b',
  fire: '8f2f24 d54d1d fa8126 ffc141 fff8ae',
  skin: '292725 494532 686441 8e8951 b6ae71 dad99b',
  gold: '734217 a4621d d69430 f6be53 ffdf84 fff5c9',
  stone:'24232c 41404b 61585a 87776d b4a490 dfd0b4 fff1d6',
  green:'122228 1a4236 23664a 498359 679160 a3b57a',
  ivory:'524858 7b6e73 b2a498 e8dccc fff7e2',
  rust:'562121 843531 b34e36 d97a51 f59b66',
  flag: '480f20 76182a ac2632 d74434 fc7750'
}
const palettes = ['blue','ash fire','','','skin','skin','skin flag','blue gold','blue gold',...company.map(u=>u.palette)].map(extra=>
  ('iron hide '+extra).trim().split(' ').flatMap(key=>ramps[key].split(' ')).map(
    hex=>[0,2,4].map(i=>parseInt(hex.slice(i,i+2),16))))
// Keep forms legible at 1x. Group the dense metal, fur and cloth highlights
// into the same shadow, middle tone and highlight clusters as the knights.
function ink(row,r,g,b){
  if(row>=firstNew){
    const light = v=>Math.max(0,Math.min(255,v*1.28-20))
    const c=(r+g+b)/3
    if(["warg_rider","war_troll","cave_troll"].includes(company[row-firstNew].id) && r-b<55 && g-b<40){
      r=c*1.03;g=c;b=c*1.03
    }
    r=light(r);g=light(g);b=light(b)
  }
  let best, score=Infinity
  for(const color of palettes[row]){
    const distance=2*(color[0]-r)**2+3*(color[1]-g)**2+2*(color[2]-b)**2
    if(distance<score){score=distance; best=color}
  }
  return best
}
// Adjacent weapons can extend into the same bounding box. In each
// overlap, the horizontal seam divides the left pose from the right.
function overlaps(row,column,x,y){
  if(row===1 && x>=976 && x<=997)return column===2 && y>1060 || column===3 && y<=1060
  if(row===6 && x>=1108 && x<=1126)return column===2 && y<852 || column===3 && y>=852
  if(row===6 && x>=1064 && x<=1072)return column===6 && y<1000 || column===7 && y>=1000
  return false
}
function pack(sheet, row, column, [l,t,r,b,pivot,body,top,chin,pitch], target=atlas){
  const portrait = target !== atlas
  const width = portrait ? 72 : cell.width
  const height = portrait ? 72 : cell.height
  const baseline = portrait ? 72 : cell.baseline
  const src = source(sheet)
  const head = heads[row]
  // Mounted height runs to the hooves, so only test standing figures.
  if(!portrait && !column && sheet!=='glorfindel_mounted' && !company[row-firstNew]?.mount && !company[row-firstNew]?.beast && body!==head*5)throw Error('Expected five heads')
  // Fixed head size across all eight poses. Reserve separate space for
  // accessories, even when a character ducks or kneels.
  const above = portrait ? 0 : Math.round((top-t)/pitch)
  const h = body + above
  function sourceY(y){
    if(portrait)return t+y*(b+1-t)/h
    if(y<above)return t+y*(top-t)/above
    const v=y-above
    if(v<head)return top+v*(chin-top)/head
    return chin+(v-head)*(b+1-chin)/(body-head)
  }
  const written = []
  let minX = width, maxX = 0
  for(let y=0;y<h;y++)for(let dx=-width/2;dx<width/2;dx++){
    let weight=0,red=0,green=0,blue=0
    const samples=row>=firstNew && !portrait?[]:null
    // Box sample with premultiplied alpha to preserve narrow dark outlines.
    for(let sy=0;sy<4;sy++)for(let sx=0;sx<4;sx++){
      const px=Math.floor(pivot+(dx+(sx+.5)/4)*pitch)
      if(px<l||px>r)continue
      const py=Math.floor(sourceY(y+(sy+.5)/4))
      if(overlaps(row,column,px,py))continue
      const at=4*(py*src.width+px), a=src.data[at+3]/255
      if(a<.45)continue
      weight+=a
      if(samples)samples.push([src.data[at],src.data[at+1],src.data[at+2]])
      red+=src.data[at]*a
      green+=src.data[at+1]*a
      blue+=src.data[at+2]*a
    }
    if(weight<6)continue
    const x=width/2+dx
    minX=Math.min(minX,x)
    maxX=Math.max(maxX,x)
    const dst=4*((row*height+baseline-h+y)*target.width+column*width+x)
    // At a high contrast edge, use the dominant surface instead of mixing
    // the outline and the highlight into a third, visibly softer color.
    if(samples){
      const luma=rgb=>rgb[0]+2*rgb[1]+rgb[2]
      samples.sort((a,b)=>luma(a)-luma(b))
      const mid=samples[Math.floor(samples.length/2)]
      if(luma(samples.at(-1))-luma(samples[0])>150){
        const same=samples.filter(rgb=>Math.abs(luma(rgb)-luma(mid))<112)
        red=same.reduce((n,c)=>n+c[0],0)
        green=same.reduce((n,c)=>n+c[1],0)
        blue=same.reduce((n,c)=>n+c[2],0)
        weight=same.length
      }
    }
    const color=ink(row,red/weight,green/weight,blue/weight)
    target.data.set(color,dst)
    target.data[dst+3]=255
    written.push(dst)
  }
  if(portrait)return
  if(minX<2||maxX>=width-2||h>=baseline-1||written.length<350)throw Error('Invalid cell '+row+','+column)
  for(const i of written)for(const j of [i+4,i-4,i-4*target.width,i+4*target.width]){
    if(!target.data[j+3])target.data.writeUInt32BE(0x100f1eff,j)
  }
}
poses.forEach(([id,frames],row)=>frames.forEach((box,col)=>pack(id,row,col,box)))
const motion = [
  [[8,111,251,327,145,55,113,177,4.15],[303,9,548,327,443,72,60,119,4.15],
   [593,100,915,327,731,58,105,178,4.15],[942,40,1241,271,1095,60,42,106,4.15]],
  [[9,992,260,1242,134,56,1036,1099,4],[292,943,546,1243,427,73,988,1054,4],
   [569,1015,894,1243,702,52,1051,1118,4],[929,942,1249,1200,1101,60,973,1038,4]],
  [[25,419,242,640,140,53,421,487,4.1],[315,330,532,641,428,66,380,439,4.1],
   [581,424,883,640,708,53,426,491,4.1],[952,357,1244,588,1101,57,359,424,4.1]],
  [[14,714,235,936,126,51,732,796,4],[291,645,544,934,412,66,682,739,4],
   [580,678,839,936,704,52,731,792,4],[955,648,1230,900,1092,59,674,735,4]],
  [[40,116,306,330,150,47,118,197,5],[396,12,636,331,521,60,66,144,5],
   [716,103,1078,331,870,46,125,201,5],[1109,54,1420,275,1266,49,56,129,5]],
  [[30,453,283,682,153,46,473,555,5],[383,366,663,682,493,62,409,480,5],
   [712,433,999,682,842,46,473,550,5],[1096,380,1408,621,1259,52,391,466,5]],
  [[20,764,264,1067,147,51,860,926,4.55],[348,715,615,1067,505,64,808,872,4.55],
   [671,762,1072,1067,823,51,859,922,4.55],[1064,703,1428,997,1260,55,780,839,4.55]]
]
motion.forEach((frames,row)=>frames.forEach((box,col)=>pack(poses[row][0]+'-motion',row,col+4,box)))
fs.writeFileSync(__dirname+'/game/band.png',PNG.sync.write(atlas))

// Separate face crops in source pixels retain the heraldry in the HUD.
const crops = [
  [76,6,125],[71,894,153],[79,311,122],[75,613,116],
  [106,29,151],[100,355,154],[104,724,141],
  [138,17,150],[82,40,194],...company.map(u=>u.face)
]
const portraits = new PNG({width:72,height:72*crops.length})
crops.forEach(([x,y,size],row)=>{
  pack(poses[row][0],row,0,[x,y,x+size-1,y+size-1,x+size/2,72,y,y,size/72],portraits)
})
fs.writeFileSync(__dirname+'/game/portraits.png',PNG.sync.write(portraits))
