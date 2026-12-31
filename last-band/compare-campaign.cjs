// Compare the same encounters. A changed roster or route invalidates a pair.
const fs = require('node:fs')
const assert = require('node:assert/strict')
const [baseline, candidate] = process.argv.slice(2)
assert(baseline && candidate, 'usage: node compare-campaign.cjs before.tsv after.tsv')
function load(path) {
  const [header, ...rows] = fs.readFileSync(path, 'utf8').trim().split(/\r?\n/)
  const keys = header.split('\t')
  const result = new Map()
  for (const row of rows) {
    const values = row.split('\t')
    assert.equal(values.length, keys.length, path)
    const r = Object.fromEntries(keys.map((k, i) => [k, values[i]]))
    const identity = [r.level, r.stage, r.seed, r.band].join('/')
    assert(!result.has(identity), 'duplicate encounter ' + identity)
    assert(['승리', '패배'].includes(r.result), 'unfinished encounter ' + identity)
    result.set(identity, r)
  }
  assert(result.size > 0, path)
  return result
}
const before = load(baseline)
const after = load(candidate)
assert.equal(before.size, after.size)
const groups = new Map()
for (const [id, r] of before) {
  const s = after.get(id)
  assert(s, 'missing encounter ' + id)
  for (const k of ['mission', 'boss', 'elite', 'points', 'units']) assert.equal(r[k], s[k], id + ' ' + k)
  const type = r.boss !== '-' ? 'boss' : r.elite === '1' ? 'elite' : 'regular'
  const first = Math.floor((Number(r.stage) - 1) / 10) * 10 + 1
  for (const label of ['all', first + '-' + (first + 9), r.mission]) {
    const key = [r.level, type, label].join('\t')
    const score = groups.get(key) || [0, 0, 0, 0, 0]
    score[0]++
    score[1] += Number(r.result === '승리')
    score[2] += Number(s.result === '승리')
    score[3] += Number(r.rounds)
    score[4] += Number(s.rounds)
    groups.set(key, score)
  }
}
console.log('level\ttype\tgroup\tbattles\twins_before\twins_after\trounds_before\trounds_after')
for (const [key, [n, a, b, x, y]] of groups) {
  console.log([key, n, a, b, (x/n).toFixed(2), (y/n).toFixed(2)].join('\t'))
}
