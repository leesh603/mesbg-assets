// Assemble the hand-registered poses into the fixed-size Godot atlas.
// Run with node last-band/draw-sprites.cjs from the repository root.
const fs = require('node:fs')
const {PNG} = require('pngjs')
const width = 144, height = 96
const atlas = new PNG({width:width*8,height:height*7})
const art = new Map()
function source(name){
  if(!art.has(name)) art.set(name,PNG.sync.read(fs.readFileSync(__dirname+'/art/'+name+'.png')))
  return art.get(name)
}
// Each entry gives the visible bounds, ground pivot and display height.
// These are independent of sheet spacing and cape/weapon extension.
const poses = [
  ['company',[
    [30,67,291,279,165,71],[337,70,592,279,459,68],[627,92,937,279,760,60],[968,75,1217,279,1092,66]]],
  ['company',[
    [17,954,292,1193,157,80],[318,970,582,1183,455,74],[613,985,951,1185,751,68],[978,967,1225,1193,1093,74]]],
  ['company',[
    [47,352,284,581,171,68],[339,355,593,581,479,66],[630,379,945,581,764,60],[964,365,1210,581,1098,65]]],
  ['company',[
    [17,668,252,888,156,67],[333,675,562,894,459,66],[615,685,903,888,745,61],[957,670,1210,888,1090,66]]],
  ['raiders',[
    [41,76,321,316,166,61],[408,81,683,318,539,60],[747,108,1090,316,881,54],[1139,77,1420,316,1281,60]]],
  ['raiders',[
    [43,430,293,676,170,61],[387,436,665,672,519,59],[747,433,1065,676,891,60],[1134,437,1389,677,1267,59]]],
  ['raiders',[
    [13,768,336,1037,165,75],[375,772,702,1037,535,73],[723,796,1098,1037,887,66],[1114,779,1435,1037,1260,71]]]
]
function pack(sheet, row, column, [l,t,r,b,pivot,h]){
  const src = source(sheet)
  const pitch = (b+1-t)/h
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
    const dst=4*((row*height+90-h+y)*atlas.width+column*width+x)
    ;[red,green,blue].forEach((v,i)=>atlas.data[dst+i]=Math.min(255,Math.round(v/weight/8)*8))
    atlas.data[dst+3]=255
    written.push(dst)
  }
  if(minX<2||maxX>=width-2||h>=89||written.length<350)throw Error('Invalid cell '+row+','+column)
  for(const i of written)for(const j of [i+4,i-4,i-4*atlas.width,i+4*atlas.width]){
    if(!atlas.data[j+3])atlas.data.writeUInt32BE(0x110f20ff,j)
  }
}
poses.forEach(([id,frames],row)=>frames.forEach((box,col)=>pack(id,row,col,box)))
const motion = [
  [[39,83,262,277,159,63],[341,28,562,277,468,82],[660,93,903,277,767,60],[981,54,1211,257,1100,65]],
  [[26,995,244,1194,151,72],[329,934,551,1194,461,88],[631,1005,903,1194,754,67],[964,960,1218,1172,1100,72]],
  [[36,367,262,584,162,64],[348,332,561,584,465,78],[654,378,903,584,761,61],[966,346,1223,554,1103,63]],
  [[33,688,240,888,141,58],[332,643,565,888,455,70],[642,677,867,888,750,61],[970,663,1199,855,1094,60]],
  [[48,125,325,318,172,50],[410,46,648,317,544,70],[759,135,1047,329,868,51],[1128,76,1412,300,1263,56]],
  [[40,459,278,668,161,52],[390,385,646,668,526,68],[748,446,1009,668,862,54],[1118,431,1375,639,1266,54]],
  [[22,811,308,1040,162,63],[384,718,655,1040,547,88],[726,811,1052,1053,850,65],[1103,763,1422,999,1260,66]]
]
motion.forEach((frames,row)=>frames.forEach((box,col)=>pack(poses[row][0]+'-motion',row,col+4,box)))
fs.writeFileSync(__dirname+'/game/band.png',PNG.sync.write(atlas))
