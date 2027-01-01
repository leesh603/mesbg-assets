// On a clean loopback export only. Use real touch input on the Godot canvas.
const {chromium} = require('playwright')
const assert = require('node:assert/strict')
const address = process.argv[2] || 'http://127.0.0.1:8931/warband/'
assert(['127.0.0.1','localhost'].includes(new URL(address).hostname))
async function check(browser) {
  const page = await browser.newPage({viewport:{width:844,height:390},hasTouch:true})
  const errors=[], songs=[]
  page.on('pageerror',e=>errors.push(e.message))
  page.on('response',r=>{
    if(r.url().includes('/score/'))songs.push([new URL(r.url()).pathname.split('/').pop(),r.status()])
  })
  await page.addInitScript(()=>{
    window.starts=[]
    const proto=AudioBufferSourceNode.prototype, start=proto.start, stop=proto.stop
    proto.start=function(...args){
      if(this.tune){
        this.offsetAtStart=args[1]||0
        starts.push(this)
      }
      return start.apply(this,args)
    }
    proto.stop=function(...args){
      if(this.tune)this.stopped=true
      return stop.apply(this,args)
    }
  })
  await page.goto(address)
  await page.waitForSelector('#load',{state:'detached',timeout:54000})
  await page.waitForTimeout(1200)
  const tap=async(x,y)=>{
    const s=390/720
    await page.touchscreen.tap(422+(x-640)*s,y*s)
    await page.waitForTimeout(650)
  }
  await tap(641,86)
  await page.waitForFunction(()=>starts.some(s=>s.tune==='08-refuge'),null,{timeout:12000})
  await tap(374,618)
  const read=()=>page.evaluate(()=>starts.map(s=>[s.tune,s.buffer.duration,s.loop,s.context.state,!!s.stopped]))
  const first=await read()
  console.log(first)
  assert.equal(first.length,1)
  const [name,length,loop,state]=first[0]
  assert.equal(name,'08-refuge')
  assert(length>239&&length<241&&loop&&state==='running')
  await tap(953,348) // off
  await page.waitForFunction(()=>starts[0].stopped,null,{timeout:6000})
  await tap(953,348) // low
  await page.waitForFunction(()=>starts.length===2,null,{timeout:5000})
  await tap(953,348) // full
  assert.deepEqual((await read()).map(s=>[s[0],s[4]]),[['08-refuge',true],['08-refuge',false]])
  assert.deepEqual(songs,[['08-refuge.mp3',200]])
  assert.deepEqual(errors,[])
  console.log('PASS title playback, settings, mute, restart, volume change without a second download')
  await tap(-76,41) // settings back, relative to the wide viewport edge
  await tap(270,328) // new expedition
  await page.waitForFunction(()=>starts.some(s=>s.tune==='09-bag-end'),null,{timeout:10000})
  await tap(880,616) // draft
  await tap(672,308)
  await tap(791,126)
  await tap(1064,621) // camp
  await tap(408,43) // bonds
  const result=await read()
  const bag=result[2]
  assert.deepEqual(result.map(s=>[s[0],s[4]]),[['08-refuge',true],['08-refuge',true],['09-bag-end',false]])
  assert(bag[1]>275&&bag[1]<276&&bag[2]&&bag[3]==='running')
  assert.deepEqual(songs,[['08-refuge.mp3',200],['09-bag-end.mp3',200]])
  assert.deepEqual(errors,[])
  console.log('PASS Bag End continuous through expedition setup',bag)
  await tap(-76,41) // bonds to camp
  await tap(965,616) // chapter
  await tap(648,640) // map
  assert.deepEqual(await read(),result)
  await tap(1124,647) // deploy
  await page.waitForFunction(()=>starts.length===4,null,{timeout:10000})
  await page.waitForTimeout(1600)
  await tap(1200,650) // first battle
  await page.waitForTimeout(1500)
  const field=await read()
  assert.equal(field.length,4)
  assert.deepEqual(field[3],first[0])
  const offsets=await page.evaluate(()=>starts.map(s=>s.offsetAtStart))
  assert.equal(offsets[0],0)
  assert(offsets[1]>0 && offsets[3]>offsets[1] && offsets[3]<length)
  assert.equal(offsets[2],0)
  assert.deepEqual(songs,[['08-refuge.mp3',200],['09-bag-end.mp3',200]])
  assert.deepEqual(errors,[])
  console.log('PASS Bag End on map, Refuge resumes in battle', offsets)
  // Hold the result screen, then fail the first late battle music request.
  await page.evaluate(()=>window.bandMusic('04-ashes',2))
  await page.waitForFunction(()=>starts.at(-1)?.tune==='04-ashes')
  assert(await page.evaluate(()=>starts.at(-1).loop))
  let attempts=0
  await page.route('**/score/06-basalt.mp3',route=>++attempts===1
    ? route.fulfill({status:503,body:''}) : route.continue())
  await page.evaluate(()=>window.bandMusic('06-basalt',2))
  await page.waitForFunction(()=>starts.at(-1)?.tune==='06-basalt'&&!starts.at(-1).fallback,null,{timeout:18000})
  assert(attempts>=2)
  await page.evaluate(async()=>{
    await starts.at(-1).context.suspend()
    window.dispatchEvent(new Event('pageshow'))
  })
  await page.waitForFunction(()=>starts.at(-1).context.state==='running')
  assert.deepEqual(errors,[])
  console.log('PASS result loop, late battle retry and pageshow recovery')
}
;(async () => {
  const browser = await chromium.launch({headless:false, executablePath:process.env.CHROMIUM || '/usr/bin/chromium',
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  try { await check(browser) } finally { await browser.close() }
})().catch(error => { console.error(error); process.exitCode = 1 })
