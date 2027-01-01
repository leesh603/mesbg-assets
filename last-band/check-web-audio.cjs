// On an isolated loopback export, with Playwright available and a display.
// The meter runs on the audio thread so a blocked main thread cannot hide gaps.
const { chromium } = require('playwright')
const assert = require('node:assert/strict')
const address = process.argv[2] || 'http://127.0.0.1:8931/warband/'
assert(['127.0.0.1', 'localhost'].includes(new URL(address).hostname))

async function check(browser) {
  const page = await browser.newPage({viewport: {width: 844, height: 390}, hasTouch: true})
  const errors = []
  page.on('pageerror', e => errors.push(e.message))
  page.on('console', m => { if (/ERROR|SCRIPT|Uncaught/.test(m.text())) errors.push(m.text()) })
  await page.addInitScript(() => {
    window.meters = []
    const connect = AudioNode.prototype.connect
    AudioNode.prototype.connect = function(dest, ...args) {
      if (this.constructor.name === 'AudioWorkletNode') window.field ??= this.context // the page puts a ceiling between
      if (dest === this.context.destination) {
        const meter = this.context.createAnalyser()
        connect.call(this, meter)
        window.meters.push({meter, kind: this.constructor.name})
      }
      return connect.call(this, dest, ...args)
    }
  })
  await page.goto(address)
  await page.waitForSelector('#load', {state:'detached', timeout:49000})
  await page.waitForTimeout(1200)
  async function tap(x, y) {
    const k = 390/720
    await page.touchscreen.tap((844-1280*k)/2+x*k, y*k)
    await page.waitForTimeout(410)
  }
  await tap(374,618)
  await page.waitForTimeout(880)
  await tap(953,348) // music off
  await page.waitForTimeout(1700)
  await page.evaluate(async () => {
    const ctx = window.field
    const code = `class Probe extends AudioWorkletProcessor {
      process(inputs) {
        let peak = 0
        for (const x of inputs[0][0] || []) peak = Math.max(peak, Math.abs(x))
        this.port.postMessage([currentTime, peak])
        return true
      }
    }
    registerProcessor('probe', Probe)`
    const url = URL.createObjectURL(new Blob([code], {type:'text/javascript'}))
    await ctx.audioWorklet.addModule(url)
    URL.revokeObjectURL(url)
    const probe = new AudioWorkletNode(ctx, 'probe')
    // The game has a separate context for the soundtrack.
    for (const {meter} of meters) if (meter.context === ctx) meter.connect(probe)
    window.blocks = []
    probe.port.onmessage = e => blocks.push(e.data)
    probe.connect(ctx.destination)
    window.mixer = ctx
  })
  await tap(965,284)
  const result = await page.evaluate(async () => {
    const start = mixer.currentTime
    const wait = ms => new Promise(resolve => setTimeout(resolve, ms))
    for (const at of [.45, 1.37, 2.5, 3.5]) {
      while (mixer.currentTime-start < at) {
        if (mixer.state !== 'running') throw Error('audio context suspended')
        await wait(20)
      }
      const end = performance.now()+190
      while (performance.now() < end) {} // simulate four expensive render frames
    }
    await wait(450)
    const span = blocks.filter(([t]) => t >= start && t < start+4)
    let peak = 0, silent = 0, longest = 0, run = 0
    for (const [, x] of span) {
      peak = Math.max(peak, x)
      if (x === 0) { silent++; run++ } else run = 0
      longest = Math.max(longest,run)
    }
    const ms = n => Math.round(n*128000/mixer.sampleRate)
    return {duration:ms(span.length), peak, silent:ms(silent), longest:ms(longest)}
  })
  console.log(result)
  assert.deepEqual(errors, [])
  assert(result.duration >= 3980 && result.peak > .02 && result.peak < 1)
  assert(result.longest < 10 && result.silent < 30)
  console.log('PASS Web Audio under rendering stalls')
}

;(async () => {
  const browser = await chromium.launch({headless:false, executablePath:process.env.CHROMIUM || '/usr/bin/chromium',
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader']})
  try { await check(browser) } finally { await browser.close() }
})().catch(error => { console.error(error); process.exitCode = 1 })
