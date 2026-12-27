// Render release art at board scale, ordered by action, for human inspection.
// node review-frames.cjs path/to/warband /tmp/proof.png aragorn boromir ...
// Add --style before the IDs for the Dáin comparison row at 2x.
// Never changes source art or marks a unit as reviewed.
const fs = require('node:fs')
const path = require('node:path')
const sharp = require('sharp')
const {density,special,width,height} = require('./field-poses.cjs')
const rows = require('./game/field/catalog.json')
const original = JSON.parse(fs.readFileSync(__dirname+'/game/battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const [dir, output, ...ids] = process.argv.slice(2)
async function main() {
  if (!ids.length || ids.length>10) throw Error('Pass 1-10 unit IDs for one contact sheet')
  const style=ids[0]==='--style'
  if(style){
    ids.shift()
    if(!ids.length)throw Error('Select units to compare')
    const i=ids.indexOf('dain_boar')
    if(i>=0)ids.splice(i,1)
    ids.unshift('dain_boar')
  }
  const entries=ids.map(id=>{
    const band=original.includes(id)
    if (special.has(id)) throw Error('Check layered art in the live gallery: '+id)
    const scale=band?require('./stature.cjs').scale(id):rows.find(r=>r.id===id)?.scale
    if (!scale) throw Error('Missing scale: '+id)
    return {id,scale:style?scale*2:scale,poses:[0,band?7:1,band?1:7,4,5,2,6,3,8,9]}
  })
  const max=Math.max(...entries.map(e=>e.scale))
  const w=Math.ceil(max*width), h=Math.ceil(max*height)
  const cells=[]
  for (const [row,{id,scale,poses}] of entries.entries()) {
    const src=sharp(path.join(dir,'moves',id+'.webp'))
    const meta=await src.metadata()
    const cw=width*density(id), ch=height*density(id)
    if(meta.width!==cw*10 || meta.height!==ch)throw Error('Bad strip: '+id)
    const sw=Math.round(scale*width),sh=Math.round(scale*height)
    for (const [index,pose] of poses.entries()){
      const input=await src.clone().extract({left:pose*cw,top:0,width:cw,height:ch})
        .resize(sw,sh,{kernel:'nearest',fit:'fill'}).png().toBuffer()
      cells.push({input,left:index*w+Math.floor((w-sw)/2),top:(row+1)*h-sh})
    }
  }
  await sharp({create:{width:w*10,height:h*entries.length,channels:3,background:'#343641'}}).composite(cells).png().toFile(output)
  console.log(output,ids.join(', '))
}
main().catch(e=>{console.error(e);process.exitCode=1})
