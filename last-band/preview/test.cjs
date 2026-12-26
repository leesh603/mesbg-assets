const assert = require('node:assert/strict')
const Hex = require('./hex.cjs')
const key = p => p.q + ',' + p.r
const origin = {q:0,r:0}
const always = () => true
const base = (mm, q=0, r=0) => ({q,r,radius:Hex.radius(mm)})
const profiles = [[25,7],[40,19],[60,37]]
for (const [mm,size] of profiles) {
  const a = base(mm)
  const cells = new Set(Hex.cells(a,a.radius).map(key))
  assert.equal(cells.size,size)
  for (const [other] of profiles) {
    for (const p of Hex.cells(origin,9)) {
      const b = base(other,p.q,p.r)
      const overlap = Hex.cells(b,b.radius).some(c => cells.has(key(c)))
      assert.equal(Hex.gap(a,b)<0,overlap)
      const gap = Hex.gap(a,b)
      if (gap>=0) {
        const route = Hex.trace(a,b,[b],always)
        assert.equal(route.steps,gap)
        assert.equal(Hex.gap({...a,...route.to},b),0)
      }
    }
  }
}
const narrow = [base(25,11,-3),base(25,8,3)]
const wide = [base(25,12,-4),base(25,8,4)]
const enemy = base(25,20)
const flyer = {...base(60),fly:true}
for (const [unit,guards,expected] of [
  [base(25),narrow,17],[base(40),narrow,7],[base(40),wide,16],
  [base(60),wide,7],[flyer,narrow,15]
]) {
  const path = Hex.trace(unit,enemy,[...guards,enemy],always)
  assert.equal(path.to.q,expected)
  assert.equal(path.block===enemy,expected!==7)
}
const bounds = (p,radius) => Hex.distance(origin,p)+radius<=24
let checks = 0
for (const unit of [base(25),base(40),flyer]) {
  for (const goal of Hex.cells(origin,26)) {
    const obstacles = [...narrow,enemy]
    const {path,to} = Hex.trace(unit,goal,obstacles,bounds)
    for (const [i,p] of path.entries()) {
      assert.ok(bounds(p,unit.radius))
      if(i)assert.equal(Hex.distance(path[i-1],p),1)
      if (!unit.fly || p===to) {
        assert.ok(obstacles.every(u => Hex.gap({...unit,...p},u)>=0))
      }
    }
    checks++
  }
}
console.log('Passed footprint intersections, passage, flight, contact and',checks,'routes')
