// Axial coordinates. A regular footprint consists of complete rings.
// Convert diameters to odd widths, using three small hexes per 25 mm.
const Hex = (() => {
  const directions = [[1,0],[0,1],[-1,1],[-1,0],[0,-1],[1,-1]]
  function radius(mm) {
    return Math.max(0, Math.round((3 * mm / 25 - 1) / 2))
  }
  function distance(a,b) {
    const q=a.q-b.q, r=a.r-b.r
    return Math.max(Math.abs(q),Math.abs(r),Math.abs(q+r))
  }
  function cells(center,n) {
    const result=[]
    for(let q=-n;q<=n;q++){
      for(let r=Math.max(-n,-n-q);r<=Math.min(n,n-q);r++){
        result.push({q:center.q+q,r:center.r+r})
      }
    }
    return result
  }
  function nearest(q,r) {
    const s=-q-r
    let x=Math.round(q), y=Math.round(r), z=Math.round(s)
    const dx=Math.abs(x-q),dy=Math.abs(y-r),dz=Math.abs(z-s)
    if(dx>dy && dx>dz)x=-y-z
    else if(dy>dz)y=-x-z
    return {q:x,r:y}
  }
  function gap(a,b) {
    return distance(a,b)-a.radius-b.radius-1
  }
  // Trace a direct order, including both endpoints. Ground movement
  // stops before a blocked step. A flyer only needs a legal landing.
  function trace(unit,goal,others,inBounds){
    const count=distance(unit,goal)
    const path=[{q:unit.q,r:unit.r}]
    let last=0,block=null
    for(let i=1;i<=count;i++){
      const step=nearest(unit.q+(goal.q-unit.q)*i/count,unit.r+(goal.r-unit.r)*i/count)
      const obstacle=others.find(u=>distance(step,u)<=unit.radius+u.radius)
      if(!inBounds(step,unit.radius))break
      if(obstacle){
        if(last===path.length-1)block=obstacle
        if(!unit.fly)break
      }else{
        block=null
        last=i
      }
      path.push(step)
    }
    path.length=last+1
    return {path,block,to:path[last],steps:last}
  }
  return {directions,radius,distance,cells,nearest,gap,trace}
})()
if(typeof module!=='undefined')module.exports=Hex
