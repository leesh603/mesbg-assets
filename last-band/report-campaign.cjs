// Usage: node report-campaign.cjs FILE.tsv [candidate.tsv]
// Compare fixed encounters by seed. Whole campaigns can branch after a single
// change, so pair their endpoints, never two rows with the same attempt number.
const fs = require('node:fs')
const assert = require('node:assert/strict')
function read(path) {
  const [head, ...body] = fs.readFileSync(path, 'utf8').trim().split(/\r?\n/).map(line => line.split('\t'))
  const fields = head.length
  const road = head.includes('attempt')
  const rows = body.map((line, i) => {
    // Empty exposure at the very end of a file is a valid last field.
    if (i === body.length - 1 && head.at(-1) === 'exposure' && line.length === fields - 1) line.push('')
    assert.equal(line.length, fields, path + ' row ' + (i + 2))
    const r = Object.fromEntries(head.map((k, j) => [k, line[j]]))
    assert.ok(['승리', '패배'].includes(r.result), path + ' unfinished encounter ' + r.seed)
    assert.ok(Number(r.rounds) >= 1 && Number(r.stage) > 0 && Number(r.gold) >= 0)
    return r
  })
  assert.ok(rows.length)
  const key = row => road ? row.seed : [row.level, row.seed, row.stage, row.band].join('/')
  const matches = new Map()
  for (const row of rows) {
    const prev = matches.get(key(row))
    if (road) {
      assert.equal(+row.attempt, +(prev?.attempt || 0) + 1)
      // A penniless wipe can spend a retry at the rally *between* rows.
      let last = +(prev?.cleared || 0)
      if (row.purchases.split(',').includes('rally.line')) {
        assert.ok(prev && +prev.army === 0 && +prev.after < 120 && prev.result === '패배')
        last -= last % 5
      }
      assert.ok(+row.after >= 0 && +row.stage === last + 1)
    } else assert.ok(!prev, 'duplicate seed ' + key(row))
    matches.set(key(row), row)
  }
  return {rows, road, matches}
}
const files = process.argv.slice(2).map(read)
assert.ok(files.length === 1 || files.length === 2)
const first = files[0]
if (files.length === 2) {
  assert.equal(first.road, files[1].road)
  assert.deepEqual(new Set(first.matches.keys()), new Set(files[1].matches.keys()), 'use the same seed set')
}
const count = (arr, pred) => arr.filter(pred).length
const won = r => r.result === '승리'
const ratio = (n, total) => total ? n + '/' + total + ' (' + Math.round(100*n/total) + '%)' : '—'
// Count each expedition once on arrival, even if it has to replay an
// entire chapter afterward. Injured and rescued fighters are not standing.
function arrivals(rows) {
  const last = new Map()
  const seen = new Set()
  const chapters = new Map()
  for (const row of rows) {
    const prev = last.get(row.seed)
    last.set(row.seed, row)
    const stage = Number(row.stage)
    if (stage % 5) continue
    if (!chapters.has(stage)) chapters.set(stage, {all: [], first: [], few: [], many: []})
    const c = chapters.get(stage)
    c.all.push(row)
    const visit = row.seed + '/' + stage
    if (seen.has(visit)) continue
    seen.add(visit)
    c.first.push(row)
    assert.ok(prev && +prev.stage === stage-1 && won(prev), 'unexpected arrival ' + visit)
    if (prev.standing !== undefined) {
      assert.ok(+prev.field > 0 && +prev.standing >= 0)
      c[+prev.standing * 2 < +prev.field ? 'few' : 'many'].push(row)
    }
  }
  if (!chapters.size) return
  console.log('\n| 결전 | 첫 도전 | 직전 전투 잔존 절반 미만 | 절반 이상 | 재도전 포함 |')
  console.log('|---:|---:|---:|---:|---:|')
  for (const [stage,c] of [...chapters].sort(([a],[b]) => a-b)) {
    const summaries = [c.first, c.few, c.many, c.all].map(list => ratio(count(list, won), list.length))
    console.log('| ' + [stage, ...summaries].join(' | ') + ' |')
  }
}
function group(name, filter) {
  const cells = files.map(f => {
    const a = f.rows.filter(filter)
    const win = count(a, won)
    const rounds = a.map(r => +r.rounds).sort((x,y) => x-y)
    const pct = p => rounds[Math.max(0, Math.ceil(p * rounds.length) - 1)] ?? '—'
    return [ratio(win, a.length), pct(.5) + ' / ' + pct(.9)]
  })
  console.log('| ' + [name, ...cells.flat()].join(' | ') + ' |')
}
const header = files.length === 1 ? ['Sample'] : ['Before', 'After']
console.log('| Encounter | ' + header.map(x => x+' wins | Rounds P50 / P90').join(' | ')+' |')
console.log('|---|' + '---:|---:|'.repeat(files.length))
group('All', () => true)
if (first.road) {
  for (let n = 1; n <= Math.max(...files.flatMap(f => f.rows.map(r => +r.stage))); n += 5)
    group('Stages '+n+'–'+(n+4), r => +r.stage >= n && +r.stage < n+5)
  const goal = Math.max(...files.flatMap(f => f.rows.map(r => +r.stage)))
  group('Rematch after a loss', (r, i, arr) => i && arr[i-1].seed===r.seed && !won(arr[i-1]) && arr[i-1].stage===r.stage)
  group('Fielding under half enemy points', r => +r.points*2 < +r.enemy)
  for (const [i, f] of files.entries()) {
    const ends = [...f.matches.values()]
    const peaks = new Map()
    for (const r of f.rows) peaks.set(r.seed, Math.max(peaks.get(r.seed) || 0, +r.cleared))
    console.log('\n'+header[i]+' cleared '+[20,40,70].filter(n=>n<=goal).map(n=>n+' in '+ratio(count([...peaks.values()],v=>v>=n), ends.length)).join(', ')+'.')
    if ('carried' in f.rows[0]) {
      const carried = f.rows.filter(r=>r.carried!=='-')
      console.log('\n'+carried.length+' field rescues in '+f.rows.length+' battles. '+count(f.rows,r=>won(r)&&+r.standing*2<+r.field)+' victories left fewer than half standing.')
    }
    console.log('\n'+header[i]+' reached stage '+goal+' completion in '+ratio(count(ends,r=>+r.cleared===goal), ends.length)+' of runs. '+count(f.rows,r=>r.purchases.includes('beacon.'))+' calls for aid. '+count(f.rows,r=>r.purchases.includes('rally.'))+' emergency musters.')
    arrivals(f.rows)
  }
} else {
  for (const level of new Set(first.rows.map(r => r.level))) group(level, r => r.level === level)
  for (const boss of new Set(first.rows.map(r => r.boss))) if (boss !== '-') group(boss, r => r.boss === boss)
  for (const mission of new Set(first.rows.map(r => r.mission))) if (first.rows.some(r=>r.boss==='-' && r.mission===mission)) group(mission+' (no boss)', r=>r.boss==='-' && r.mission===mission)
  if (files.length === 2) {
    const changed = first.rows.filter(r=>won(r)!==won(files[1].matches.get([r.level,r.seed,r.stage,r.band].join('/'))))
    console.log('\nOf '+first.rows.length+' matched encounters, '+count(changed,r=>!won(r))+' became wins and '+count(changed,won)+' became losses.')
  }
}
