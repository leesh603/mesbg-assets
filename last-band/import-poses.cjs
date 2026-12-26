// Import new drawings. The atlas contains no skin or pose-bank lookup.
// Usage: node import-poses.cjs /path/to/plates new0 attack0 step0 ...
const fs=require('node:fs'),{PNG}=require('pngjs')
const {kit}=require('./field-kits.cjs'), stature=require('./stature.cjs')
const roster=require('./game/roster.json'), order=require('./art/poses.json')
const art=__dirname+'/art/individual/'
const read=f=>PNG.sync.read(fs.readFileSync(f))
const write=(file,image)=>fs.writeFileSync(file,PNG.sync.write(image,{filterType:0,deflateLevel:8}))
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v))
const slots=['new','step','attack','hurt','brace','ready','follow','pass']
const latest=new Map()
order.forEach(({ids},n)=>ids.forEach(id=>latest.set(id,n)))

// Label connected ink before slicing. This prevents raised spears extending
// across a cell edge from showing up in the sprite next door.
function split(src,layout,alpha){
  const {width:w,height:h,data}=src,tag=new Int32Array(w*h)
  const {rows,cols}=layout
  const bins=Array.from({length:rows*cols},()=>[])
  let index=0
  for(let i=0;i<w*h;i++){
    if(tag[i]||data[4*i+3]<alpha)continue
    const stack=[i];let l=w,b=0,r=0,t=h,n=0,xsum=0,ysum=0
    index++
    while(stack.length){
      const k=stack.pop()
      if(k<0||k>=tag.length||tag[k]||data[4*k+3]<alpha)continue
      tag[k]=index;n++
      const x=k%w,y=Math.floor(k/w)
      l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y)
      xsum+=x;ysum+=y
      if(x>0)stack.push(k-1)
      if(x<w-1)stack.push(k+1)
      stack.push(k+w,k-w)
    }
    if(n<18)continue
    const slot=Math.floor((l+r)*.5*cols/w)+Math.floor((b+t)*.5*rows/h)*cols
    bins[slot].push({l,t,r,b,n,index,xsum,ysum})
  }
  const boxes=bins.map(parts=>{
    parts.sort((a,b)=>b.n-a.n)
    if(!parts.length)return null
    const box={...parts[0]}
    // Disconnected figures (a flock, separate arrows, splashes).
    for(const p of parts.slice(1)){
      if(p.n<box.n*.004)continue
      box.l=Math.min(box.l,p.l);box.r=Math.max(box.r,p.r)
      box.t=Math.min(box.t,p.t);box.b=Math.max(box.b,p.b)
      box.n+=p.n;box.xsum+=p.xsum;box.ysum+=p.ysum
      for(let y=p.t;y<=p.b;y++)for(let x=p.l;x<=p.r;x++)
        if(tag[y*w+x]===p.index)tag[y*w+x]=box.index
    }
    return box
  })
  return {tag,boxes}
}
function sample(src,tag,box,pitch,pivot,base=114){
  const {l,t,r,b,index}=box
  pivot=clamp(pivot,r-75*pitch,l+75*pitch)
  const frame=new PNG({width:160,height:120}), pixels=frame.data
  const minX=Math.max(-76,Math.floor((l-pivot)/pitch))
  const maxX=Math.min(75,Math.ceil((r+1-pivot)/pitch))
  const height=Math.round((b+1-t)/pitch)
  if(height>base-2)throw Error('too tall '+height)
  const ink=[]
  // A 4x4 median preserves pixel clusters on bright steel next to dark
  // silhouettes. Match the pixel density of the two reference rows.
  for(let y=0;y<height;y++)for(let x=minX;x<=maxX;x++){
    const dots=[]
    for(let j=0;j<4;j++)for(let k=0;k<4;k++){
      const ax=Math.floor(pivot+(x+(k+.5)/4)*pitch)
      const ay=Math.floor(t+(y+(j+.5)/4)*(b+1-t)/height)
      const i=ay*src.width+ax
      if(ax<l||ax>r||tag[i]!==index)continue
      const R=src.data[4*i],G=src.data[4*i+1],B=src.data[4*i+2]
      dots.push([R,G,B,R+G*2+B])
    }
    if(dots.length<6)continue
    dots.sort((a,b)=>a[3]-b[3])
    const mid=dots[Math.floor(dots.length*.52)]
    const same=dots.filter(v=>Math.abs(v[3]-mid[3])<115)
    const dst=4*((base-height+y)*160+80+x)
    for(let j=0;j<3;j++){
      const c=same.reduce((s,d)=>s+d[j],0)/same.length
      pixels[dst+j]=clamp(Math.round((c*1.08-6)/6)*6,0,255)
    }
    pixels[dst+3]=255
    ink.push(dst)
  }
  for(const i of ink)for(const j of [i+4,i-4,i-640,i+640]){
    if(!pixels[j+3])pixels.writeUInt32BE(0x100f1eff,j)
  }
  return frame
}

const dir=process.argv[2]
function put(id,slot,frame){
  const file=art+id+'.png'
  const strip=fs.existsSync(file)?read(file):new PNG({width:1280,height:120})
  PNG.bitblt(frame,strip,0,0,160,120,slot*160,0)
  write(file,strip)
}
function cut(file,grid){
  const src=read(dir+'/'+file+'.png')
  return {src,...split(src,grid,170)}
}
const special=new Set(['watcher_in_the_water','witchking_fellbeast'])
function importPlate(file){
  const [,key,number]=file.match(/^([a-z]+)(\d+)$/)
  const n=Number(number),grid=order[n],slot=slots.indexOf(key)
  if(!grid||slot===-1)throw Error('Unknown plate '+file)
  const {src,tag,boxes}=cut(file,grid)
  const source=slot===0?boxes:cut('new'+n,grid).boxes
  let count=0
  for(const [j,id] of grid.ids.entries()){
    if(latest.get(id)!==n||special.has(id))continue
    const box=boxes[j],idle=source[j]
    if(!box||box.n<1400||box.r-box.l>src.width/grid.cols*1.35||box.b-box.t>src.height/grid.rows*1.25){
      console.warn('CHECK',file,j,id,box)
      process.exitCode=1
      continue
    }
    const u=roster[id],k=kit(id,u),h=stature.height(id,u,k)
    const raw=(idle.b-idle.t+1)/h
    // Keep the drawn mass stable even when a raised weapon or a low
    // lunge changes the apparent height of the bounding rectangle.
    const ratio=Math.sqrt(box.n/idle.n)
    const desired=raw*ratio
    const bh=box.b-box.t+1
    const pitch=Math.max((box.r+1-box.l)/149,bh/111,
      clamp(desired,bh/(h*1.28),bh/(h*(slot===2||slot===4||slot===6 ? .68 : .79))))
    const pivot=box.xsum/box.n
    const frame=sample(src,tag,box,pitch,pivot)
    put(id,slot,frame)
    count++
  }
  console.log(file,count)
}
for(const arg of process.argv.slice(3))importPlate(arg.replace(/\.png$/,''))


// Dedicated water choreography. The pivots share a fixed water line and
// the exact same scale, including the dip below the surface on frame 7.
if(process.argv.length===3){
  const {src,boxes,tag}=cut('tide',{cols:4,rows:2})
  const pitch=Math.max(...boxes.map(b=>(b.r+1-b.l)/147))
  ;[0,1,6,7,3,5,4,2].forEach((i,j)=>{
    const b=boxes[i]
    put('watcher_in_the_water',j,sample(src,tag,b,pitch,(b.l+b.r)/2))
  })
  // The flying boss uses the full-size texture with its own live flame
  // in the world. These smaller cells are for cards and contact sheets.
  const wings=require('./preview/wings.cjs')
  const flame=require('./preview/fell-gear.cjs').flames()
  fs.writeFileSync(__dirname+'/game/wings.png',wings)
  fs.writeFileSync(__dirname+'/game/blade.png',flame)
  const giant=PNG.sync.read(wings),fx=PNG.sync.read(flame)
  ;[0,1,3,2,1,0,2,2].forEach((f,slot)=>{
    const thumb=new PNG({width:160,height:120})
    const zoom=.398
    for(let y=2;y<118;y++)for(let x=2;x<158;x++){
      const sx=Math.floor(192+(x-80)/zoom),sy=Math.floor(152+(y-72)/zoom)
      if(sx<0||sx>=384||sy<0||sy>=320)continue
      let rgba=giant.data.readUInt32BE(4*((sy+Math.floor(f/2)*320)*768+sx+384*(f%2)))
      if(sx>=212&&sx<276&&sy>=92&&sy<140){
        const color=fx.data.readUInt32BE(4*((sy-92+f*48)*512+sx-212+slot*64))
        if(color&255)rgba=color
      }
      thumb.data.writeUInt32BE(rgba,4*(y*160+x))
    }
    put('witchking_fellbeast',slot,thumb)
  })
}
