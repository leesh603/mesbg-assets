// On an isolated loopback export, with Playwright available and a display.
// Run node check-web-road.cjs http://127.0.0.1:8931/warband/ [capture-directory]
// Touch the actual Godot canvas. Compare roster rows after restoring the
// company and confirm the two gold switches over the live battlefield.
const {PNG} = require('pngjs')
const {join} = require('node:path')
const {tmpdir} = require('node:os')
const {mkdtempSync} = require('node:fs')
const dir=process.argv[3] || process.env.WARBAND_CAPTURES || mkdtempSync(join(tmpdir(),'road-'))
function sameRoster(a,b) {
  let changed=0, n=0
  for(let y=57;y<298;y++) for(let x=43;x<510;x++){
    const i=(y*a.width+x)*4
    n++
    if(Math.abs(a.data[i]-b.data[i])+Math.abs(a.data[i+1]-b.data[i+1])+Math.abs(a.data[i+2]-b.data[i+2])>85) changed++
  }
  return changed/n
}
// The battlefield light also tints the controls. Compare the median fill
// against the inactive log button in the same frame to reject flashes,
// cold maps, bright glyphs and the gold bevel on an inactive button.
function warmth(image, x) {
  const pixels=[]
  for(let y=8;y<32;y++) for(let u=x-15;u<x+15;u++){
    const i=(y*image.width+u)*4
    pixels.push(image.data[i]-image.data[i+2])
  }
  return pixels.sort((a,b)=>a-b)[pixels.length/2]
}
const { chromium } = require('playwright')
const assert = require('node:assert/strict')
const address = process.argv[2] || 'http://127.0.0.1:8931/warband/'
assert(['127.0.0.1', 'localhost'].includes(new URL(address).hostname))

async function check(browser) {
  const page = await browser.newPage({viewport: {width: 844, height: 390}, hasTouch: true})
  const errors = []
  page.on('pageerror', e => errors.push(e.message))
  page.on('console', m => { if (/ERROR|SCRIPT|Uncaught/.test(m.text())) errors.push(m.text()) })
  const at = Date.now()
  await page.goto(address+'?v=draft-check')
  await page.waitForSelector('#load',{state:'detached',timeout:55000})
  async function snap(label) {
    await page.waitForTimeout(1850)
    const shot = await page.screenshot({path:join(dir,'mobile-'+label+'.png')})
    console.log('touch', label, Date.now()-at)
    return PNG.sync.read(shot)
  }
  async function tap(x,y) {
    const size=page.viewportSize()
    const scale=Math.min(size.width/1280,size.height/720)
    await page.touchscreen.tap(size.width*.5+(x-640)*scale,size.height*.5+(y-360)*scale)
    await page.waitForTimeout(980)
  }
  await snap('title')
  await tap(270,328)
  await snap('limits')
  await tap(880,616)
  await snap('draft')
  await tap(672,308)
  await tap(791,126)
  await snap('picks')
  await tap(1064,621)
  const roster = await snap('company')
  await page.reload()
  await page.waitForSelector('#load',{state:'detached',timeout:55000})
  await snap('return')
  await tap(272,322)
  const loaded=await snap('resume')
  const drift=sameRoster(roster,loaded)
  console.log('Roster pixel drift',drift)
  assert.ok(drift<.045, 'Roster changed on reload')
  await tap(965,616)
  await snap('chapter')
  await tap(648,640)
  await snap('chart')
  await tap(1124,647)
  await snap('deploy')
  await tap(1200,650)
  await page.waitForTimeout(3900)
  const before=await snap('field')
  const edge=640+844/2*720/390
  await tap(edge-128,38)
  await tap(edge-128,38)
  await tap(edge-48,38)
  await tap(edge-96,650)
  const after=await snap('advance')
  for(const x of [775,818]){
    const a=warmth(before,x)-warmth(before,731), b=warmth(after,x)-warmth(after,731)
    console.log('Switch',x,a,b)
    assert.ok(a<14 && b>=16 && b>a+10,'Speed or automatic switch failed to light')
  }
  await page.waitForTimeout(3900)
  await snap('march')
  console.log('Captures',dir)
  assert.deepEqual(errors,[])
  console.log('PASS mobile session')
}
;(async () => {
  const browser = await chromium.launch({headless:false, executablePath:process.env.CHROMIUM || '/usr/bin/chromium',
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  try { await check(browser) } finally { await browser.close() }
})().catch(error => { console.error(error); process.exitCode = 1 })
