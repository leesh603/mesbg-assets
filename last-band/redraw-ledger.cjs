// node redraw-ledger.cjs > redraw.tsv
// node redraw-ledger.cjs --verify /path/to/warband | cmp - redraw.tsv
// Bind reviews to the actual lossless release strip. A changed file needs new review.
const fs = require('node:fs')
const path = require('node:path')
const {createHash} = require('node:crypto')
const roster = require('./game/roster.json')
const reviews = new Map()
const verify = process.argv[2]==='--verify'
if (verify && !process.argv[3]) throw Error('Provide warband directory')
for (const line of fs.readFileSync(__dirname+'/reviewed.tsv','utf8').trim().split('\n')){
  const [id,status,revision,note] = line.split('\t')
  if (!roster[id] || reviews.has(id)) throw Error('Unknown or duplicate entry: '+id)
  if (!['reference','redrawn-review-needed','reviewed'].includes(status)) throw Error('Invalid state: '+id)
  if (status==='reviewed'){
    if (!note || !/^[a-f0-9]{64}$/.test(revision)) throw Error('Missing review or release hash: '+id)
    if (verify){
      const art=fs.readFileSync(path.join(process.argv[3],'moves',id+'.webp'))
      if (createHash('sha256').update(art).digest('hex')!==revision) throw Error('Inspect changed strip: '+id)
    }
  }
  reviews.set(id,[status,revision])
}
const style = new Map()
for(const line of fs.readFileSync(__dirname+'/style-reviewed.tsv','utf8').trim().split('\n').filter(Boolean)){
  const [id,hash]=line.split('\t')
  if(style.has(id)||!roster[id]||!hash||reviews.get(id)?.[0]!=='reviewed')throw Error('Invalid style review: '+id)
  if(hash!==reviews.get(id)[1])throw Error('Recheck style against mounted Dáin: '+id)
  style.set(id,hash)
}
const priority=['gondor','rohan','mordor','isengard','rivendell','lothlorien','elf','dwarf','moria']
const rank=u=>priority.includes(u.faction)?priority.indexOf(u.faction):99
const rows=Object.keys(roster).sort((a,b)=>rank(roster[a])-rank(roster[b])||roster[a].faction.localeCompare(roster[b].faction)||roster[a].slot-roster[b].slot)
if(rows.length!==510) throw Error('Check roster count')
console.log('id\tfaction\trole\tweapon\tstatus\trevision\tdain_style')
for(const id of rows){
  const u=roster[id]
  console.log([id,u.faction,u.role,u.weapon,...(reviews.get(id)||['pending','']),style.has(id)?'reviewed':'pending'].join('\t'))
}
