// Pack shared hand poses into bounded pages, so a battle only needs to decode
// the deployed soldiers. Individual uniforms take their accents from the old
// campaign art and use one fixed ink ramp across all eight action frames.
const fs=require('node:fs'),sharp=require('sharp'),{PNG}=require('pngjs')
const {createHash}=require('node:crypto')
const {kit,kits}=require('./field-kits.cjs')
const roster=require('./game/roster.json')
const out=__dirname+'/game/field'
const reference=JSON.parse(fs.readFileSync(__dirname+'/game/battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const priority=['gondor','rohan','mordor','isengard','rivendell','lothlorien','elf','dwarf','moria','harad','angmar']
const ids=Object.keys(roster).filter(id=>!reference.includes(id))
const order=id=>{const i=priority.indexOf(roster[id].faction);return i<0?100:i}
ids.sort((a,b)=>order(a)-order(b)||roster[a].faction.localeCompare(roster[b].faction)||roster[a].slot-roster[b].slot)
const hex=s=>[0,2,4].map(i=>parseInt(s.slice(i,i+2),16))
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
const mix=(a,b,t)=>a.map((c,i)=>Math.max(0,Math.min(255,Math.round(c*(1-t)+b[i]*t))))
const indexColor=(c,n)=>Math.max(0,Math.min(n,Math.round(c*n/255)))
// Preserve the glints on blades, dark outline, flesh and golden wood tones.
// Cloth and enamel, metal and leather are lit independently.
const ramps={
 iron:'100f1e 201e31 323246 4b4e64 69728a 939eb1 bcc8d7 e1e9ee fff9e9',
 gold:'1a111e 3c1e21 75411d a76322 da8e2b f7b746 ffda7b ffeba3 fff7d4',
 hide:'18101f 37202b 5c322b 884c32 b97449 e89c64 f9be88 ffddb1 fff0d9',
 leaf:'121122 1f2225 373528 5b5534 89824a aba465 c4be77 dad49c fbf7bf'
}
for(const k in ramps)ramps[k]=ramps[k].split(' ').map(hex)
async function accent(id){
  const {data}=await sharp(__dirname+'/../assets/mesbg/thumbs/'+id+'.webp').ensureAlpha().raw().toBuffer({resolveWithObject:true})
  const sum=[0,0,0], bright=[0,0,0]
  let weights=0,hi=0
  for(let i=0;i<data.length;i+=4){
    if(data[i+3]<210)continue
    const [r,g,b]=[data[i],data[i+1],data[i+2]],v=(r+2*g+b)/4
    if(v<36||v>227)continue
    const w=(Math.max(r,g,b)-Math.min(r,g,b)+6)**2
    for(let j=0;j<3;j++){sum[j]+=data[i+j]*w;bright[j]+=data[i+j]*v}
    weights+=w;hi+=v
  }
  return [sum.map(x=>Math.round(x/(weights||1))),bright.map(x=>Math.round(x/(hi||1)))]
}
function dyes(id,k,[cloth,shine]){
  const u=roster[id]
  const base=hex(dye[u.faction]||'845337')
  const main=uniform[id]?hex(uniform[id]):mix(base,cloth,0.38)
  const light=mix(shine,[200,202,225],.55)
  const vivid=main.map(x=>Math.min(255,Math.round(x*1.45)))
  const dyed=[[16,15,30],mix([13,13,30],main,.24),mix([13,13,30],main,.58),main,vivid,mix(vivid,light,.35),light,mix(light,[255,244,222],.55),[255,251,231]]
  const human=!['wolf','spider','oak','dragon','eagle','mammoth','bat','firelord','wyvern','water','bear','giant'].includes(k)
  const metal=ramps.iron.map((v,i)=>mix(v,shine,Math.min(i,8-i)*.025))
  const dark=['wraith','blackHorse','troll','mace'].includes(k)
  return (r,g,b)=>{
    const v=(r+g*2+b)/4
    if(v<=25)return ramps.iron[0]
    const ix=indexColor(v,8)
    let group=metal
    if(r-b>28&&r-g>8)group=g-b>(r-b)*.55?ramps.gold:ramps.hide
    else if(g>b+15 && r>b+12)group=ramps.leaf
    let trim=human && (b>r+15&&b>g-10 || g>r+6&&g>b+3 || r>g*1.65&&b>g*.74&&r>68)
    if(['hood','woods','ranger','ranger2','small'].includes(k)&&g>=r*.89&&r>b+10)trim=true
    if(['highKing','marshal'].includes(k)&&g>r) return [r,g,b].map(c=>Math.min(255,Math.round(c/8)*8))
    if(k==='mage' && v>52 && v<216)trim=true
    if(k==='whiteHorse' && id==='gandalf_mounted' && b>r+12)trim=true
    if(u.faction==='dead')trim=true
    if(trim)return dyed[indexColor(v*(dark?1.03:1.21),8)]
    if(!human)return mix(group===metal?metal[ix]:[r,g,b],shine,.08).map(c=>Math.min(255,Math.round(c/16)*16))
    return group[ix]
  }
}
// Pin decoded pixels so a PNG recompression is harmless. These are the
// approved eight-pose reference strips, including transparency and pivots.
function verifyGlorfindel(){
  const image=PNG.sync.read(fs.readFileSync(__dirname+'/game/band.png'))
  const rows=[
    [7,'glorfindel_foot','a679f9d6328737e1cec43a93e582e840e79b2b035478081f34129735cc781c38'],
    [8,'glorfindel_mounted','4ad63083c99604370ccf22926386aa12eb7121cb8bf559cd20c65ff75f3128b0']
  ]
  const stride=160*8*120*4
  for(const [i,id,expected] of rows){
    const pixels=image.data.subarray(i*stride,(i+1)*stride)
    const actual=createHash('sha256').update(pixels).digest('hex')
    if(image.width!==1280 || reference[i]!==id || actual!==expected)
      throw Error(id+' reference art changed. Compare band.png with the approved Glorfindel poses in e1bfa125.')
  }
}

async function build(){
  verifyGlorfindel()
  fs.mkdirSync(out,{recursive:true})
  const bank=require('./field-poses.cjs')()
  const meta=[],seen=new Map()
  const perPage=8
  let page
  for(const id of Object.keys(kits))if(!roster[id])throw Error(id)
  for(const [i,id] of ids.entries()){
    if(i%perPage===0)page=new PNG({width:1280,height:120*perPage})
    const k=kit(id,roster[id]),entry=bank[k]
    if(!entry)throw Error(id+' missing '+k)
    const colors=await accent(id)
    const paint=dyes(id,k,colors), cache=new Map()
    const hashes=new Set()
    let width=0
    entry.frames.forEach((src,j)=>{
      const pixels=Buffer.from(src)
      let ink=0
      for(let n=0;n<pixels.length;n+=4){
        if(!src[n+3])continue
        const key=src.readUInt32BE(n)
        if(!cache.has(key))cache.set(key,paint(src[n],src[n+1],src[n+2]))
        pixels.set(cache.get(key),n);ink++
        const x=n/4%160,y=Math.floor(n/640)
        if(j===0)width=Math.max(width,2*Math.abs(x-80)+2)
        if(x<1||x>=159||y<1||y>=119)throw Error(id+' clipped '+j)
      }
      if(ink<280)throw Error(id+' missing pixels')
      hashes.add(createHash('sha1').update(pixels).digest('hex'))
      for(let y=0;y<120;y++)pixels.copy(page.data,((i%perPage*120+y)*1280+j*160)*4,y*640,y*640+640)

    })
    if(hashes.size!==8)throw Error(id+' duplicated pose')
    const hash=[...hashes].join('')
    if(seen.has(hash))throw Error(id+' duplicates '+seen.get(hash))
    seen.set(hash,id)
    meta.push({id,kit:k,width,height:entry.height,trail:uniform[id]||dye[roster[id].faction]||'b2916b'})
    if(i%perPage===perPage-1||i===ids.length-1)
      fs.writeFileSync(out+'/page'+Math.floor(i/perPage)+'.png',PNG.sync.write(page,{deflateLevel:8,filterType:0}))
  }
  fs.writeFileSync(out+'/catalog.json',JSON.stringify(meta,null,1)+'\n')
  console.log(ids.length,'profiles',seen.size,'distinct strips',new Set(meta.map(a=>a.kit)).size,'pose sets')
}
build().catch(e=>{console.error(e);process.exitCode=1})
