#!/usr/bin/env node
// Lift hero acts, companion bonds and gear prices out of the original game into game/lore.json.
// node last-band/import-legacy.cjs [path to the original src/game.js]
const fs = require('fs'), path = require('path'), vm = require('vm')
const root = __dirname, src = fs.readFileSync(process.argv[2] || path.join(root, '../src/game.js'), 'utf8')
const roster = JSON.parse(fs.readFileSync(root + '/game/roster.json', 'utf8'))
const acts = {}
const design = (id, name, role, phase, select, actions, text, o = {}) => {
  acts[id] = { name, select, actions: actions.split(','), limit: o.limit || 1, resource: o.resource || 'might', when: o.when || '', sort: o.sort || '', cost: 1 }
}
for (const line of src.split('\n')) if (line.startsWith("heroDesign('")) vm.runInNewContext(line, { heroDesign: design })
// Heroes the original wrote as code, restated in the same small language.
design('aragorn', '서녘의 지휘', '', '', 'self:missingMight', 'self.restore.might.1', '')
acts.aragorn.cost = 0
design('boromir', '곤도르의 뿔', '', '', 'contact:any', 'target.buff.attacks.-1,self.reroll', '', { limit: 6 })
design('theoden', '리더마크의 진군', '', '', 'ally:other&f=rohan&mounted', 'target.buff.move.90,target.protect', '', { limit: 4 })
design('imrahil', '돌 암로스의 전열', '', '', 'ally:other&f=gondor|other&f=dol_amroth', 'target.reroll,target.buff.strength.1', '', { limit: 3 })
design('eomer', '리더마크의 선봉', '', '', 'contact:any', 'self.combat,self.mark.woundBonus.1', '')
design('gamling', '왕의 깃발', '', '', 'ally:other&f=rohan&hero&missingMight', 'target.restore.might.1', '')
design('faramir', '이실리엔의 엄호', '', '', 'ally:shoot', 'target.aim', '', { limit: 4 })
design('haldir', '로리엔의 연사', '', '', 'shot:any', 'self.volley.2', '')
design('legolas', '죽음의 명중', '', '', 'shot:any', 'self.volley.3,self.aim', '')
design('gimli', '난쟁이의 결투', '', '', 'contact:any', 'self.buff.attacks.2', '')
design('elrond', '엘론드의 치유', '', '', 'ally:wounded', 'target.heal.1', '', { limit: 2, resource: 'will', sort: 'wounds' })
design('gandalf', '눈부신 빛', '', '', 'ally:any', 'target.buff.defence.2,target.protect', '', { limit: 12, resource: 'will', when: 'threat' })
design('saruman', '명령하는 목소리', '', '', 'foe:any', 'target.buff.attacks.-1,target.slow.90', '', { resource: 'will', sort: 'attacks' })
// The default first commander must have a use for his act before trolls appear.
acts.glorfindel.select = 'contact:any'
const strip = id => { let v = id; for (let old = ''; old !== v;) { old = v; v = v.replace(/_(mounted|foot|white|citadel|mace|sheet|fellbeast|sword|b|\d+|blackgate|black_gate|armou?red)$/, '') } return v }
const map = {}, plain = []
for (const [id, u] of Object.entries(roster)) if (u.hero) {
  const base = strip(id)
  const hit = acts[id] ? id : acts[base] ? base : Object.keys(acts).filter(k => id.startsWith(k + '_')).sort((a, b) => b.length - a.length)[0]
  if (hit) map[id] = hit; else plain.push(id)
}
const bonds = vm.runInNewContext(src.match(/const HERO_BONDS=(\[[\s\S]*?\n\]);/)[1]).map(b => [b[0], b[1], b[2].replace('어둠숲', '머크우드'), Object.keys(b[3])[0] === 'fight' ? 'f' : 'courage'])
const costs = {}
for (const m of src.matchAll(/\{ id: '(\w+)',(?: mount: true,| mountGear: true,)? label: '([^']+)', cost: (\d+),(?: rare: (\d),)?/g)) costs[m[1]] = [m[2], +m[3], +(m[4] || 0)]
const intro = {}
for (const m of src.matchAll(/^    (\w+): \{ tag: '([^']+)', line: '([^']+)'/gm)) intro[m[1]] = [m[2], m[3]]
for (const a of Object.values(acts)) a.name = a.name.replace('어둠숲', '머크우드')
// The same spellings as in import.cjs and the game's own texts.
const SPELLING = [['로사르나크', '로사르나흐'], ['우루크', '우르크'], ['검은숲', '머크우드'], ['발록', '발로그'], ['앙마르', '앙그마르'], ['아에글로스', '아이글로스'], ['시리스 웅골', '키리스 웅골'], ['구르탕', '구르상'], ['헤르구림', '헤루그림'], ['모굴의', '모르굴의'], ['엘레사르', '엘렛사르'], ['소린', '토린'], ['이센 여울', '아이센 여울'], ['해로우데일', '하로우데일']]
const spelled = data => JSON.parse(SPELLING.reduce((text, [from, to]) => text.replaceAll(from, to), JSON.stringify(data)))
const used = Object.fromEntries(Object.entries(acts).filter(([k]) => Object.values(map).includes(k)))
fs.writeFileSync(root + '/game/lore.json', JSON.stringify(spelled({ acts: used, heroes: map, bonds, costs, intro }), null, 1) + '\n')
const words = new Set(), filters = new Set()
for (const a of Object.values(used)) { a.actions.forEach(v => words.add(v.split('.').slice(1, v.includes('buff') || v.includes('mark') ? 3 : 2).join('.'))); (a.select.split(':')[1] || '').split(/[|&]/).forEach(v => filters.add(v)); a.when.split(';').forEach(v => filters.add('when ' + v)) }
console.log(Object.keys(used).length, 'acts', Object.keys(map).length, 'heroes', plain.length, 'plain', plain.join(' '))
console.log([...words].join(' ')); console.log([...filters].join(' ')); console.log(Object.keys(intro).length, 'intros', Object.keys(costs).length, 'gear')
