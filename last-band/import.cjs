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
// One spelling for one person, on foot and mounted, and for one place. The original tables disagree among themselves;
// its page keeps its own names. check-names.gd holds this. Ids stay as they are, saves and online matches use only those.
const NAMES = {
  thranduil:'스란두일',erkenbrand:'에르켄브란드',dark_marshal_mounted:'어둠의 장군(기마)',shadow_lord_mounted:'그림자 군주(기마)',
  tainted_mounted:'타락한 자(기마)',undying_mounted:'죽지 않는 자(기마)',forsaken_mounted:'버려진 자(기마)',gandalf_white_mounted:'간달프(백색·기마)',
  thrydan_mounted:'트리단 울프스베인(기마)',dain:'다인',dain_boar:'다인(멧돼지)',angbor:'두려움 없는 앙보르',elven_lancer:'엘프 창기병',
  rohan_yeoman:'로한 향사',uruk_captain:'우르크하이 대장',isengard_troll:'아이센가드 트롤',corsair_captain:'움바르 선장',
  vault_warden:'철산 방벽병',iron_hills_captain:'철산 대장',dead_spearman:'망자 창병',
  thorondor:'소론도르',ithilien_ranger:'이실리엔 레인저',shelob:'쉴로브',balrog:'발로그',
  gothmog_balrog:'고스모그(발로그 군주)',carcharoth:'카르카로스',variag_horseman:'바리아그 기수',variag_warrior:'바리아그 전사',
  watcher_in_the_water:'물속의 감시자',black_guard:'바랏두르 흑근위',rohan_helmingas:'헬밍가스 전사',crebain_swarm:'크레바인 까마귀 떼'
}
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
  roster[id] = {name:NAMES[id]||meta.name_ko,side:meta.side,faction:meta.faction,f,s,d,a,w,m,t,
    rarity,recruitable,elder:gate?.relic==="silmaril"||elders.has(unique||id),mm,role,weapon,move,shootRange,shootValue,traits,courage,will,hero,unique,points,
    price:Math.max(hero?30:20, Math.round(points*.8/5)*5),slot:Object.keys(roster).length}
}
for(const [id,p] of Object.entries(zt)) add(metadata.get(id),p)
for(const suffix of ['', '2','3']){
  const extra = JSON.parse(src.split('window.MESBG_EXTRA_UNITS'+suffix+'=')[1].split(';')[0])
  for(const {meta,profile} of extra) add(meta,profile)
}
for(const {meta,profile} of JSON.parse(read('data/troop-new-units.json'))) add(meta,profile)
// Guthwine stays with the marshal on foot. Throwing spears are inventory.
roster.eomer_foot.weapon='sword_shield'
roster.eomer_foot.traits=roster.eomer_foot.traits.filter(t=>t!=='spear')
// The legacy game sets the rider's courage after loading every mount.
// Keep the Godot combat balance for the remaining profile fields.
const lore2 = literal(src.split('const LORE_FIX2=')[1].split(';')[0])
for (const [id,unit] of Object.entries(roster)) {
  if (unit.unique !== 'witchking') continue
  const courage = lore2[id]?.courage
  if (!Number.isInteger(courage)) throw Error('Missing Witch-king courage for '+id)
  unit.courage = courage
}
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
const {experience,thresholds,minimumBattles,aliases,edges,mounts,gates} = JSON.parse(read('data/troop-promotions.json'))
const promotions = {}
for(const id in roster){
  const edge = edges.find(e=>e.from===(aliases[id]||id))
  if(!edge)continue
  const targets = edge.to.filter(key=>roster[key]?.side===roster[id].side)
  if(targets.length)promotions[id]={tier:edge.tier,targets,xp:thresholds[edge.tier-1],battles:minimumBattles[edge.tier-1]}
}
const [,limit,step] = pointSource.match(/startLimit: (\d+), expansion: (\d+)/)
for(const id in NAMES) if(!roster[id]) throw Error(id)
write('roster.json',roster)
const relics = {}
const relicTable = vm.runInNewContext('['+src.split('    relics: [')[1].split('].map(')[0]+']',{}, {timeout:500})
for(const [id,name,rarity] of relicTable){
  if(!fs.existsSync(__dirname+'/game/relics/relic_'+id+'.png'))continue
  relics[id]={name,rarity,unlock:growth.relicMinimumWave[id]??growth.relicMinimumWaveByRarity[rarity]??0}
}
if(Object.keys(relics).length!==25)throw Error('Relics unavailable')
// Keep recruitment, promotion and market data tied to the original tables.
function original(name) {
  const raw=src.match(new RegExp('const '+name+' *= *([^;]+);'))[1]
  return vm.runInNewContext('('+raw+')',{}, {timeout:500})
}
const allies=original('ALLY_PACKS')
const named=original('NAMED_MOUNT_HEROES')
const evolution=original('HERO_EVOLUTIONS')
const devices=[...src.split('const TRAP_PACKS = [')[1].split('];')[0].matchAll(/label: '([^']+)', cost: (\d+), type: '(\w+)', desc: '([^']+)'/g)].map(([,label,cost,type,desc])=>({label,cost:+cost,type,desc}))
const steeds={}
for(const [id,owners] of Object.entries(named)){
  const [,label,cost]=src.match(new RegExp("id: '"+id+"', mount: true, label: '([^']+)', cost: (\\d+)"))
  steeds[id]={owners,label,cost:+cost}
}
if(devices.length!==7||allies.some(a=>a.ids.some(id=>!roster[id])))throw Error('Check shop imports')
const rides={}
for(const [id,u] of Object.entries(roster)){
  if(!u.hero||u.traits.includes('mounted')||u.traits.includes('flying'))continue
  const target=({dain:'dain_boar',azog:'azog_warg_rider',azog_foot:'azog_warg_rider'})[id]||
    Object.keys(roster).find(k=>roster[k].unique===u.unique&&roster[k].traits.includes('mounted'))
  if(target)rides[id]=target
}
const SPELLING = [['철언덕','철산'],['후온','휘오른'],['곤도르 기사','곤도르 기병'],['에오르의 경적','에오를의 경적'],['니르에나스','니르나에스']]
const spelled = data => JSON.parse(SPELLING.reduce((text,[from,to])=>text.replaceAll(from,to),JSON.stringify(data)))
write('progression.json',spelled({rides,evolution,mounts,gates,thresholds,minimumBattles,allies,devices,steeds}))
write('campaign.json',spelled({stages,experience,promotions,relics,caps:growth.personalCaps,veterancy:growth.veterancy,reinforcements:growth.reinforcements,
  local,limit:Number(limit),step:Number(step),gold:Number(src.match(/this.gold = mode === 'ai' \? (\d+) : 35/)[1])}))
console.log(Object.keys(roster).length,'units,',Object.keys(promotions).length,'promotion paths,',Object.keys(stages).length,'campaigns')
