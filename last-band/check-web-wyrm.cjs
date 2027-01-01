// Touch the exported game with a clean save. The local server should expose /warband/.
const {chromium}=require('playwright')
const {PNG}=require('pngjs')
const {join}=require('node:path')
const assert=require('node:assert/strict')
const dir=process.env.WARBAND_CAPTURES || require('node:os').tmpdir()
async function check(browser){
  const page=await browser.newPage({viewport:{width:844,height:390},hasTouch:true})
  const errors=[]
  let blastImage
  page.on('pageerror',e=>errors.push(e.message))
  page.on('console',m=>{if(/ERROR|SCRIPT|Uncaught/.test(m.text()))errors.push(m.text())})
  await page.goto('http://127.0.0.1:8931/warband/?raid=smaug')
  await page.waitForSelector('#load',{state:'detached',timeout:55000})
  async function snap(label,delay){
    await page.waitForTimeout(delay)
    const image=PNG.sync.read(await page.screenshot({path:join(dir,'web-'+label+'.png')}))
    if(label==="blast")blastImage=image
    // The red region of the boss health bar at the top of the display.
    let health=0
    for(let x=259;x<(618);x++){
      const i=(18*image.width+x)*4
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
  await tap(264,235)
  await snap('move',500)
  await tap(158,255)
  await tap(903,660) // Body only. Keep the throat intact.
  await tap(1088,50)
  await tap(1088,50)
  await tap(1144,661)
  const bite=await snap('bite',2150)
  await tap(1144,661)
  const roar=await snap('roar',2150)
  await tap(1144,661)
  const blast=await snap('blast',2250)
  // Read the telegraph off the rendered board. Move both front ranks to cover so that
  // a defeat overlay cannot masquerade as the next attack in this test.
  const lanes=[]
  for(let x=0;x<6;x++){
    const col=Math.round(422+(158+106*x-34-640)*390/720)
    const p=(Math.round(266*390/720)*blastImage.width+col)*4
    if(blastImage.data[p+1]-blastImage.data[p]>28)lanes.push(x)
  }
  assert.equal(lanes.length,2)
  if(!lanes.includes(4)){
    for(const y of [255,425]){
      await tap(158+106*4,y-20)
      await tap(158+106*lanes[1],y)
    }
  }
  await tap(1144,661)
  const recover=await snap('recover',2600)
  await tap(1198,50)
  const last=await snap('finish',29000)
  assert.deepEqual(errors,[])
  assert(initial>250 && bite<initial && bite>160)
  assert(blast>80 && blast<=roar && roar<=bite)
  assert(recover>65 && recover<=blast && last<50)
  console.log('PASS touch raid, fixed head and inferno shelter and auto')
}
;(async()=>{
  const browser=await chromium.launch({headless:false,executablePath:process.env.CHROMIUM || '/usr/bin/chromium',
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  try{await check(browser)}finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
