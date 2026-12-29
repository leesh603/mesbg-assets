// Rebuild the in-game scenery at the fighters' pixel density. Run with node pack-scenery.cjs.
// Hand-set bounds for six source paintings keep each silhouette intact.
// Foliage, finials and fire reach past the nominal cell edges.
const fs = require('node:fs')
const {PNG} = require('pngjs')
const read = name => PNG.sync.read(fs.readFileSync(__dirname+'/art/scenery/'+name+'.png'))
function save(name,image) {
  const path = __dirname+'/game/'+name+'.png'
  if(!process.argv.includes('--check')) return fs.writeFileSync(path,PNG.sync.write(image))
  const current = PNG.sync.read(fs.readFileSync(path))
  if(image.width!==current.width || image.height!==current.height || !image.data.equals(current.data))
    throw Error(name+' differs from its artwork. Run node last-band/pack-scenery.cjs')
}
const canvas = (width,height) => new PNG({width,height})
const field = read('field'), other = read('outcrops'), fort = read('fort'), items = read('sites')
const terrain = canvas(384,784), sites = canvas(13*96,96), props = canvas(7*96,112)
const walls = canvas(480,480), bridge = canvas(300,64)
const ink = [22,18,25]
function pixel(im,x,y,color) {
  if(x<0||x>=im.width||y<0||y>=im.height) throw Error('Out of bounds '+x+','+y)
  const p = (y*im.width+x)*4
  im.data.set(color,p)
  im.data[p+3] = 255
}

// Sample covered area only. A crisp alpha edge, a single dark contour and
// short colour ramps keep the scaled objects legible at phone resolution.
function draw(sheet, cx, bottom, src, bounds, w, h) {
  const [left,top,right,base] = bounds
  const dx = (right-left)/w, dy = (base-top)/h
  const rgb = []
  for(let y=0;y<h;y++) for(let x=0;x<w;x++) {
    let r=0,g=0,b=0,n=0
    for(let j=0;j<4;j++) for(let i=0;i<4;i++) {
      const p = (Math.floor(top+(y+(j+.5)/4)*dy)*src.width+Math.floor(left+(x+(i+.5)/4)*dx))*4
      if(src.data[p+3]<154) continue
      r+=src.data[p]; g+=src.data[p+1]; b+=src.data[p+2]; n++
    }
    rgb.push(n>=8 ? [r/n,g/n,b/n] : null)
  }
  const get = (x,y) => x<0||x>=w||y<0||y>=h ? null : rgb[y*w+x]
  // Reject detached fringe from the next drawing before inking.
  const seen = new Set()
  for(let i=0;i<rgb.length;i++) if(rgb[i] && !seen.has(i)) {
    const group = [i]
    seen.add(i)
    for(const p of group) for(let j=-1;j<=1;j++) for(let k=-1;k<=1;k++) {
      const q = p+j*w+k
      if(get(p%w+k,Math.floor(p/w)+j) && !seen.has(q)) {seen.add(q); group.push(q)}
    }
    if(group.length<8) for(const q of group) rgb[q]=null
  }
  const ox = cx-Math.floor(w/2), oy = bottom-h
  for(let y=-1;y<=h;y++) for(let x=-1;x<=w;x++) {
    const c = get(x,y)
    const near = [get(x-1,y),get(x+1,y),get(x,y-1),get(x,y+1)].filter(Boolean)
    if(!c || !near.length) {
      if(near.length || c) pixel(sheet,ox+x,oy+y,ink)
    } else {
      const color = c.map((channel,k)=>{
        const avg = near.reduce((a,p)=>a+p[k],0)/near.length
        const level = channel+.48*(channel-avg)
        return Math.min(253,Math.max(ink[k],Math.round((level-4)/9)*9+4))
      })
      pixel(sheet,ox+x,oy+y,color)
    }
  }
}

// x0, y0, x1, y1, display width, height, bottom. Forest undergrowth
// renders in front of the figure; keep its crown below the knees.
const landscape = [
  [5,44,309,245,76,46,99], [314,40,630,245,75,49,99], [635,30,937,245,75,51,99], [945,39,1254,245,75,48,99],
  [0,305,309,617,73,70,99], [314,310,626,619,70,68,99], [628,282,936,616,72,77,99], [942,333,1254,617,76,65,99],
  [0,625,294,986,72,89,93], [296,631,624,987,82,84,94], [625,627,947,987,79,84,94], [948,634,1254,985,74,83,94],
  [8,1054,303,1218,48,20,105], [315,1050,623,1213,49,21,105], [630,1052,937,1216,47,21,105], [941,1053,1247,1215,46,20,105],
  [12,93,308,266,78,43,98], [317,55,619,267,77,51,99], [638,90,929,268,76,44,99], [947,91,1254,266,76,43,99],
  [8,397,309,605,78,53,99], [311,331,626,605,76,61,99], [628,333,936,606,76,68,99], [942,364,1254,605,78,61,99],
  [35,624,274,931,68,90,94], [305,634,623,925,85,79,94], [625,632,952,923,85,78,94], [958,648,1248,922,77,77,94]
]
landscape.forEach(([x,y,r,b,w,h,foot],i)=>
  draw(terrain,48+i%4*96,(i>>2)*112+foot,i<16?field:other,[x,y,r,b],w,h))
for(let id=0;id<landscape.length;id++) {
  if(id>=12 && id<16) continue
  const tree = id%16>=8
  const cx=48+id%4*96, cy=(id>>2)*112+(tree?88:94)
  for(let y=-11;y<=11;y++) for(let x=-43;x<=43;x++) {
    const d=(x/(tree?34:43))**2+(y/(tree?8:11))**2
    const p=((cy+y)*terrain.width+cx+x)*4
    if(d<1 && !terrain.data[p+3]) terrain.data[p+3]=Math.round((1-d)*180)
  }
}
save('terrain',terrain)

const objects = [
  [0,9,277,275,59,55], [288,62,553,268,65,48], [569,0,828,277,60,68], [844,0,1115,276,67,70],
  [0,301,287,551,74,61], [301,282,534,555,55,73], [565,281,828,556,57,64], [836,303,1120,546,62,50],
  [0,603,288,826,62,47], [290,570,553,825,71,65], [555,578,839,827,68,57], [846,556,1116,828,70,70],
  [0,835,279,1102,61,55], [284,826,529,1107,65,80], [530,831,841,1101,82,70], [842,844,1122,1104,74,72],
  [20,1109,241,1402,61,82], [250,1173,557,1389,86,60], [557,1142,833,1380,81,58], [834,1161,1121,1376,76,48]
]
objects.forEach(([x,y,r,b,w,h],i)=>{
  if(i<13) draw(sites,48+i*96,88,items,[x,y,r,b],w,h)
  else draw(props,48+(i-13)*96,100,items,[x,y,r,b],w,h)
})
save('sites',sites)
save('props',props)

for(let i=0;i<3;i++)
  draw(bridge,50+100*i,62,other,[i*314,980,(i+1)*314,1215],96,59)
save('bridge',bridge)

// A 24 px high walkable rampart. The little foreground crenellations
// are the same stones as the far parapet, drawn after the sentry.
for(let row=0;row<4;row++) {
  const y=row*120
  const [top,base] = [[25,291],[338,610],[651,924],[965,1236]][row]
  draw(walls,48,y+115,fort,[26,top,295,base],71,80)
  draw(walls,240,y+108,fort,[320,top,617,base],75,90)
  draw(walls,336,y+108,fort,[637,top,926,base],75,90)
  draw(walls,432,y+107,fort,[951,top,1242,base],67,61)
  // Leave the platform clear directly behind the near lip.
  PNG.bitblt(walls,walls,12,y+40,72,14,108,y+63)
}
save('walls',walls)

const kit = read('defences'), works = canvas(504,72)
for(const [i,source,bounds,w,h] of [
  [0,items,objects[18],68,43], [1,items,objects[19],65,40],
  [2,kit,[10,126,360,362],47,31], [3,kit,[368,105,684,381],44,37],
  [4,items,objects[13],43,54], [5,kit,[702,74,1082,380],66,54], [6,kit,[1082,78,1442,392],64,56]
]) draw(works,36+i*72,68,source,bounds,w,h)
save('works',works)

// Pre-project painted ledges onto the six sides of the 66 x 56 hex.
// A second cut of each material breaks up the banks on longer stretches.
const tiles = canvas(320,176), banks = canvas(288,384)
const sides = [[33,14],[0,28],[-33,14],[-33,-14],[0,-28],[33,-14]]
for(let col=0;col<4;col++) {
  const strip = canvas(84,32)
  draw(strip,42,30,kit,[col*362,478,col*362+362,667],80,27)
  const heights = [0,2,1,3] // marsh grass, slate, obsidian, frost
  const rock = (u,v) => {
    const p = ((29-v)*strip.width+u+2)*4
    return strip.data.subarray(p,p+4)
  }
  for(let x=-34;x<=34;x++) for(let j=0;j<17;j++) {
    const c = rock(39+x,Math.floor(j*1.46))
    if(c[3]) pixel(tiles,40+heights[col]*80+x,72-Math.round(Math.abs(x)*14/33)-j,c)
  }
  draw(tiles,40+80*col,152,kit,[col*362,745,col*362+362,1018],58,47)
  for(let alt=0;alt<2;alt++) sides.forEach(([dx,dy],side)=>{
    const length = Math.hypot(dx,dy)
    const depth = dy===28||dy===-28 ? 11 : dx>0 ? 16 : 10
    for(let i=-23;i<=23;i++) for(let j=-23;j<=23;j++) {
      const u = (dx*i+dy*j)/length
      const v = (dx*j-dy*i)/length
      if(Math.abs(u)>length/2+2) continue
      const d = (dx>=0 ? 1 : -1)*v + Math.sin(u*.33+side)*1.6
      const offset = Math.floor(depth*.55-d)
      // Submerged shadow follows the bank into the stream.
      if(v>0 && v<13) {
        const p=4*((24+(col*2+alt)*48+j)*banks.width+side*48+24+i)
        banks.data[p+3]=Math.round(136*(1-v/13))
      }
      if(offset<0||offset>=depth) continue
      const x = Math.floor((alt?-u:u)+20+alt*38)
      const c = rock(x,Math.floor(offset*26/depth))
      if(!c[3]) continue
      const light = .63+Math.min(offset,7)*.044
      const tint = Array.from(c.slice(0,3),v=>Math.round(v*light))
      pixel(banks,side*48+24+i,(col*2+alt)*48+24+j,tint)
    }
  })
}
save('banks',banks)
save('tiles',tiles)

// Tileable ripples. Every wave has an integer number of cycles per repeat,
// so the same UV scroll can run through a bend without a visible join.
const flows = [
  '0d2433 12354a 17475c 1e5a6b 2d7081 439197 84c9c8 c6ebd9',
  '24121c 48181d 812217 b33211 df5710 f98218 ffba39 ffe497',
  '070610 0b0a16 100f1b 161424 1c1928 241f30 302a38 423549',
  '254364 345f7c 477899 5d8da6 77aabc 97c4d3 b4d9ec e2f3ff'
]
flows.forEach((palette,type)=>{
  const colors=palette.split(' ').map(hex=>[...Buffer.from(hex,'hex')])
  const texture = canvas(128,128)
  for(let x=0;x<128;x++) for(let y=0;y<128;y++) {
    const u=x*Math.PI/64, v=y*Math.PI/64
    const s=u+.17*Math.sin(2*v+u)+.07*Math.cos(4*v-2*u)
    const t=v+.10*Math.cos(3*u+v)+.06*Math.sin(4*u-6*v)
    const wave = Math.cos(4*s+t)+.7*Math.sin(2*s-5*t)+.35*Math.sin(10*s+2*t)
    const ridge = Math.sin(3*s+13*t)+.6*Math.sin(9*s-13*t)+.42*Math.cos(6*s+21*t)
    const value = 2.55+wave*.82+ridge*.63+(ridge>1.52?1.5:0)
    pixel(texture,x,y,colors[Math.min(7,Math.max(0,Math.floor(value)))])
  }
  save('stream_'+type,texture)
})

const landmarks = read('realms'), realms = canvas(384,96)
draw(realms,48,88,landmarks,[70,12,558,620],55,72)
draw(realms,144,88,landmarks,[638,179,1245,600],69,47)
draw(realms,240,89,landmarks,[0,850,611,1179],76,43)
draw(realms,336,88,landmarks,[622,635,1254,1234],82,79)
save('realms',realms)
