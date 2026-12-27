// Rebuild the small cache-version manifest after changing a ten-pose strip.
const fs = require('node:fs')
const {createHash} = require('node:crypto')
const dir = __dirname+'/game/details/'
const details = {}
for(const file of fs.readdirSync(dir).sort()){
  if(!file.endsWith('.png')) continue
  const id = file.slice(0,-4)
  if(!Object.hasOwn(require('./game/roster.json'),id)) throw Error('Unknown detail '+id)
  details[id]=createHash('sha256').update(fs.readFileSync(dir+file)).digest('hex').slice(0,16)
}
fs.writeFileSync(__dirname+'/game/details.json',JSON.stringify(details,null,2)+'\n')
