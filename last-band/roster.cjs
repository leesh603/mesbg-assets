// A lightweight, searchable proof of the exact game art. Each sheet is
// smaller than 4096 per side. No game runtime or save is loaded to browse.
const {PNG}=require('pngjs')
const sharp=require('sharp')
const fs=require('node:fs')
const path=require('node:path')
const game=path.join(__dirname,'game')
const {density,detailPath,slots,special,width,height}=require('./field-poses.cjs')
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
const flame=read('foot-fire')
function overlay(page,x,y,col){
 for(let v=0;v<height;v++)for(let u=0;u<width;u++){
   const rgba=flame.data.readUInt32BE(4*(v*flame.width+col*width+u))
   if(rgba&255)page.data.writeUInt32BE(rgba,4*((y+v)*page.width+x+u))
 }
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
   if(id==='witchking_foot_mace'){
     for(let k=0;k<8;k++)overlay(strip,k*width,0,k)
   }
   if(special.has(id)){
     // The interactive game layers motion and particles on these poses.
     PNG.bitblt(src,strip,(id==='watcher_in_the_water'?5:4)*width,row,width,height,8*width,0)
     PNG.bitblt(src,strip,3*width,row,width,height,9*width,0)
   }else{
     const x=i%10*width,y=Math.floor(i%100/10)*height
     PNG.bitblt(orders,strip,x,y,width,height,8*width,0)
     PNG.bitblt(falls,strip,x,y,width,height,9*width,0)
   }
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
   const j=i-original.length, action=pose===slots.length&&!special.has(id)
   const f=action?'field/actions'+Math.floor(i/100):j<0?'band':'field/page'+Math.floor(j/8)
   if(last!==f){src=read(f);last=f}
   const col=action?i%10:pose===slots.length?(id==='watcher_in_the_water'?5:4):pose
   const row=action?Math.floor(i%100/10):j<0?i:j%8
   const x=i%cols*width,y=Math.floor(i/cols)*height
   PNG.bitblt(src,page,col*width,row*height,width,height,x,y)
   if(id==='witchking_foot_mace'&&!action)overlay(page,x,y,col)
 }
 const file='figures-'+name+'.webp'
 const out=await sharp(page.data,{raw:{channels:4,width:page.width,height:page.height}})
   .webp({lossless:true,effort:4}).toFile(path.join(target,file))
 console.log(file,out.width,out.height,out.size)
}
// The inspector uses full wing cells, independent of the 160px card.
async function flightStrip(){
 const wings=read('wings'),blade=read('blade'),layers=[]
 for(const [i,f] of [0,1,3,2,1,0,2,2,3,1].entries()){
   for(const [sheet,x,y,w,h,dx,dy] of [[wings,f%2*384,Math.floor(f/2)*320,384,320,0,0],[blade,0,f*48,64,48,212,92]]){
     const tile=new PNG({width:w,height:h})
     PNG.bitblt(sheet,tile,x,y,w,h,0,0)
     layers.push({input:PNG.sync.write(tile),left:i*384+dx,top:dy})
   }
 }
 const buf=await sharp({create:{width:3840,height:320,channels:4,background:'#00000000'}}).composite(layers).webp({lossless:true}).toBuffer()
 return 'data:image/webp;base64,'+buf.toString('base64')
}
async function build(){
 if(!target)throw Error('Usage: node last-band/roster.cjs /path/to/export')
 if(new Set(ids).size!==ids.length||ids.length!==Object.keys(roster).length)throw Error('Roster order does not match field')
 fs.mkdirSync(target,{recursive:true})
 await strips()
 const manifest={details:require("./game/details.json"),originalCount:original.length,flight:await flightStrip(),width,height,cols,rows,names,units:ids.map(descriptor)}
 const html=fs.readFileSync(path.join(__dirname,'roster.html'),'utf8').replace('/*MANIFEST*/null',()=>JSON.stringify(manifest).replaceAll('<','\\u003c'))
 for(let i=0;i<names.length;i++)await proof(names[i],[0,2,slots.length][i])
 fs.writeFileSync(path.join(target,'roster.html'),html)
}
build().catch(e=>{console.error(e);process.exitCode=1})
