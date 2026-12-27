// Compare turn-strip crops with the idle poses from dump-idle.gd.
// node review-faces.cjs game/faces.json /tmp/portraits.png arathorn halbarad
const fs = require('node:fs')
const sharp = require('sharp')
const {width, height} = require('./field-poses.cjs')
const [path, output, ...ids] = process.argv.slice(2)

async function main() {
  if (!ids.length || ids.length > 32) throw Error('Select 1–32 unit IDs')
  const faces = JSON.parse(fs.readFileSync(path))
  const order = JSON.parse(fs.readFileSync('/tmp/idle.json')).map(row => row[0])
  const sheet = sharp('/tmp/idle.png')
  const meta = await sheet.metadata()
  const columns = meta.width / width
  if (!Number.isInteger(columns) || meta.height < height * Math.ceil(order.length/columns))
    throw Error('Bad idle sheet dimensions')
  const tiles = []
  const stride = width + height + 12
  const across = Math.min(4, ids.length)
  for (const [n,id] of ids.entries()) {
    const index = order.indexOf(id)
    if (index < 0 || !Array.isArray(faces[id])) throw Error('Missing portrait for '+id)
    const [x,y,size] = faces[id]
    if (![x,y,size].every(Number.isInteger) || size < 1 || size > height ||
        x+size <= 0 || y+size <= 0 || x >= width || y >= height)
      throw Error('Invalid crop for '+id)
    const left = n % across * stride, top = Math.floor(n / across) * (height+6)
    const input = await sheet.clone().extract({left:index%columns*width,
      top:Math.floor(index/columns)*height,width,height}).png().toBuffer()
    tiles.push({left,top,input})
    // Like hud.face(), leave the part outside the cell blank. Never sample its neighbour.
    const pad = {top:Math.max(0,-y),left:Math.max(0,-x),right:Math.max(0,x+size-width),
      bottom:Math.max(0,y+size-height),background:'#0000'}
    const crop = await sharp(input).extract({left:x+pad.left,top:y+pad.top,
      width:size-pad.left-pad.right,height:size-pad.top-pad.bottom}).extend(pad).png().toBuffer()
    tiles.push({left:left+width,top,input:await sharp(crop).resize(height,height,
      {kernel:'nearest'}).png().toBuffer()})
    console.log(n+1,id,x,y,size)
  }
  await sharp({create:{width:across*stride,height:Math.ceil(ids.length/across)*(height+6),
    channels:3,background:'#252937'}}).composite(tiles).png().toFile(output)
}
main().catch(error => { console.error(error.message); process.exitCode = 1 })
