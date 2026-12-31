// node check-cutouts.cjs [report.tsv] — after pack-field.cjs.
// Inspect the packed pixels sampled by Godot. check-art.cjs separately
// verifies the importer and palette, and check-web-art.cjs the WebP strips.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const sharp = require('sharp')
const {density, detailPath, width, height, slots} = require('./field-poses.cjs')
const game = __dirname + '/game/'
const script = name => fs.readFileSync(game+name+'.gd','utf8')
const original = JSON.parse(script('battle').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const catalog = require('./game/field/catalog.json')
const roster = original.concat(catalog.map(o=>o.id))
const plates = new Map()

// Group by texture so the large battlefield pages are decoded only once.
function cells(path,id,kind,w,h,count,row=0,first=0,offset=0){
  if(!plates.has(path))plates.set(path,[])
  plates.get(path).push({id,kind,w,h,count,row,first,offset})
}
for(const [i,id] of roster.entries()){
  const j=i-original.length
  cells(j<0?'band':'field/page'+Math.floor(j/8),id,'lo',width,height,slots.length,j<0?i:j%8)
  for(const [k,group] of ['actions','fallen'].entries()){
    cells('field/'+group+Math.floor(i/100),id,'lo',width,height,1,0,8+k,i%100)
  }
  if(density(id)===2)cells(detailPath(id),id,'hi',2*width,2*height,10)
}
const names = (dir,re) => fs.readdirSync(game+dir).filter(n=>re.test(n)).sort().map(n=>n.slice(0,-4))
for(const id of names('field',/^coat_.*\.png$/))cells('field/'+id,id,'coat',320,240,10)
for(const id of names('flight',/\.png$/))cells('flight/'+id,id,'air',480,360,11)
for(const id of names('',/-bow\.png$/))cells(id,id,'bow',160,120,5)
const throwers = JSON.parse(script('javelins').match(/const MEN = (\[[^\]]+\])/)[1])
throwers.forEach((id,i)=>cells('rohan_javelins',id,'spear',288,224,10,i))

// These poses have detached artwork. Limit exceptions to the inspected
// component sizes in that exact cell, not to a whole character or sheet.
const islands = {
  'kardush/hi/5':[14], 'kardush/lo/8':[1], // sparks
  'uruk_sapper/hi/4':[8], 'uruk_sapper/lo/4':[1],
  'witchking_mounted_sheet/hi/0':[2], 'witchking_mounted_sheet/lo/0':[1],
  'witchking_fellbeast/air/0':[5],
  'elf_seer/hi/3':[24], // pendant
  'necromancer/hi/0':[411], 'necromancer/hi/6':[293], // magic
  'crebain_swarm/hi/0':[1254], 'crebain_swarm/hi/1':[1868],
  'crebain_swarm/hi/3':[1343], 'crebain_swarm/hi/6':[2260], 'crebain_swarm/hi/8':[2560]
}

function inspect(src,x,y,w,h,name){
  // Transparent padding on all sides prevents component walks wrapping a row.
  const pitch=w+2,n=pitch*(h+2)
  const mask=new Uint8Array(n),light=new Uint8Array(n),queue=new Int32Array(n)
  const axis=[1,-1,pitch,-pitch],around=axis.concat([pitch+1,pitch-1,1-pitch,-1-pitch])
  let pixels=0,edge=0,bright=0
  for(let v=0;v<h;v++)for(let u=0;u<w;u++){
    const p=4*((y+v)*src.info.width+x+u),d=src.data
    if(!d[p+3])continue
    if(d[p+3]!==255)throw Error(name+' partial alpha at '+u+','+v)
    if(!u||!v||u===w-1||v===h-1)throw Error(name+' clipped at '+u+','+v)
    const k=(v+1)*pitch+u+1
    mask[k]=1
    light[k]=(d[p]+2*d[p+1]+d[p+2])>>2
    pixels++
  }
  assert(pixels,name+' empty')
  const parts=[]
  for(let i=0;i<n;i++){
    if(!mask[i])continue
    // A bright rim outside dark ink is a review signal. Silver and flames
    // can produce the same contrast, so never erase based on this alone.
    let exposed=false,rim=false
    for(const s of axis)if(!mask[i+s]){
      exposed=true
      if(mask[i-s]&&mask[i-2*s]&&light[i]>85&&light[i]>light[i-s]+36)rim=true
    }
    if(exposed)edge++
    if(rim)bright++
    if(mask[i]===2)continue
    let end=1
    queue[0]=i
    mask[i]=2
    for(let j=0;j<end;j++)for(const step of around){
      const k=queue[j]+step
      if(mask[k]===1){queue[end++]=k;mask[k]=2}
    }
    parts.push(end)
  }
  const loose=parts.sort((a,b)=>b-a).slice(1)
  if(loose.length)assert.deepEqual(loose,islands[name]||[],name+' unexpected detached pixels')
  return [pixels,edge,bright,loose.join(',')||'-']
}

async function main(){
  const rows=[],counts={},seen=new Set()
  assert.deepEqual([...new Set(roster)].sort(),Object.keys(require('./game/roster.json')).sort())
  for(const [path,sets] of plates){
    const src=await sharp(game+path+'.png').ensureAlpha().raw().toBuffer({resolveWithObject:true})
    const {width:sw,height:sh,channels}=src.info
    assert.equal(channels,4)
    for(const {id,kind,w,h,count,row,first,offset} of sets){
      assert(sw%w===0&&sh%h===0,path+' dimensions')
      for(let j=0;j<count;j++){
        const name=[id,kind,first+j].join('/'),cols=sw/w
        const x=(offset+j)%cols*w,y=(row+Math.floor((offset+j)/cols))*h
        assert(y+h<=sh&&!seen.has(name),name)
        seen.add(name)
        rows.push([id,kind,first+j,...inspect(src,x,y,w,h,name)])
        counts[kind]=(counts[kind]||0)+1
      }
    }
  }
  assert.equal(counts.lo,roster.length*10)
  assert.equal(counts.hi,roster.filter(id=>density(id)===2).length*10)
  assert.deepEqual([counts.coat,counts.air,counts.bow,counts.spear],[270,33,25,40])
  if(process.argv[2]){
    const header=['id','sheet','frame','pixels','edge','bright_rim','detached_sizes']
    fs.writeFileSync(process.argv[2],[header,...rows].map(row=>row.join('\t')).join('\n')+'\n')
  }
  console.log('PASS',roster.length,'units,',rows.length,'cutouts',counts)
  console.log(rows.filter(row=>row.at(-1)!=='-').length,'poses with reviewed separate parts')
}
main().catch(e=>{console.error(e);process.exitCode=1})
