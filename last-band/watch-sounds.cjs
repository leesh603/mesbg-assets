// Original stereo effects. No recordings. Run with node watch-sounds.cjs.
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const rate = 32000, dir = path.join(__dirname, 'game', 'watch_audio')
let seed = 17784
const random = () => ((seed = Math.imul(seed, 1664525) + 1013904223 >>> 0) / 4294967296)
const index = t => Math.floor(t * rate)
const smooth = t => t <= 0 ? 0 : t >= 1 ? 1 : t*t*(3-2*t)
const gain = hz => 1 - Math.exp(-6.28318 * hz/rate)
function sound(file, seconds, draw) {
  const channels = [new Float64Array(index(seconds)), new Float64Array(index(seconds))]
  // Coloured noise. Smooth the leading edge and the end of every component.
  function wash(start, duration, attack, low, high, level, pan=0, tail=2) {
    let a = 0, b = 0, c = 0
    const lo = gain(low), hi = gain(high)
    const left = Math.sqrt(1-pan), right = Math.sqrt(1+pan)
    for (let j=0, i=index(start); j<index(duration) && i<channels[0].length; j++, i++) {
      a += hi * (2*random()-1-a)
      b += hi * (a-b)
      c += lo * (b-c)
      const t = j / rate, u = t/duration
      const wave = (b-c) * level * smooth(t/attack) * smooth((duration-t)/Math.min(.15, duration*.45)) * Math.exp(-tail*u)
      channels[0][i] += wave * left
      channels[1][i] += wave * right
    }
  }
  draw(wash)
  const pcm = Buffer.alloc(channels[0].length*4)
  let peak = 0, power = 0
  for (const x of channels) {
    let dc = 0
    for (let j=0;j<x.length;j++) {
      dc += .006*(x[j]-dc)
      x[j] = Math.tanh((x[j]-dc)*2.35) * smooth(j/150)*smooth((x.length-j)/960)
      peak = Math.max(peak,Math.abs(x[j]))
      power += x[j]*x[j]
    }
  }
  const rms = Math.sqrt(power/(2*channels[0].length))
  const norm = Math.min(.71/peak, .125/rms)
  assert.ok(rms*norm > .048 && norm*peak <= .72)
  channels.forEach((ch, c) => ch.forEach((sample,j) => pcm.writeInt16LE(Math.round(32767*norm*sample),4*j+2*c)))
  const h = Buffer.alloc(44)
  h.write('RIFF'); h.writeUInt32LE(36+pcm.length,4); h.write('WAVEfmt ',8)
  h.writeUInt32LE(16,16); h.writeUInt16LE(1,20); h.writeUInt16LE(2,22)
  h.writeUInt32LE(rate,24); h.writeUInt32LE(rate*4,28); h.writeUInt16LE(4,32)
  h.writeUInt16LE(16,34); h.write('data',36); h.writeUInt32LE(pcm.length,40)
  const out = Buffer.concat([h,pcm])
  const dest = path.join(dir,file+'.wav')
  console.log(file,'peak', (20*Math.log10(peak*norm)).toFixed(1),'rms', (20*Math.log10(rms*norm)).toFixed(1))
  if (process.argv.includes('--check')) assert.ok(fs.readFileSync(dest).equals(out),file)
  else {fs.mkdirSync(dir,{recursive:true});fs.writeFileSync(dest,out)}
}
sound('pitchwood', 1.72, w => {
  w(0,1.7,.16,54,265,1.85,0,2.7)
  for(const side of [-1,1]){
    w(.09,1.58,.24,240,1450,.33,.75*side)
    for(let i=0;i<26;i++) {
      const t=.13+random()**1.4*1.42
      w(t,.044+.08*random(),.004,660,3500,.04+.09*random(),side*random(),5)
    }
  }
  w(.12,.84,.074,88,540,1.06)
})
sound('standard', 1.52, w => {
  // Canvas caught by a gust, then a leather harness under load.
  w(0,1.5,.22,75,570,1.25)
  for(let side of [-1,1])w(.08,1.38,.35,430,2270,.16,side*.8)
  for(const [t,side] of [[.12,-.4],[.52,.4],[.73,.1]]) {
    w(t,.31,.033,52,255,1.69,side)
    w(t,.3,.08,223,1170,.52,side)
    for (let j=0;j<7;j++)w(t+.074+.09*random(),.083,.006,1040,3680,.06,side,4)
  }
})
sound('vault', 1.31, w => {
  // First reflection 65 ms after contact. The wall reflections diffuse
  // across the stereo field and high frequencies die away first.
  w(.065,1.23,.095,48,310,1.35,0,3)
  for(const side of [-1,1]) {
    w(.093,1.15,.12,84,720,.54,side*.8,3)
    for(let j=0;j<58;j++) {
      const t = .065+.78*random()**2
      w(t,.146+.2*t,.014,180,2600-1850*t,.14*Math.exp(-3*t),side*random(),4)
    }
  }
})
