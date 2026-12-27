// node review-edges.cjs /path/to/warband /tmp/edges.png
// Rank likely matte remnants for visual review on a near-black background.
// This also picks up intentional metal highlights. Never edit or mark art
// reviewed based on a pixel count.
const sharp = require('sharp')
const path = require('node:path')
const roster = require('./game/roster.json')
const { density, width, height } = require('./field-poses.cjs')
const [dir, output] = process.argv.slice(2)
const file = id => path.join(dir, 'moves', id+'.webp')

async function inspect(id, w=width*density(id), h=height*density(id)) {
  const {data, info} = await sharp(file(id)).ensureAlpha().raw().toBuffer({resolveWithObject:true})
  if (info.width!==10*w || info.height!==h) throw Error('Invalid sheet: '+id)
  let edges=0, pale=0, peak=-1, frame=0
  const stride=4*info.width
  for (let k=0;k<10;k++) {
    let count=0
    for (let y=0;y<h;y++) for (let x=0;x<w;x++) {
      const i=y*stride+4*(x+k*w)
      if (!data[i+3]) continue
      if (x && x<w-1 && data[i-1] && data[i+7] && data[i+3-stride] && data[i+3+stride]) continue
      edges++
      const low=Math.min(data[i],data[i+1],data[i+2])
      if (low>141 && Math.max(data[i],data[i+1],data[i+2])-low<42) count++
    }
    if (count>peak) {peak=count;frame=k}
    pale+=count
  }
  return {id, pale, edges, ratio:pale/edges, peak, frame}
}

async function main() {
  if (!output) throw Error('Pass the web directory and a destination PNG')
  const rows=[], tiles=[]
  for (const id of Object.keys(roster)) rows.push(await inspect(id))
  rows.sort((a,b)=>b.ratio-a.ratio)
  console.log('id\tpale\tedges\tpercent\tpeak\tcolumn')
  for (const [i,row] of rows.entries()) {
    const {id,pale,edges,ratio,peak,frame}=row
    console.log([id,pale,edges,(100*ratio).toFixed(2),peak,frame].join('\t'))
    if (i>=16) continue
    const input=await sharp(file(id)).extract({left:frame*width*density(id),top:0,width:width*density(id),height:height*density(id)})
      .resize(2*width,2*height,{kernel:'nearest'}).png().toBuffer()
    tiles.push({input,left:(i%4)*2*width,top:Math.floor(i/4)*2*height})
  }
  await sharp({create:{width:8*width,height:8*height,channels:3,background:'#0a0b10'}})
    .composite(tiles).png().toFile(output)
}
main().catch(e=>{console.error(e);process.exitCode=1})
