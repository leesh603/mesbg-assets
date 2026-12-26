// The path is a ground projection. Height, wing beats and touchdown are
// visual only, so a flyer cannot claim a cell while crossing another unit.
const Motion=(()=>{
  const clamp=x=>Math.min(1,Math.max(0,x))
  function ease(x){
    const u=clamp(x)
    return u*u*(3-2*u)
  }
  function start(plan,unit,time,screen){
    const from=screen(plan.path[0]), to=screen(plan.to)
    const distance=Math.hypot(to.x-from.x,to.y-from.y)
    const fly=unit.fly && distance>0
    const mounted=unit.art===8
    const duration=fly?1120+Math.min(1350,distance*1.9):
      distance/(mounted ? .224:.139)+(distance?160:0)
    return {...plan,time,from,destination:to,duration,fly,mounted,distance}
  }
  function sample(order,t){
    const {duration,time,fly,distance,from,destination:to,mounted}=order
    const u=duration?clamp((t-time)/duration):1
    // Ease into a constant stride and decelerate for the last plant.
    const ramp=Math.min(.45,160/Math.max(1,duration))
    const d=Math.min(u,1-u)
    const travel=(d<ramp?d*d/(2*ramp):d-ramp/2)/(1-ramp)
    const progress=fly?ease((u-.16)/.70):u<.5?travel:1-travel
    const x=from.x+(to.x-from.x)*progress,y=from.y+(to.y-from.y)*progress
    const stride=mounted?76:58
    const frame=Math.round(progress*distance/(stride*1.55)*16)%16
    if(!fly)return {x,y,progress,frame,lift:0,height:0}
    // Downstroke, climb out of the playfield, traverse, flare and settle.
    const height=ease((u-.08)/.36)*ease((1-u)/.38)
    const lift=height*(68+ease(distance/360)*(Math.max(from.y,to.y)-64))
      - (u<.14 ? 8*Math.sin(Math.PI*u/.14) : 0)
    const wing=u<.13?0:u<.18?1:u<.29?2:u<.35?1:u<.44?0:
      u<.73?1:u<.83?0:u<.89?1:u<.96?2:1
    const phase=u<.38?'이륙':u<.64?'비행 중':'착지'
    return {x,y,progress,lift,height,wing,phase}
  }
  return {start,sample}
})()
if(typeof module!=='undefined')module.exports=Motion
