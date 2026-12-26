// Build a portable, offline demo without changing the Godot export.
const fs = require('node:fs')
const path = require('node:path')
const units = require('../../units.json').units
const ids = ['glorfindel_foot','glorfindel_mounted','warrior_minas_tirith',
  'gondor_archer','orc_sword','orc_captain','orc_archer','witchking_fellbeast']
const bases = Object.fromEntries(ids.map(id => {
  const mm = parseFloat(units.find(unit => unit.id === id).base_mm)
  if (!(mm > 0)) throw new Error('Missing base for ' + id)
  return [id, mm]
}))
let page = fs.readFileSync(path.join(__dirname, 'hex-field.html'),'utf8')
  .replace('@START@',process.argv.includes('--fell')?'2':'0')
  .replace('@BASES@', JSON.stringify(bases))
  .replace('@MOTION@', ()=>fs.readFileSync(path.join(__dirname,'motion.cjs'),'utf8'))
  .replace('@GEOMETRY@', ()=>fs.readFileSync(path.join(__dirname,'hex.cjs'),'utf8'))
for (const file of ['forest.png','band.png','stride.png','Galmuri11-Bold.ttf']) {
  const uri = 'data:' + (file.endsWith('.png') ? 'image/png' : 'font/ttf') + ';base64,'
  page = page.replace('../game/' + file, uri + fs.readFileSync(path.join(__dirname,'../game',file)).toString('base64'))
}
page=page.replace('fell.png','data:image/png;base64,'+require('./wings.cjs').toString('base64'))
page=page.replace('flames.png','data:image/png;base64,'+require('./fell-gear.cjs').flames().toString('base64'))
fs.writeFileSync(process.argv[2] || '/tmp/hex-field.html', page)
