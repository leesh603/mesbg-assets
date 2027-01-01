// Touch the exported game with a clean save. The local server should expose /warband/.
const {chromium}=require('playwright')
const {PNG}=require('pngjs')
const {join}=require('node:path')
const assert=require('node:assert/strict')
const dir=process.env.WARBAND_CAPTURES || require('node:os').tmpdir()
async function check(browser){
  const page=await browser.newPage({viewport:{width:844,height:390},hasTouch:true})
  const errors=[]
  let skyImage
  page.on('pageerror',e=>errors.push(e.message))
  page.on('console',m=>{if(/ERROR|SCRIPT|Uncaught/.test(m.text()))errors.push(m.text())})
  await page.goto('http://127.0.0.1:8931/warband/?raid=smaug')
  await page.waitForSelector('#load',{state:'detached',timeout:55000})
  async function snap(label,delay,compact=false){
    await page.waitForTimeout(delay)
    const image=PNG.sync.read(await page.screenshot({path:join(dir,'web-'+label+'.png')}))
    if(label==="sky")skyImage=image
    // The red region of the boss health bar at the top of the display.
    let health=0
    for(let x=compact?147:259;x<(compact?247:618);x++){
      const i=((compact?35:18)*image.width+x)*4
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
  await tap(379,219)
  await snap('move',500)
  await tap(273,245)
  await tap(903,660) // Body only. Keep the fire sac intact for the north attack.
  await tap(1088,50)
  await tap(1088,50)
  await tap(1144,661)
  const north=await snap('north',2200,true)
  await tap(1144,661)
  const west=await snap('tail',2200)
  await tap(1144,661)
  const sky=await snap('sky',2300,true)
  // Read the telegraph off the rendered board. Leave Thorin safe so that
  // a defeat overlay cannot masquerade as the south landing in this test.
  const lanes=[]
  for(let x=0;x<6;x++){
    const col=Math.round(422+(352+106*x-34-640)*390/720)
    const p=(Math.round(296*390/720)*skyImage.width+col)*4
    if(skyImage.data[p+1]-skyImage.data[p]>28)lanes.push(x)
  }
  assert.equal(lanes.length,2)
  if(!lanes.includes(4)){
    await tap(352+106*4,265)
    await tap(352+106*lanes[1],285)
  }
  await tap(1144,661)
  const south=await snap('south',2300)
  await tap(1198,50)
  const last=await snap('finish',29000)
  assert.deepEqual(errors,[])
  assert(initial>250 && west<initial && west>160)
  assert(north>40 && sky>25 && sky<=north)
  assert(south>100 && south<=west && last<50)
  console.log('PASS touch raid, changing parts and auto')
}
;(async()=>{
  const browser=await chromium.launch({headless:false,executablePath:process.env.CHROMIUM || '/usr/bin/chromium',
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  try{await check(browser)}finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
