// A lightweight, searchable proof of the exact game art. Each sheet is
// smaller than 4096 per side. No game runtime or save is loaded to browse.
const {PNG}=require('pngjs')
const sharp=require('sharp')
const fs=require('node:fs')
const path=require('node:path')
const game=path.join(__dirname,'game')
const {density,detailPath,slots,width,height}=require('./field-poses.cjs')
const read=name=>PNG.sync.read(fs.readFileSync(path.join(game,name+'.png')))
const code=name=>fs.readFileSync(path.join(game,name+'.gd'),'utf8')
const roster=require('./game/roster.json')
const catalog=require('./game/field/catalog.json')
const stature=require('./stature.cjs')
const original=JSON.parse(code('battle').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const factions=JSON.parse(code('companies').match(/const FACTIONS = (\{[^}]+\})/)[1])
const ids=original.concat(catalog.map(o=>o.id))
const names=['rest','attack','order']
const target=process.argv[2]
const cols=24, rows=Math.ceil(ids.length/cols)
const descriptor=(id,i)=>{
 const unit=roster[id]
 if(!unit||!factions[unit.faction])throw Error('Unknown roster entry '+id)
 return [id,unit.name,factions[unit.faction],unit.mm,unit.side==='evil'?1:0,unit.hero?1:0,
   i<original.length?stature.scale(id):catalog[i-original.length].scale]
}
// Each modal requests just its own strip. The whole atlas would exceed
// mobile texture limits. Preserve the exact pixels used by Godot.
async function strips(){
 const folder=path.join(target,'moves')
 fs.mkdirSync(folder,{recursive:true})
 let src,orders,falls
 for(const [i,id] of ids.entries()){
   if(!/^[a-z0-9_]+$/i.test(id))throw Error('Invalid unit '+id)
   const j=i-original.length
   if(!i)src=read('band')
   if(j>=0 && j%8===0)src=read('field/page'+Math.floor(j/8))
   if(i%100===0){
     orders=read('field/actions'+Math.floor(i/100))
     falls=read('field/fallen'+Math.floor(i/100))
   }
   const row=(j<0?i:j%8)*height
   const strip=new PNG({width:10*width,height})
   PNG.bitblt(src,strip,0,row,8*width,height,0,0)
   const x=i%10*width,y=Math.floor(i%100/10)*height
   PNG.bitblt(orders,strip,x,y,width,height,8*width,0)
   PNG.bitblt(falls,strip,x,y,width,height,9*width,0)
   const pixels=density(id)===2?read(detailPath(id)):strip
   if(pixels.width!==strip.width*density(id)||pixels.height!==height*density(id))throw Error('Pose dimensions: '+id)
   await sharp(pixels.data,{raw:{channels:4,width:pixels.width,height:pixels.height}})
     .webp({lossless:true,effort:2}).toFile(path.join(folder,id+'.webp'))
 }
 console.log('Wrote',ids.length,'on-demand pose strips')
}
async function proof(name,pose){
 const page=new PNG({width:cols*width,height:rows*height})
 let last='',src
 for(const [i,id] of ids.entries()){
   const j=i-original.length, action=pose===slots.length
   const f=action?'field/actions'+Math.floor(i/100):j<0?'band':'field/page'+Math.floor(j/8)
   if(last!==f){src=read(f);last=f}
   const col=action?i%10:pose
   const row=action?Math.floor(i%100/10):j<0?i:j%8
   const x=i%cols*width,y=Math.floor(i/cols)*height
   PNG.bitblt(src,page,col*width,row*height,width,height,x,y)
 }
 const file='figures-'+name+'.webp'
 const out=await sharp(page.data,{raw:{channels:4,width:page.width,height:page.height}})
   .webp({lossless:true,effort:4}).toFile(path.join(target,file))
 console.log(file,out.width,out.height,out.size)
}
// The board uses the armoured flight atlas, not the legacy ten-pose strip.
// The eleventh cell is an in-between glide, not a roster action.
async function flightStrip(id){
 const sprite=read('flight/'+id),w=width*3,h=height*3
 if(sprite.width!==4*w||sprite.height!==3*h)throw Error('Flight dimensions: '+id)
 const strip=new PNG({width:10*w,height:h})
 for(let f=0;f<10;f++)PNG.bitblt(sprite,strip,f%4*w,Math.floor(f/4)*h,w,h,f*w,0)
 return sharp(strip.data,{raw:{channels:4,width:strip.width,height:h}})
   .resize(width*20,height*2).webp({lossless:true,effort:3}).toBuffer()
}
async function build(){
 if(!target)throw Error('Usage: node last-band/roster.cjs /path/to/export')
 if(new Set(ids).size!==ids.length||ids.length!==Object.keys(roster).length)throw Error('Roster order does not match field')
 fs.mkdirSync(target,{recursive:true})
 await strips()
 // These are game captures with the extra equipment layers already drawn.
 // Keep moves/ untouched: Godot uses those textures to draw the layers.
 const riders={}
 fs.mkdirSync(path.join(target,'riders'),{recursive:true})
 function saveRider(id,pixels){
   if(!ids.includes(id))throw Error('Unknown mounted preview '+id)
   riders[id]=require('node:crypto').createHash('sha256').update(pixels).digest('hex').slice(0,12)
   fs.writeFileSync(path.join(target,'riders',id+'.webp'),pixels)
 }
 for(const file of fs.readdirSync(path.join(__dirname,'riders'))){
   if(file.endsWith('.webp'))saveRider(path.basename(file,'.webp'),fs.readFileSync(path.join(__dirname,'riders',file)))
 }
 const king='witchking_fellbeast'
 saveRider(king,await flightStrip(king))
 // Embedded and field-only poses have no on-demand detail entry in Godot.
 // Version their browser strips separately, without changing game density.
 const details={...require('./game/details.json')}
 for(const id of ids)if(!details[id]){
   const bytes=fs.readFileSync(path.join(target,'moves',id+'.webp'))
   details[id]=require('node:crypto').createHash('sha256').update(bytes).digest('hex').slice(0,12)
 }
 const manifest={riders,details,originalCount:original.length,width,height,cols,rows,names,units:ids.map(descriptor)}
 for(let i=0;i<names.length;i++)await proof(names[i],[0,2,slots.length][i])
 manifest.pages=names.map(name=>require('node:crypto').createHash('sha256')
   .update(fs.readFileSync(path.join(target,'figures-'+name+'.webp'))).digest('hex').slice(0,16))
 const html=fs.readFileSync(path.join(__dirname,'roster.html'),'utf8').replace('/*MANIFEST*/null',()=>JSON.stringify(manifest).replaceAll('<','\\u003c'))
 fs.writeFileSync(path.join(target,'roster.html'),html)
}
build().catch(e=>{console.error(e);process.exitCode=1})
