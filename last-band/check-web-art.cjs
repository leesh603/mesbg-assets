// Validate the public roster independently from the Godot page packer.
// Usage: node last-band/check-web-art.cjs /tmp/warband-web
const fs=require('node:fs')
const path=require('node:path')
const assert=require('node:assert/strict')
const sharp=require('sharp')
const {PNG}=require('pngjs')
const {width,height,slots,special,density,detailPath}=require('./field-poses.cjs')
const source=require('./game/roster.json')
const read=name=>PNG.sync.read(fs.readFileSync(path.join(__dirname,name+'.png')))
const band=read('game/band')
const flame=read('game/foot-fire')
const original=JSON.parse(fs.readFileSync(path.join(__dirname,'game/battle.gd'),'utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])

function compare(image,x,y,pixels,frame,id,scale=1){
  const w=width*scale, h=height*scale
  let count=0
  for(let v=0;v<h;v++)for(let u=0;u<w;u++){
    const p=((y+v)*image.width+x+u)*4
    const q=(v*w*10+frame*w+u)*4
    let rgba=image.data.readUInt32BE(p)
    // The original eight poses have an additional animated flame layer.
    if(id==='witchking_foot_mace'&&frame<slots.length){
      const fire=flame.data.readUInt32BE((v*flame.width+frame*width+u)*4)
      if(fire&255)rgba=fire
    }
    if(!(rgba&255)&&!pixels[q+3])continue
    if(pixels.readUInt32BE(q)!==rgba)throw Error(id+' mismatch in pose '+frame+' at '+u+','+v)
    count++
  }
  assert(count>0,id+' blank '+frame)
}

async function main(dir){
  assert(dir,'Specify a Web build directory')
  const page=fs.readFileSync(path.join(dir,'roster.html'),'utf8')
  const {units}=JSON.parse(page.match(/const data=(\{.*\})\n/)[1])
  const folder=path.join(dir,'moves')
  const names=Object.keys(source).sort()
  assert.deepEqual(units.map(u=>u[0]).sort(),names)
  assert.deepEqual(fs.readdirSync(folder).sort(),names.map(id=>id+'.webp').sort())
  let total=0
  for(const [id,name,,base] of units){
    assert.equal(name,source[id].name)
    assert.equal(base,source[id].mm)
    const file=path.join(folder,id+'.webp')
    const {data,info}=await sharp(file).ensureAlpha().raw().toBuffer({resolveWithObject:true})
    const scale=density(id)
    assert.deepEqual([info.width,info.height,info.channels],[10*width*scale,height*scale,4])
    if(scale>1){
      const hd=read('game/'+detailPath(id))
      for(let i=0;i<10;i++)compare(hd,i*width*scale,0,data,i,id,scale)
      total+=10
      continue
    }
    const index=original.indexOf(id)
    const sheet=index<0?read('art/individual/'+id):band
    const y=Math.max(0,index)*height
    for(let i=0;i<slots.length;i++)compare(sheet,i*width,y,data,i,id)
    if(special.has(id)){
      compare(sheet,(id==='watcher_in_the_water'?5:4)*width,y,data,8,id)
      compare(sheet,3*width,y,data,9,id)
    }else{
      compare(read('art/signals/'+id),0,0,data,8,id)
      compare(read('art/defeat/'+id),0,0,data,9,id)
    }
    total+=10
  }
  console.log('PASS',units.length,'Web entries and',total,'display cells agree with their registered drawings')
}
main(process.argv[2]).catch(e=>{console.error(e);process.exitCode=1})
