// One original strip per character. Keep the first 19 authored rows intact.
// The kit influences audio and effects only. No frame can come from a
// different character, even when characters share a weapon or faction.
const fs=require('node:fs'),{PNG}=require('pngjs')
const {createHash}=require('node:crypto')
const {kit,kits}=require('./field-kits.cjs')
const {slots,stripWidth,width:cellWidth,height:cellHeight,baseline}=require('./field-poses.cjs')
const stature=require('./stature.cjs')
const roster=require('./game/roster.json')
const out=__dirname+'/game/field'
const reference=JSON.parse(fs.readFileSync(__dirname+'/game/battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const priority=['gondor','rohan','mordor','isengard','rivendell','lothlorien','elf','dwarf','moria','harad','angmar']
const ids=Object.keys(roster).filter(id=>!reference.includes(id))
const order=id=>{const i=priority.indexOf(roster[id].faction);return i<0?100:i}
ids.sort((a,b)=>order(a)-order(b)||roster[a].faction.localeCompare(roster[b].faction)||roster[a].slot-roster[b].slot)

const dye={
  gondor:'365583',rohan:'266744',mordor:'863531',isengard:'67373a',rivendell:'3a6ea0',
  lothlorien:'328686',elf:'364f8c',dwarf:'73312d',moria:'77562d',harad:'b62233',angmar:'544669',
  easterling:'a12824',rhun:'8c271c',numenor:'246791',dead:'439a82',arnor:'294a57',dale:'396697',
  mirkwood:'446630',doriath:'337f84',dunland:'794832',shire:'67833e',gundabad:'673446',angband:'a33926',
  dol_guldur:'523a69',maiar:'627495',men:'285576',valinor:'d59e45',umbar:'2e6b6a'
}
const uniform={
  aragorn_mounted:'667154',aragorn:'667154',boromir:'8a2433',faramir:'254c39',ithilien_ranger:'496735',blackroot_archer:'384831',
  aragorn_blackgate:'202841',aragorn_blackgate_mounted:'202841',mt_spear:'253156',mt_fountain_guard:'284e84',
  mt_captain:'273658',dol_amroth_knight:'215daa',imrahil_mounted:'143879',gondor_knight:'243350',
  eomer:'2f6548',theoden:'922637',eowyn:'358765',eowyn_mounted:'358765',rohan_helmingas:'277041',rohan_archer:'466a39',
  legolas:'237462',gimli:'882338',elrond:'4e91ca',arwen:'686bbc',feanor:'992c32',luthien:'5d5293',
  gandalf:'74778c',gandalf_white:'dadbcf',radagast:'956335',alatar:'2957a6',pallando:'397e94',
  sauron:'83242e',morgoth:'432955',gothmog:'543b39',uruk_pike:'763126',shelob:'705086',haradrim_spearman:'ab2229'
}
// Pin decoded pixels so a PNG recompression is harmless. These are the
// approved eight-pose reference strips, including transparency and pivots.
function verifyGlorfindel(){
  // The original eight poses stay archived while the active rows can be redrawn.
  const image=PNG.sync.read(fs.readFileSync(__dirname+'/art/reference/glorfindel.png'))
  const rows=[
    [7,'glorfindel_foot','a679f9d6328737e1cec43a93e582e840e79b2b035478081f34129735cc781c38'],
    [8,'glorfindel_mounted','4ad63083c99604370ccf22926386aa12eb7121cb8bf559cd20c65ff75f3128b0']
  ]
  const stride=stripWidth*cellHeight*4
  for(const [i,id,expected] of rows){
    const pixels=image.data.subarray((i-7)*stride,(i-6)*stride)
    const actual=createHash('sha256').update(pixels).digest('hex')
    if(image.width!==stripWidth || image.height!==2*cellHeight || reference[i]!==id || actual!==expected)
      throw Error(id+' reference art changed. Compare the archived rows with the approved Glorfindel poses in e1bfa125.')
  }
}
const seenPixels=new Map(),seenShape=new Map()
const hash=pixels=>createHash('sha256').update(pixels).digest('hex')
const proof=process.argv.includes('--proof')
function check(src,id,frame) {
  let pixels=0,l=160,r=0,t=120,b=0,edge=0,white=0
  const mask=Buffer.alloc(160*120)
  for(let y=0;y<120;y++)for(let x=0;x<160;x++){
    const p=y*160+x
    if(!src.data[4*p+3])continue
    mask[p]=255
    // A light matte can survive alpha extraction and form a pale halo.
    // Inspect the first ink pixels just inside the added keyline.
    const k=4*p
    if(x>0&&x<159&&y>0&&y<119&&src.data.readUInt32BE(k)!==0x100f1eff){
      for(const j of [k-4,k+4,k-640,k+640]){
        if(src.data[j+3]&&src.data.readUInt32BE(j)!==0x100f1eff)continue
        edge++
        if(src.data[k]+2*src.data[k+1]+src.data[k+2]>872)white++
        break
      }
    }
    pixels++
    l=Math.min(l,x);r=Math.max(r,x)
    t=Math.min(t,y);b=Math.max(b,y)
  }
  if(proof&&!pixels&&frame!==0)return null
  if(pixels<200||l<1||r>158||t<1||b>118)throw Error(id+' empty or clipped frame '+frame)
  if(edge>60&&white/edge>.65)throw Error(id+' white matte around pose '+frame)
  const signature=hash(src.data),shape=hash(mask)
  if(seenPixels.has(signature))throw Error(id+' repeats '+seenPixels.get(signature)+' in frame '+frame)
  seenPixels.set(signature,id+':'+frame)
  if(frame===0){
    if(seenShape.has(shape))throw Error(id+' shares silhouette with '+seenShape.get(shape))
    seenShape.set(shape,id)
  }
  return {width:2*Math.max(80-l,r-79),height:baseline-t}
}
function slice(src,id,row){
  const sizes=[]
  if(src.width!==stripWidth)throw Error(id+' strip width '+src.width)
  for(let k=0;k<slots.length;k++){
    const frame=new PNG({width:160,height:120})
    PNG.bitblt(src,frame,cellWidth*k,cellHeight*row,cellWidth,cellHeight,0,0)
    sizes.push(check(frame,id,k))
  }
  return sizes
}
// Command and defeat each have six streamed pages for the entire roster.
function packSupplement(folder,atlas,slot){
  const all=reference.concat(ids)
  let page,count=0
  const available=[]
  for(const [i,id] of all.entries()){
    if(i%100===0)page=new PNG({width:1600,height:1200})
    const f=__dirname+'/art/'+folder+'/'+id+'.png'
    if(fs.existsSync(f)){
      const tile=PNG.sync.read(fs.readFileSync(f))
      if(tile.width!==160||tile.height!==120)throw Error('bad '+folder+' size '+id)
      const pose=check(tile,id,slot)
      PNG.bitblt(tile,page,0,0,160,120,i%10*160,Math.floor(i%100/10)*120)
      count++
      available.push([i,pose.height])
    }else if(!proof)throw Error('missing '+folder+' pose '+id)
    if(i%100===99||i===all.length-1)
      fs.writeFileSync(out+'/'+atlas+Math.floor(i/100)+'.png',PNG.sync.write(page,{deflateLevel:8,filterType:0}))
  }
  fs.writeFileSync(out+'/'+folder+'.json',JSON.stringify(available)+'\n')
  console.log(count,folder)
}
function build(){
  verifyGlorfindel()
  fs.mkdirSync(out,{recursive:true})
  const orig=PNG.sync.read(fs.readFileSync(__dirname+'/game/band.png'))
  reference.forEach((id,i)=>slice(orig,id,i))
  const meta=[]
  const perPage=8
  let page
  for(const id of Object.keys(kits))if(!roster[id])throw Error(id)
  for(const [i,id] of ids.entries()){
    if(i%perPage===0)page=new PNG({width:1280,height:120*perPage})
    const src=PNG.sync.read(fs.readFileSync(__dirname+'/art/individual/'+id+'.png'))
    const sizes=slice(src,id,0)
    const {width,height}=sizes[0], scale=stature.scale(id)
    const trail=uniform[id]||dye[roster[id].faction]||'b2916b'
    const reach=Math.max(...sizes.map(size=>size?.width||0))
    const extent=Math.max(...sizes.map(size=>size?.height||0))
    const entry={id,kit:kit(id,roster[id]),width,height,reach,extent,scale,trail}
    if(proof)entry.frames=sizes.map((s,k)=>s?k:0)
    meta.push(entry)
    PNG.bitblt(src,page,0,0,1280,120,0,i%perPage*120)
    if(i%perPage===perPage-1||i===ids.length-1)
      fs.writeFileSync(out+'/page'+Math.floor(i/perPage)+'.png',PNG.sync.write(page,{deflateLevel:8,filterType:0}))
  }
  fs.writeFileSync(out+'/catalog.json',JSON.stringify(meta,null,1)+'\n')
  packSupplement('signals','actions',slots.length)
  packSupplement('defeat','fallen',slots.length+1)
  // The web build streams these pages separately from the pack. Invalidate
  // only changed sheets when new art is published at the same URL.
  const versions={}
  for(const file of fs.readdirSync(out).filter(f=>f.endsWith('.png')).sort())
    versions[file.slice(0,-4)]=hash(fs.readFileSync(out+'/'+file)).slice(0,16)
  fs.writeFileSync(out+'/versions.json',JSON.stringify(versions,null,1)+'\n')
  console.log(seenShape.size,'distinct silhouettes',seenPixels.size,'unique cells')
}
build()
