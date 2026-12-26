// Assemble the hand-registered poses into the fixed-size Godot atlas.
// Run with node last-band/draw-sprites.cjs from the repository root.
const fs = require('node:fs')
const {PNG} = require('pngjs')
const atlas = new PNG({width:144*8,height:96*7})
const art = new Map()
function source(name){
  if(!art.has(name)) art.set(name,PNG.sync.read(fs.readFileSync(__dirname+'/art/'+name+'.png')))
  return art.get(name)
}
// Each entry gives the visible bounds, ground pivot and display height.
// These are independent of sheet spacing and cape/weapon extension.
const poses = [
  ['company',[
    [28,11,226,294,152,76],[315,29,555,287,454,70],[620,38,994,288,768,68],[1003,29,1219,292,1122,71]]],
  ['company',[
    [20,916,242,1233,151,84],[288,945,569,1229,438,76],[598,943,995,1231,752,76],[1003,945,1226,1234,1118,78]]],
  ['company',[
    [55,313,221,598,140,73],[336,326,539,594,444,68],[610,336,995,592,746,65],[1030,334,1215,595,1127,67]]],
  ['company',[
    [20,620,237,908,150,73],[324,638,577,907,447,68],[620,605,899,908,754,77],[1005,642,1229,906,1113,67]]],
  ['raiders',[
    [58,16,264,313,153,65],[392,24,654,308,520,62],[727,48,1158,312,861,58],[1195,24,1389,309,1291,63]]],
  ['raiders',[
    [60,342,252,657,140,66],[417,347,654,657,528,64],[737,333,1045,655,864,67],[1152,363,1395,656,1300,62]]],
  ['raiders',[
    [24,670,263,1057,162,83],[361,673,630,1048,522,80],[714,676,1125,1054,855,79],[1133,677,1401,1051,1303,80]]]
]
function pack(sheet, row, column, [l,t,r,b,pivot,h], target=atlas){
  const portrait = target !== atlas
  const width = portrait ? 72 : 144
  const height = portrait ? 72 : 96
  const baseline = portrait ? 72 : 90
  const src = source(sheet)
  const pitch = (b+1-t)/h
  // Match the two paintings' exposure. Keep steel and heraldry legible
  // after reduction to 65–84 pixels against the shaded terrain.
  const exposure = column < 4 ? 1.27 : 1.13
  const saturation = row === 0 ? 1.85 : 1.26
  const written = []
  let minX = width, maxX = 0
  for(let y=0;y<h;y++)for(let dx=-width/2;dx<width/2;dx++){
    let weight=0,red=0,green=0,blue=0
    // Box sample with premultiplied alpha to preserve narrow dark outlines.
    for(let sy=0;sy<4;sy++)for(let sx=0;sx<4;sx++){
      const px=Math.floor(pivot+(dx+(sx+.5)/4)*pitch)
      if(px<l||px>r)continue
      const py=Math.floor(t+(y+(sy+.5)/4)*pitch)
      const at=4*(py*src.width+px), a=src.data[at+3]/255
      if(a<.45)continue
      weight+=a
      red+=src.data[at]*a
      green+=src.data[at+1]*a
      blue+=src.data[at+2]*a
    }
    if(weight<6)continue
    const x=width/2+dx
    minX=Math.min(minX,x)
    maxX=Math.max(maxX,x)
    const dst=4*((row*height+baseline-h+y)*target.width+column*width+x)
    const grey=(red*.3+green*.6+blue*.1)/weight
    for(const [i,v] of [red,green,blue].entries()){
      const pigment=grey+(v/weight-grey)*saturation
      const level=Math.round((pigment*exposure-7)/12)*12
      target.data[dst+i]=Math.max(12,Math.min(252,level))
    }
    target.data[dst+3]=255
    written.push(dst)
  }
  if(portrait)return
  if(minX<2||maxX>=width-2||h>=89||written.length<350)throw Error('Invalid cell '+row+','+column)
  for(const i of written)for(const j of [i+4,i-4,i-4*target.width,i+4*target.width]){
    if(!target.data[j+3])target.data.writeUInt32BE(0x110f20ff,j)
  }
}
poses.forEach(([id,frames],row)=>frames.forEach((box,col)=>pack(id,row,col,box)))
const motion = [
  [[9,107,256,302,151,51],[329,4,589,301,470,79],[626,91,925,301,751,55],[948,46,1246,289,1100,64]],
  [[10,994,290,1239,160,65],[317,933,589,1239,463,81],[611,991,922,1241,749,65],[939,954,1249,1225,1113,71]],
  [[22,404,256,618,158,55],[335,317,582,618,458,77],[626,399,926,615,740,55],[954,348,1249,611,1100,67]],
  [[7,702,262,925,154,56],[310,628,566,921,438,74],[619,664,907,921,744,65],[947,650,1250,915,1105,66]],
  [[44,96,290,327,157,49],[382,9,654,327,510,68],[735,88,1080,327,853,51],[1114,39,1428,294,1270,55]],
  [[51,433,263,691,176,53],[373,338,638,687,495,72],[748,384,1044,690,870,62],[1107,374,1437,678,1274,62]],
  [[14,752,317,1078,163,69],[348,701,644,1077,501,80],[674,742,1080,1074,821,70],[1082,728,1443,1040,1270,66]]
]
motion.forEach((frames,row)=>frames.forEach((box,col)=>pack(poses[row][0]+'-motion',row,col+4,box)))
fs.writeFileSync(__dirname+'/game/band.png',PNG.sync.write(atlas))

// Cut portraits from the original paintings, before reducing the figures
// for the battlefield. Each square includes the helmet and both shoulders.
const heads = [
  [101,5,97], [88,909,123], [95,305,98], [99,611,99],
  [132,8,117], [102,332,115], [111,696,138]
]
const portraits = new PNG({width:72,height:72*heads.length})
heads.forEach(([x,y,size],row)=>{
  pack(poses[row][0],row,0,[x,y,x+size-1,y+size-1,x+size/2,72],portraits)
})
fs.writeFileSync(__dirname+'/game/portraits.png',PNG.sync.write(portraits))
