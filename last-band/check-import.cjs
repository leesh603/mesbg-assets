// The importer must write exactly the tables that are checked in. A change made by hand in one of them is lost with the next build.
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const {execFileSync} = require('node:child_process')
const dir = fs.mkdtempSync(path.join(os.tmpdir(),'band-import-'))
const lost = []
function compare(kept, made, at) {
  if (kept && made && typeof kept==='object' && typeof made==='object')
    for (const key of new Set([...Object.keys(kept),...Object.keys(made)])) compare(kept[key],made[key],at+' '+key)
  else if (kept!==made) lost.push(at+': '+JSON.stringify(kept)+' -> '+JSON.stringify(made))
}
try {
  execFileSync(process.execPath,[__dirname+'/import.cjs',dir],{timeout:30000})
  for (const file of ['roster.json','progression.json','campaign.json']) {
    const [kept,made] = [__dirname+'/game',dir].map(d=>JSON.parse(fs.readFileSync(d+'/'+file,'utf8')))
    const before = lost.length
    compare(kept,made,file)
    if (JSON.stringify(kept)!==JSON.stringify(made) && lost.length===before) lost.push(file+': order')
  }
} finally { fs.rmSync(dir,{recursive:true}) }
if (lost.length) {
  console.error(lost.slice(0,20).join('\n'))
  console.error('FAIL import: '+lost.length+' differences. Put a change made by hand into import.cjs. After a change of the sources run import.cjs and commit the tables.')
  process.exit(1)
}
console.log('PASS import: the tables match')
