// One palette for the whole motion strip. PNG bit depth alone permits 256
// colours as soon as an encoder needs more than 16 entries.
const weight = [0.30,0.50,0.20]
function rgb(key) { return [key>>16,(key>>8)&255,key&255] }
function distance(a,b) {
  return weight[0]*(a[0]-b[0])**2+weight[1]*(a[1]-b[1])**2+weight[2]*(a[2]-b[2])**2
}
function closest(color,palette) {
  let best=Infinity, match
  for(const candidate of palette){
    const d=distance(color,candidate)
    if(d<best){best=d;match=candidate}
  }
  return match
}
function histogram(data) {
  const counts=new Map()
  for(let i=0;i<data.length;i+=4){
    if(data[i+3]<100) continue
    const key=data.readUIntBE(i,3)
    counts.set(key,(counts.get(key)||0)+1)
  }
  return counts
}
function group(points) {
  const mean=[0,0,0],variance=[0,0,0]
  let total=0
  for(const [color,count] of points){
    total+=count
    for(let j=0;j<3;j++)mean[j]+=color[j]*count
  }
  for(let j=0;j<3;j++)mean[j]=Math.round(mean[j]/total)
  for(const [color,count] of points){
    for(let j=0;j<3;j++)variance[j]+=weight[j]*count*(mean[j]-color[j])**2
  }
  const score=Math.max(...variance)
  return {points,mean,score,axis:variance.indexOf(score)}
}
function paletteFor(data,limit) {
  if(!Number.isInteger(limit)||limit<1)throw Error('Bad palette size')
  const entries=Array.from(histogram(data),([key,count])=>[rgb(key),count])
  if(!entries.length)throw Error('Empty sprite')
  const groups=[group(entries)]
  while(groups.length<limit){
    groups.sort((a,b)=>b.score-a.score)
    const {points,mean,score,axis}=groups[0]
    if(!score)break
    const lo=[],hi=[]
    let min=255
    for(const [color] of points)min=Math.min(min,color[axis])
    const split=Math.max(min+1,mean[axis])
    for(const point of points)(point[0][axis]<split?lo:hi).push(point)
    groups.splice(0,1,group(lo),group(hi))
  }
  return groups.map(g=>g.mean)
}
// Also used to map the board frames onto the close-up's colours.
function indexPixels(data,palette) {
  const cache=new Map()
  for(let i=0;i<data.length;i+=4){
    if(data[i+3]<100)continue
    const key=data.readUIntBE(i,3)
    if(!cache.has(key))cache.set(key,closest(rgb(key),palette))
    data.set(cache.get(key),i)
  }
}
// Reserve small accents which would otherwise get absorbed by large areas
// of steel, white hair or horse barding when clustering the full strip.
const accents={
  imrahil_mounted:[0xffe5c2,0xd89e77,0x985e43,0x57342c],
  imrahil:[0xffe5c2,0xd89e77,0x985e43],
  cirion_mounted:[0xffd29b,0xe89855,0xa35533],
  cirion:[0xffd29b,0xe89855,0xa35533],
  hurin:[0xffce95,0xdd8d50],
  denethor:[0xffce95,0xdd8d50],
  boromir_mounted:[0xffdc9e,0xc48859],
  hirgon:[0xf04828,0x982214]
}
function unitPalette(id,data){
  const fixed=(accents[id]||[]).map(rgb)
  return paletteFor(data,32-fixed.length).concat(fixed)
}
module.exports={paletteFor,unitPalette,indexPixels,histogram}

// Run on the registered, transparent ten-pose strips before splitting the
// board strip into field, signal and defeat sheets or equipping a lance.
if(require.main===module){
  const fs=require('node:fs')
  const path=require('node:path')
  const {PNG}=require('pngjs')
  const [id,detailFile,boardFile,out]=process.argv.slice(2)
  if(!out || !Object.hasOwn(require('./game/roster.json'),id))
    throw Error('node sprite-palette.cjs <unit> <detail.png> <board.png> <output-dir>')
  function read(file,scale){
    const sheet=PNG.sync.read(fs.readFileSync(file))
    if(sheet.width!==1600*scale||sheet.height!==120*scale)throw Error('Bad strip size: '+file)
    for(let i=3;i<sheet.data.length;i+=4)
      if(sheet.data[i]!==0&&sheet.data[i]!==255)throw Error('Partial alpha in '+file)
    return sheet
  }
  const detail=read(detailFile,2),board=read(boardFile,1)
  const palette=unitPalette(id,detail.data)
  indexPixels(detail.data,palette)
  indexPixels(board.data,paletteFor(detail.data,32))
  fs.mkdirSync(out,{recursive:true})
  for(const [name,image] of [['detail',detail],['board',board]])
    fs.writeFileSync(path.join(out,id+'-'+name+'.png'),PNG.sync.write(image))
}
