// node check-duels.cjs /tmp/final.jsonl [/tmp/throws.jsonl]
const fs = require('node:fs')
const assert = require('node:assert/strict')
const roster = require('./game/roster.json')
const rows = file => fs.readFileSync(file, 'utf8').trim().split('\n').map(JSON.parse)
const oldSounds = new Set(['boot.wav', 'hoof.wav', 'tread.wav', 'dice_roll.wav', 'death.wav',
  'death_02.wav', 'sword_swing.wav', 'whip.wav', 'cavalry_charge.wav', 'arrow_release.wav'])
function audit(runs, stationary) {
  let tick=0, missiles=0, counters=0, peak=0, landings=0, maxContactShift=0
  const ids = new Set()
  for (const {id,frames,sounds,ranged,counter} of runs) {
    assert(roster[id] && !ids.has(id), id)
    ids.add(id)
    const cues = new Map(sounds)
    const walk = new Set()
    let released = false, contact = false, moved = false
    let x = -1
    for (const [i,phase,pose,cx,cy,face,elapsed] of frames) {
      assert.equal(i, tick++, id)
      assert(cx>=0 && cx<448 && cy>=0 && cy<=288, id+' anchor')
      const clips = (cues.get(i)||[]).map(([file])=>file)
      peak = Math.max(peak,clips.length)
      assert(!clips.some(file=>oldSounds.has(file)), id+' legacy cue')
      if (phase==='walk') {
        assert(face===1 && cx>=x, id+' moved backwards')
        moved ||= x>=0 && cx>x
        x=cx
        walk.add(pose)
      }
      if (ranged && phase==='strike') {
        const dragon = ['smaug','glaurung','ancalagon'].includes(id)
        const cue = dragon ? /^flame\./ : stationary || roster[id].weapon==='blowpipe' ? /^sweep_/ : /^loose_/
        const due = elapsed >= (dragon ? .16 : .20)
        assert.equal(clips.filter(file=>cue.test(file)).length, Number(due && !released), id+' launch at '+elapsed)
        released ||= due
      }
      if (phase==='hit') contact=true
    }
    const hit = frames.findIndex(f=>f[1]==='hit')
    assert(hit>0 && frames.every(f=>f.length===12), id+' missing second fighter trace')
    if (counter) {
      // Relative position removes shared camera shake and leaves the actual recoil.
      const gap = f=>f[8]-f[3]
      const dx = Math.abs(gap(frames[hit])-gap(frames[hit-1]))
      maxContactShift=Math.max(dx,maxContactShift)
      assert(dx<=6, id+' counter jumped '+dx+' px at contact')
    }
    const fallen = frames.find(f=>f[10]===0 || f[11]===0)
    const grounded = frames.find(f=>f[10]===0 && f[2]===9 || f[11]===0 && f[7]===9)
    const impacts = sounds.flatMap(([t,clips])=>clips.filter(([name])=>
      /^land_/.test(name) || (id==='watcher_in_the_water' && name==='breach.wav' && t>frames[hit][0])
    ).map(()=>t))
    assert.equal(!!fallen, !!grounded, id+' missing collapse')
    assert.deepEqual(impacts, grounded ? [grounded[0]] : [], id+' landing cue')
    landings+=Number(!!grounded)
    if (!stationary) assert(moved && walk.size>=2, id+' stride')
    else assert(!moved && ranged, id+' throw')
    assert(contact && released===ranged, id+' contact')
    missiles += Number(ranged)
    counters += Number(counter)
  }
  console.log({fighters:ids.size,frames:tick,missiles,counters,landings,maxContactShift,peakCuesPerFrame:peak})
  if (!stationary) assert.equal(ids.size,510)
}
audit(rows(process.argv[2]), false)
if (process.argv[3]) audit(rows(process.argv[3]), true)
