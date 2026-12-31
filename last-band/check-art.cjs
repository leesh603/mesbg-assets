// Run after pack-field.cjs. Verify the game textures, including both
// optional pose pages, independently of the source plate importer.
const fs = require('node:fs')
const {createHash} = require('node:crypto')
const {PNG} = require('pngjs')
const assert = require('node:assert/strict')
const {width,height,slots,density,detailPath} = require('./field-poses.cjs')
const details = require('./game/details.json')
const {histogram} = require('./sprite-palette.cjs')
const indexed = new Set(fs.readFileSync(__dirname+'/art/indexed.txt','utf8').trim().split(/\s+/))
const palettes = new Map()
for(const id of indexed)assert(Object.hasOwn(details,id),'Missing indexed detail '+id)
const hash = file=>createHash('sha256').update(fs.readFileSync(__dirname+'/'+file)).digest('hex')
const versions = require('./game/field/versions.json')
const sheets = fs.readdirSync(__dirname+'/game/field').filter(f=>f.endsWith('.png')).sort()
assert.deepEqual(Object.keys(versions).map(id=>id+'.png').sort(),sheets)
for(const sheet of sheets)
  assert.equal(versions[sheet.slice(0,-4)],hash('game/field/'+sheet).slice(0,16),'Repack '+sheet)
assert.equal(hash('art/reference/dain_boar.png'),'78fb3e7382be22ca595efa7288cf062200801be7784b4a2b0f14080f01639554','Restore the approved Dáin style master')
assert.equal(hash('art/reference/glorfindel.png'),'dd4138aa41e9ac83624d63b74253bec3c1baff9d2fc414043d278e3506d89cf8','Restore the proportion reference')
assert.deepEqual(fs.readdirSync(__dirname+'/game/details').filter(f=>f.endsWith('.png')).sort(),Object.keys(details).map(id=>id+'.png').sort())
const roster = require('./game/roster.json')
for(const [id,version] of Object.entries(details)){
  assert(roster[id],id)
  assert.equal(hash('game/'+detailPath(id)+'.png').slice(0,16),version,'Refresh details.json for '+id)
}
const catalog = require('./game/field/catalog.json')
const original = JSON.parse(fs.readFileSync(__dirname+'/game/battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const order = original.concat(catalog.map(unit=>unit.id))
const read = key=>PNG.sync.read(fs.readFileSync(__dirname+'/game/'+key+'.png'))
const proof = process.argv.includes('--proof')
const silhouettes = new Map(), comparisons = []
const stats = Array(10).fill(0)
const N=48

function check(src,sx,sy,index,k,width,height){
  const id=order[index], left=sx*width, top=sy*height
  const palette=palettes.get(id)
  let x0=width, y0=height, x1=-1, y1=-1
  const mask=Buffer.alloc(width*height)
  for(let y=0;y<height;y++)for(let x=0;x<width;x++){
    const i=4*((top+y)*src.width+left+x)
    if(!src.data[i+3])continue
    if(palette && (src.data[i+3]!==255 || !palette.has(src.data.readUIntBE(i,3))))
      throw Error(id+' has partial alpha or off-palette colour in pose '+k+' at '+[x,y])
    x0=Math.min(x0,x); x1=Math.max(x1,x)
    y0=Math.min(y0,y); y1=Math.max(y1,y)
    mask[y*width+x]=1
  }
  if(proof&&x1<0&&k>0)return
  assert(x1>=0,id+' has no pixels in pose '+k)
  assert(x0>0&&x1<width-1&&y0>0&&y1<height-1,id+' clipped in pose '+k)
  const w=x1+1-x0,h=y1+1-y0
  // Ignore registration, colour and unused transparent margin.
  const core=Buffer.alloc(w*h)
  for(let y=0;y<h;y++)mask.copy(core,y*w,(y+y0)*width+x0,(y+y0)*width+x0+w)
  const key=w+'x'+h+':'+createHash('sha256').update(core).digest('hex')
  const prior=silhouettes.get(key)
  if(prior&&prior.id!==id)throw Error(id+' '+k+' reuses the outline of '+prior.id+' '+prior.pose)
  silhouettes.set(key,{id,pose:k})
  if(density(id)===1||width>160)stats[k]++
  if(k!==0||density(id)>1&&width===160)return
  // Scale without changing aspect, and centre on the lower edge.
  const bits=new Uint32Array(N*N/32)
  const q=Math.max(w,h)/N
  let size=0
  for(let y=0;y<N;y++)for(let x=0;x<N;x++){
    const u=Math.floor(w/2+(x+.5-N/2)*q),v=Math.floor(h-(N-.5-y)*q)
    if(v<0||u<0||u>=w||!core[v*w+u])continue
    const j=N*y+x
    bits[j>>5]|=1<<(j&31)
    size++
  }
  comparisons.push({id,bits,size})
}

assert.deepEqual([...order].sort(),Object.keys(roster).sort())
let sheet=read('band')
for(const [i,id] of order.entries()){
  const j=i-original.length
  if(j>=0&&j%8===0)sheet=read('field/page'+Math.floor(j/8))
  if(!proof&&j>=0)assert(!('frames' in catalog[j]),id+' uses a draft pose table')
  const scale=density(id)
  if(scale>1){
    const hd=read(detailPath(id)), w=width*scale, h=height*scale
    assert(hd.width===w*10&&hd.height===h,id+' detailed strip size')
    if(indexed.has(id)){
      const colors=histogram(hd.data)
      const lance=fs.existsSync(__dirname+'/art/lances/'+id+'-hd.png')
      assert(colors.size<=(lance?40:32),id+' palette expanded to '+colors.size)
      palettes.set(id,colors)
    }
    for(let k=0;k<10;k++)check(hd,k,0,i,k,w,h)
  }
  if(scale===1||Object.hasOwn(details,id)){
    for(let k=0;k<slots.length;k++)check(sheet,k,j<0?i:j%8,i,k,width,height)
  }
}
for(const [name,slot] of [['actions',8],['fallen',9]]){
  for(let i=0;i<order.length;i++){
    if(i%100===0)sheet=read('field/'+name+Math.floor(i/100))
    if(density(order[i])===1||Object.hasOwn(details,order[i]))check(sheet,i%10,Math.floor(i%100/10),i,slot,width,height)
  }
}
if(!proof)assert.deepEqual(stats,Array(slots.length+2).fill(order.length))
console.log('PASS',comparisons.length,'characters, counts by pose',stats.join(' / '),'independent of colour and margin')
console.log('PASS',palettes.size,'indexed strips share colours with the field at all ten poses')

// Each portrait is cut from the corresponding full drawing. Keep the crest,
// open mask and the shoulders in frame even as the rider changes posture.
const heads=read('heads'), faces=require('./game/faces.json')
for(const form of ['foot','foot_mace','mounted','mounted_sheet','fellbeast']){
  const id='witchking_'+form, n=order.indexOf(id), src=read('details/'+id)
  const [sx,sy,size]=faces[id]
  assert.equal(size,30)
  // Sample the central 15 pixels so the flaming blade beside the rider
  // cannot be mistaken for the tall front spike. Leave room above its tip.
  const crownWidth = new Uint8Array(60)
  let silver=0, shadow=0, shoulder=0
  for(let y=0;y<60;y++)for(let x=0;x<60;x++){
    const i=((2*sy+y)*src.width+2*sx+x)*4
    const j=((Math.floor(n/26)*60+y)*heads.width+n%26*60+x)*4
    assert.equal(src.data.readUInt32BE(i),heads.data.readUInt32BE(j),id+' stale portrait')
    if(!src.data[i+3])continue
    if(x>=23 && x<=37)crownWidth[y]++
    if(x>18 && x<46 && y<32 && src.data[i+1]>155)silver++
    if(x>18 && x<46 && y>=30 && y<53 && src.data[i+1]<45)shadow++
    if(y>=53)shoulder++
  }
  assert(!crownWidth[0],id+' clipped crown tip')
  for(const y of [6,10,14]){
    assert(crownWidth[y]>0 && crownWidth[y]<=7,id+' missing or broad front spike')
  }
  assert(crownWidth[32]>=12,id+' missing circlet')
  assert(silver>10 && shadow>65 && shoulder>120,id+' portrait framing '+[silver,shadow,shoulder])
}

// The unmounted swordsman leads with his burning blade at contact.
// A fist thrust with the sword hanging by his knee must fail this check.
{
  const id='witchking_foot', strip=read(detailPath(id))
  const cell=width*density(id), start=slots.indexOf('attack')*cell
  let litColumns=0
  for(let x=Math.floor(cell*.70);x<cell;x++){
    for(let y=120;y<165;y++){
      const i=((y*strip.width)+start+x)*4
      const [r,g,b,a]=strip.data.subarray(i,i+4)
      if(a && r>178 && g<186 && b<87){
        litColumns++
        break
      }
    }
  }
  assert(litColumns>=50,id+' sword no longer projects forward on contact')
}

// The original matte was quantized into each unit's own palette. These
// colours are legitimate armour and skin inside the silhouette. Check only
// exposed pixels, separately for every pose of the two corrected strips.
for(const [id,colours] of Object.entries({
  morgul_knight:[0x756d6e,0x938075,0x746256,0x5e514b,0x4c4346],
  goblin_king:[0xb29380,0x977a6b,0x775e47]
})){
  const strip=read(detailPath(id)), cell=width*density(id)
  const offsets=[-4,4,-4*strip.width,4*strip.width]
  const {data}=strip
  for(let f=0;f<10;f++){
    let fringe=0
    for(let y=0;y<strip.height;y++)for(let x=0;x<cell;x++){
      const i=4*(y*strip.width+f*cell+x)
      if(!data[i+3] || !colours.includes(data.readUIntBE(i,3)))continue
      if(offsets.some(d=>!data[i+d+3]))fringe++
    }
    assert(fringe<8,id+' pose '+f+' exposed matte pixels '+fringe)
  }
}

// Flight sheets include the ten gallery poses plus one glide. Check the
// registration at the native texture size, including the interstitial beat.
for(const id of ['witchking_fellbeast','nazgul_fellbeast','fellbeast']){
  const image=read('flight/'+id), w=width*3, h=height*3
  assert(image.width===4*w && image.height===3*h,id+' flight dimensions')
  const unique=new Set(), palette=palettes.get(id)
  for(let k=0;k<=10;k++){
    const mask=Buffer.alloc(w*h)
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
      const i=((Math.floor(k/4)*h+y)*image.width+k%4*w+x)*4
      if(!image.data[i+3])continue
      assert(x>0 && x<w-1 && y>0 && y<h-1,id+' flight clipping '+k)
      assert(image.data[i+3]===255 && palette.has(image.data.readUIntBE(i,3)),id+' flight palette '+k)
      mask[y*w+x]=1
    }
    assert(mask.includes(1),id+' missing flight pose '+k)
    unique.add(createHash('sha256').update(mask).digest('hex'))
  }
  assert.equal(unique.size,11,id+' repeated flight pose')
}

function count(x){
  x-=(x>>>1)&0x55555555
  x=(x&0x33333333)+((x>>>2)&0x33333333)
  return (((x+(x>>>4))&0x0f0f0f0f)*0x01010101)>>>24
}
let max=0,closest
for(const [i,a] of comparisons.entries())for(let j=0;j<i;j++){
  const b=comparisons[j]
  let overlap=0
  for(let k=0;k<a.bits.length;k++)overlap+=count(a.bits[k]&b.bits[k])
  const similarity=overlap/(a.size+b.size-overlap)
  if(process.argv.includes("--pairs")&&similarity>.82)console.log(similarity.toFixed(4),a.id,b.id)
  if(similarity>max){max=similarity;closest=[a.id,b.id]}
}
console.log('Inspect closest idle silhouettes:',closest.join(' and '),'at',max.toFixed(3),'IoU after aspect-preserving normalization')
