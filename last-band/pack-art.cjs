// Repack the existing artwork. Rebuild when a token, stage or atlas slot changes.
const fs = require('node:fs')
const sharp = require('sharp')
const {createHash} = require('node:crypto')
const roster = require('./game/roster.json')
const {stages} = require('./game/campaign.json')
const old = __dirname+'/../assets/mesbg/'
const dest = __dirname+'/game/expedition/'
fs.mkdirSync(dest,{recursive:true})
async function pack(){
  const entries = Object.entries(roster).sort(([,a],[,b])=>a.slot-b.slot)
  const inputs = entries.map(([id])=>fs.readFileSync(old+'thumbs/'+id+'.webp'))
  const hash = createHash('sha256')
  for(const input of inputs)hash.update(input)
  const maps = new Set(Object.values(stages).flat().map(stage=>stage.map))
  for(const map of maps)hash.update(fs.readFileSync(old+'backgrounds/bg_'+map+'.png'))
  const stamp = dest+'sources.sha256', digest = hash.digest('hex')
  if(fs.existsSync(stamp) && fs.readFileSync(stamp,'utf8')===digest &&
     ['units.webp',...[...maps].map(m=>m+'.jpg')].every(file=>fs.existsSync(dest+file)))return
  const tiles = []
  for(const [i,input] of inputs.entries()){
    const tile = await sharp(input).resize(124,124,{fit:'contain',background:'#00000000',position:'bottom'}).png().toBuffer()
    tiles.push({input:tile,left:(i%24)*128+2,top:Math.floor(i/24)*128+2})
  }
  await sharp({create:{width:24*128,height:Math.ceil(entries.length/24)*128,channels:4,background:'#00000000'}})
    .composite(tiles).webp({quality:93}).toFile(dest+'units.webp')
  for(const map of maps)await sharp(old+'backgrounds/bg_'+map+'.png').resize(1280,720).jpeg({quality:79}).toFile(dest+map+'.jpg')
  fs.writeFileSync(stamp,digest)
}
pack().catch(e=>{console.error(e);process.exitCode=1})
