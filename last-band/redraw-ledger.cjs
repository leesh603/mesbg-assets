// Record redrawn-review-needed for new sheets and reviewed only after rendered motion checks.
const fs=require('node:fs'),r=require('./game/roster.json')
const completed=new Map(fs.readFileSync(__dirname+'/reviewed.tsv','utf8').trim().split('\n').map(l=>{let [id,...rest]=l.split('\t');if(!r[id])throw Error(id);return [id,rest]}))
if(Object.keys(r).length!==510||completed.size!==fs.readFileSync(__dirname+"/reviewed.tsv","utf8").trim().split("\n").length)throw Error("Check roster count or duplicate entries")
const priority=['gondor','rohan','mordor','isengard','rivendell','lothlorien','elf','dwarf','moria']
const rank=u=>priority.includes(u.faction)?priority.indexOf(u.faction):99
const rows=Object.keys(r).sort((a,b)=>rank(r[a])-rank(r[b])||r[a].faction.localeCompare(r[b].faction)||r[a].slot-r[b].slot)
console.log('id\tfaction\trole\tweapon\tstatus\trevision')
for(const id of rows){
 const u=r[id]
 console.log([id,u.faction,u.role,u.weapon,...(completed.get(id)||['pending',''])].join('\t').trimEnd())
}
