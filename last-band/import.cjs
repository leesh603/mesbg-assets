// Compile the previous game's tables and stage generator for offline Godot play.
// Only evaluate the deterministic stage definitions, never the DOM/game bootstrap.
const fs = require('node:fs')
const vm = require('node:vm')
const read = file => fs.readFileSync(__dirname+'/../'+file,'utf8')
const write = (file, data) => fs.writeFileSync(__dirname+'/game/'+file, JSON.stringify(data,null,2)+'\n')
const src = read('src/game.js')
const pointSource = read('src/warband-points.js')
const prices = JSON.parse(pointSource.split('profiles: ')[1].split('\n')[0])
const literal = text => JSON.parse(text.replaceAll(':.',':0.').replace(/([{,])(\w+):/g,'$1"$2":'))
const profiles = literal(src.split(',zt=')[1].split(',Mt=')[0].replaceAll('...Ft,',''))
const defaults = literal(src.split(',Ft=')[1].split(',zt=')[0])
const roster = {}
const elders = new Set(src.split('const SILMARIL_HEROES=new Set("')[1].split('"')[0].split(' '))
const local = vm.runInNewContext('('+src.split('const FACTION_BY_MAP=')[1].split(';')[0]+')',{}, {timeout:500})
const metadata = new Map(JSON.parse(read('units.json')).units.map(u=>[u.id,u]))
const catalog = new Map(JSON.parse(read('docs/troop-catalog.json')).rows.map(u=>[u.id,u]))
const zt = Object.fromEntries(Object.entries(profiles).map(([id,p])=>[id,{...defaults,...p}]))
const source = src.slice(src.indexOf('const CX = {'),src.indexOf('q.meta = new Map',src.indexOf('const newProfiles')))
vm.runInNewContext(source,{zt,Ft:defaults,structuredClone},{timeout:1000})
function add(meta, profile) {
  const {id,role,weapon}=meta
  const {fight:f,strength:s,defence:d,attacks:a,wounds:w,might:m,fate:t,move,shootRange,shootValue,traits,courage,will}=profile
  if (![f,s,d,a,w,m,t].every(Number.isInteger)) throw Error(id)
  const hero = traits.includes('hero') || role==='hero'
  const {points,enabled,rarity,recruitable,gate} = catalog.get(id)
  if (!enabled) return
  const mm = parseInt(metadata.get(id).base_mm)||25
  if (prices[id] && prices[id].points!==points)throw Error(id)
  const unique = hero ? id.replace(/(_(foot_mace|mounted_sheet|mounted|foot|fellbeast|dismounted|sheet))+$/,'') :
    ['butterbur','fredegar','lobelia','will_whitfoot'].includes(id) ? id : ''
  roster[id] = {name:meta.name_ko,side:meta.side,faction:meta.faction,f,s,d,a,w,m,t,
    rarity,recruitable,elder:gate?.relic==="silmaril"||elders.has(unique||id),mm,role,weapon,move,shootRange,shootValue,traits,courage,will,hero,unique,points,
    price:Math.max(hero?30:20, Math.round(points*.8/5)*5),slot:Object.keys(roster).length}
}
for(const [id,p] of Object.entries(zt)) add(metadata.get(id),p)
for(const suffix of ['', '2','3']){
  const extra = JSON.parse(src.split('window.MESBG_EXTRA_UNITS'+suffix+'=')[1].split(';')[0])
  for(const {meta,profile} of extra) add(meta,profile)
}
for(const {meta,profile} of JSON.parse(read('data/troop-new-units.json'))) add(meta,profile)
const missing = [...catalog].filter(([id,u])=>u.enabled&&!roster[id])
if(missing.length) throw Error(missing.map(([id])=>id))
const array = name => JSON.parse(src.split(name+': [')[1].split(']')[0].replaceAll("'",'"').replace(/^/,'[')+']')
const maps = array('maps'), names = array('mapNames')
const start = src.indexOf('const STAGE_BOSSES =')
const end = src.indexOf('P.prepareStage =',start)
const bounty = src.match(/const bounty = (Math\.round\(\(60 [^;]+);/)[1]
if (start<0 || end<=start || maps.length!==names.length) throw Error('Stage data changed')
const stages = {}
for(const difficulty of ['easy','normal','hard','despair']){
  const P = {difficulty,rank:()=>0}
  vm.runInNewContext(src.slice(start,end)+'\nP.reward=function(){return '+bounty+'}',{P,CX:{maps}},{timeout:1000})
  stages[difficulty] = Array.from({length:70},(_,i)=>{
    const stage=P.stageInfo(i+1)
    P.wave=stage.n
    for(const id of stage.ids) if(roster[id]?.side!=='evil') throw Error(id)
    return {...stage,reward:P.reward(),name:names[stage.map],map:maps[stage.map]}
  })
}
const growth = JSON.parse(read('data/warband-growth.json'))
const {experience,thresholds,minimumBattles,aliases,edges} = JSON.parse(read('data/troop-promotions.json'))
const promotions = {}
for(const id in roster){
  const edge = edges.find(e=>e.from===(aliases[id]||id))
  if(!edge)continue
  const targets = edge.to.filter(key=>roster[key]?.side===roster[id].side)
  if(targets.length)promotions[id]={targets,xp:thresholds[edge.tier-1],battles:minimumBattles[edge.tier-1]}
}
const [,limit,step] = pointSource.match(/startLimit: (\d+), expansion: (\d+)/)
write('roster.json',roster)
const relics = {}
const relicTable = vm.runInNewContext('['+src.split('    relics: [')[1].split('].map(')[0]+']',{}, {timeout:500})
for(const [id,name,rarity] of relicTable){
  if(!fs.existsSync(__dirname+'/game/relics/relic_'+id+'.png'))continue
  relics[id]={name,rarity,unlock:growth.relicMinimumWave[id]??growth.relicMinimumWaveByRarity[rarity]??0}
}
if(Object.keys(relics).length!==25)throw Error('Relics unavailable')
write('campaign.json',{stages,experience,promotions,relics,caps:growth.personalCaps,veterancy:growth.veterancy,reinforcements:growth.reinforcements,
  local,limit:Number(limit),step:Number(step),gold:Number(src.match(/this.gold = mode === 'ai' \? (\d+) : 35/)[1])})
console.log(Object.keys(roster).length,'units,',Object.keys(promotions).length,'promotion paths,',Object.keys(stages).length,'campaigns')
