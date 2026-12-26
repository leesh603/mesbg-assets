// Import new drawings. The atlas contains no skin or pose-bank lookup.
// Usage: node import-poses.cjs /path/to/plates new0 attack0 step0 ...
const fs=require('node:fs'),{PNG}=require('pngjs')
const {kit}=require('./field-kits.cjs'), stature=require('./stature.cjs')
const roster=require('./game/roster.json'), order=require('./art/poses.json')
const art=__dirname+'/art/individual/'
const read=f=>PNG.sync.read(fs.readFileSync(f))
const write=(file,image)=>fs.writeFileSync(file,PNG.sync.write(image,{filterType:0,deflateLevel:8}))
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v))
const {slots,special,width,height:cellHeight,baseline,stripWidth}=require('./field-poses.cjs')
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
function sample(src,tag,box,pitch,pivot,base=baseline){
  const {l,t,r,b,index}=box
  pivot=clamp(pivot,r-75*pitch,l+75*pitch)
  const frame=new PNG({width,height:cellHeight}), pixels=frame.data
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

const dir=process.argv[2]||__dirname+'/art'
function put(id,slot,frame){
  const file=art+id+'.png'
  const strip=fs.existsSync(file)?read(file):new PNG({width:stripWidth,height:cellHeight})
  PNG.bitblt(frame,strip,0,0,160,120,slot*160,0)
  write(file,strip)
}
function cut(file,grid){
  const src=read(dir+'/'+file+'.png')
  // Some transparent plates have a faint continuous matte. Only raise the
  // alpha cutoff when the normal pass cannot separate every full figure.
  const total=grid.ids?.length??grid.rows*grid.cols
  for(const alpha of [170,210,225,240]){
    const result=split(src,grid,alpha)
    const ok=result.boxes.slice(0,total).every(b=>b&&b.n>=1400&&
      b.r-b.l<=src.width/grid.cols*1.35&&b.b-b.t<=src.height/grid.rows*1.25)
    if(ok){
      if(alpha>170)console.log(file,'alpha',alpha)
      return {src,...result}
    }
  }
  throw Error('Check spacing and transparency on '+file+' before importing any cell')
}
function importPlate(file){
  const [,key,number]=file.match(/^([a-z]+)(\d+)$/)
  const n=Number(number),grid=order[n],slot=slots.indexOf(key)
  if(n===31)throw Error('Reference poses only accept oath31 and down31')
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
// Commands and defeat drawings are independent of band.png.
const isOriginal=JSON.parse(fs.readFileSync(__dirname+'/game/battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
// Measured against the heads, breastplates and saddle in the original
// rows. A trophy, rearing mount or sword point is allowed above the head.
const raised = {
  imrahil:83,witchking_foot_mace:104,warrior_minas_tirith:64,gondor_archer:77,
  orc_sword:71,orc_archer:70,orc_captain:87,glorfindel_foot:103,
  glorfindel_mounted:108,moria_goblin:59,uruk_berserker:84,warg_rider:101,
  war_troll:105,cave_troll:93,saruman:84,rohan_rider:108,theoden_foot:89,
  rohan_swordshield:74,uruk_swordshield:83
}
// Limit stray in-between colours on alternate poses. Keep distinct accents
// (the horn, a lantern, flames) if they are outside the idle palette.
function palette(tile,base){
  const colors=new Set(),map=new Map()
  for(let j=0;j<base.data.length;j+=4){
    const c=base.data.readUInt32BE(j)
    if(c&255)colors.add(c)
  }
  for(let i=0;i<tile.data.length;i+=4){
    const src=tile.data.readUInt32BE(i)
    if(!(src&255)||src===0x100f1eff)continue
    if(!map.has(src)){
      let best=src,d=42*42*4
      const r=src>>>24,g=src>>>16&255,b=src>>>8&255
      for(const c of colors){
        const delta=(r-(c>>>24))**2+2*(g-(c>>>16&255))**2+(b-(c>>>8&255))**2
        if(delta<d){d=delta;best=c}
      }
      map.set(src,best)
    }
    tile.data.writeUInt32BE(map.get(src),i)
  }
  return tile
}
function signalPlate(file){
  const down=file.startsWith('down')
  const dest=__dirname+'/art/'+(down?'defeat/':'signals/')
  fs.mkdirSync(dest,{recursive:true})
  const n=parseInt(file.slice(4))
  const grid=n===31?{ids:isOriginal,cols:5,rows:4}:order[n]
  const {src,tag,boxes}=cut(file,grid)
  const old=read(__dirname+'/game/band.png')
  let count=0
  for(const [j,id] of grid.ids.entries()){
    if(n!==31&&(latest.get(id)!==n||special.has(id)))continue
    const box=boxes[j]
    if(!box||box.n<1400||box.r-box.l>src.width/grid.cols*1.4||box.b-box.t>src.height/grid.rows*1.2){
      console.warn('CHECK',file,j,id,box)
      process.exitCode=1
      continue
    }
    const base=new PNG({width,height:cellHeight})
    const sheet=n===31?old:read(art+id+'.png')
    PNG.bitblt(sheet,base,0,n===31?j*120:0,160,120,0,0)
    let ink=0,h=0
    for(let i=0;i<160*120;i++)if(base.data[4*i+3]){
      ink++;h=Math.max(h,114-Math.floor(i/160))
    }
    const bh=box.b+1-box.t
    // A crouch should take less space than standing. Retain head size
    // and colour without stretching the fallen figure to its idle height.
    const density=Math.sqrt(box.n/ink)
    const wanted=down?clamp(density*1.12,bh/(.91*h),bh/(.49*h)):
      n===31?bh/raised[id]:clamp(density*1.06,bh/(1.35*h),bh/(.82*h))
    const pitch=Math.max((box.r+1-box.l)/150,bh/111,wanted)
    const tile=sample(src,tag,box,pitch,box.xsum/box.n)
    write(dest+id+'.png',n===31?palette(tile,base):tile)
    count++
  }
  console.log(file,count)
}
// Second drawing pass for units whose resting poses were too close.
// The unchanged pre-stance plate, not the last import, is the scale
// reference. Re-importing a drawing must not make it grow or shrink.
const reference = new Map()
// Full heights include raised weapons. Measure helmet, breastplate
// and saddle against the moving figure for wide or crouched stances.
const standingHeight = {
  dol_amroth_man_at_arms:70,beregond:68,ingold:68,dale_guard:68,
  numenorean_warrior:83,hirgon:72,dwarf_axeshield:56,khazad_guard:64,
  gwindor:71,maglor:70,finrod_felagund:74,maeglin:68,hurin:78,
  denethor:82,beorning:66,gil_galad_mounted:102,rohan_redshield:91,
  rohan_royal_guard_mounted:100,uruk_swordshield2:70,
  aragorn:92,frodo:45,samwise:46,merry:47,pippin:43,eowyn:69,
  eomer_foot:94,elladan:73,ecthelion:69,maedhros:77,fingon:75,
  thingol:78,cirdan:71,arnor_warrior:68,huor:72,erestor:73,
  gildor:76,mablung_sindar:71,doriath_warrior:68,dale_warrior:68,
  nazgul_sword_2:77,shadow_lord:76,dwimmerlaik:79,dark_marshal:77,tainted:80,
  barrow_wight:66,necromancer:84,shagrat:96,guritz:80,ugluk:73,
  orc_drummer:76,morgul_duellist:77,lurtz:85,uruk_scout:70,goblin_king:86,
  fili:58,balin:55,bifur:57,oin:55,thorin:57,nain:59,thror:63,
  tuor_mounted:110,maeglin_mounted:109,cirdan_mounted:105,cirion_mounted:108,
  aragorn_mounted:97,turin_mounted:95,dark_marshal_mounted:108,morgul_knight:112
}
function stancePlate(file) {
  const ids = require('./art/stances.json')[file.slice(5)]
  if (!ids || ids.length !== 16) throw Error('Invalid stance plate '+file)
  const {src,tag,boxes}=cut(file,{ids,cols:4,rows:4})
  for (const [index,id] of ids.entries()) {
    // Null cells retain the first drawing after visual review.
    if (id===null) continue
    const n=latest.get(id),grid=order[n]
    if (isOriginal.includes(id) || special.has(id) || !grid) throw Error('Reserved art '+id)
    if (!reference.has(n)) reference.set(n,cut('new'+n,grid).boxes)
    const idle=reference.get(n)[grid.ids.indexOf(id)],box=boxes[index]
    const u=roster[id],h=stature.height(id,u,kit(id,u))
    const bh=box.b-box.t+1
    const pitch=Math.max((box.r+1-box.l)/149,bh/111,
      standingHeight[id] ? bh/standingHeight[id] :
        clamp((idle.b-idle.t+1)/h*Math.sqrt(box.n/idle.n),bh/(h*1.18),bh/(h*.83)))
    put(id,0,sample(src,tag,box,pitch,box.xsum/box.n))
  }
  console.log(file,ids.filter(Boolean).length)
}
for(const arg of process.argv.slice(3)){
  const f=arg.replace(/\.png$/,'')
  if(f==="harmonize"){
    // Keep the idle ink, alpha and silhouette. Only map nearby shades.
    for(const file of fs.readdirSync(art).filter(name=>name.endsWith(".png"))){
      if(special.has(file.slice(0,-4)))continue
      const strip=read(art+file),base=new PNG({width,height:cellHeight})
      PNG.bitblt(strip,base,0,0,width,cellHeight,0,0)
      for(const name of [art+file,...["signals","defeat"].map(folder=>__dirname+"/art/"+folder+"/"+file)]){
        const tile=name===art+file?strip:read(name),before=Buffer.from(tile.data)
        palette(tile,base)
        if(!before.equals(tile.data))write(name,tile)
      }
    }
    continue
  }
  if(/^(oath|down)\d+$/.test(f))signalPlate(f)
  else if(f==="royal"){
    const {src,boxes,tag}=cut(f,{rows:1,cols:2})
    const base=new PNG({width:160,height:120})
    PNG.bitblt(read(__dirname+"/game/band.png"),base,0,120,160,120,0,0)
    boxes.forEach((b,i)=>{
      const pitch=Math.max((b.r-b.l+1)/148,(b.b-b.t+1)/(i?62:102))
      const tile=sample(src,tag,b,pitch,b.xsum/b.n)
      palette(tile,base)
      // Equip the actual idle helm, pivoted at the brow. The kneeling
      // socket tilts forward without changing the crown or visor length.
      const [cx,cy,tilt]=i?[88,66,.48]:[86,51,0]
      const cos=Math.cos(tilt),sin=Math.sin(tilt)
      for(let y=cy-21;y<=cy+12;y++)for(let x=cx-14;x<=cx+14;x++){
        const u=Math.round((x-cx)*cos+(y-cy)*sin)
        const v=Math.round((y-cy)*cos-(x-cx)*sin)
        if(v < -17 || v>10 || u < (v<1?-11:v<5?-6:-3) || u>7)continue
        const ink=base.data.readUInt32BE(((45+v)*160+85+u)*4)
        if(ink&255 || v<0)tile.data.writeUInt32BE(ink,(y*160+x)*4)
      }
      write(__dirname+"/art/"+(i?"defeat":"signals")+"/witchking_foot_mace.png",tile)
    })
  }
  else if(/^stand[A-Z]$/.test(f))stancePlate(f)
  else importPlate(f)
}


// Dedicated water choreography. The pivots share a fixed water line and
// the exact same scale, including the dip below the surface on frame 7.
if(process.argv.length<=3){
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
    const thumb=new PNG({width,height:cellHeight})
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
