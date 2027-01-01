// Touch the exported game with a clean save. The local server should expose /warband/.
const {chromium}=require('playwright')
const {PNG}=require('pngjs')
const {join}=require('node:path')
const assert=require('node:assert/strict')
const dir=process.env.WARBAND_CAPTURES || require('node:os').tmpdir()
async function check(browser){
  const page=await browser.newPage({viewport:{width:844,height:390},hasTouch:true})
  const errors=[]
  page.on('pageerror',e=>errors.push(e.message))
  page.on('console',m=>{if(/ERROR|SCRIPT|Uncaught/.test(m.text()))errors.push(m.text())})
  await page.goto('http://127.0.0.1:8931/warband/?raid=smaug')
  await page.waitForSelector('#load',{state:'detached',timeout:55000})
  async function snap(label,delay){
    await page.waitForTimeout(delay)
    const image=PNG.sync.read(await page.screenshot({path:join(dir,'web-'+label+'.png')}))
    // The red region of the boss health bar at the top of the display.
    let health=0
    for(let x=259;x<618;x++){
      const i=(22*image.width+x)*4
      if(image.data[i]>125 && image.data[i+1]<100) health++
    }
    console.log(label,health,errors.slice(0,2))
    return health
  }
  async function tap(x,y){
    await page.touchscreen.tap(Math.round(422+(x-640)*390/720),Math.round(y*390/720))
    await page.waitForTimeout(520)
  }
  const initial=await snap('head',2400)
  await tap(1144,661)
  await tap(195,215)
  await snap('move',500)
  await tap(86,239)
  await tap(1088,50)
  await tap(1088,50)
  await tap(1144,661)
  const second=await snap('tail',2400)
  await tap(1198,50)
  const last=await snap('finish',20000)
  assert.deepEqual(errors,[])
  assert(initial>250 && second<initial && second>200 && last<second)
  console.log('PASS touch raid, changing parts and auto')
}
;(async()=>{
  const browser=await chromium.launch({headless:false,executablePath:process.env.CHROMIUM || '/usr/bin/chromium',
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  try{await check(browser)}finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
