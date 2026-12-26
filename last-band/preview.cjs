// Render two comparison sheets from the exact textures used by the game.
const {PNG}=require('pngjs'),sharp=require('sharp'),fs=require('node:fs')
const root=__dirname+'/game/'
const orig=JSON.parse(fs.readFileSync(root+'battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1])
const list=require('./game/field/catalog.json'),files={}
const foot=['glorfindel_foot','aragorn','boromir','mt_spear','legolas','gimli','gandalf']
const horse=['glorfindel_mounted','aragorn_mounted','theoden','eomer','dol_amroth_knight','gandalf_white_mounted','eowyn_mounted']
const out=process.argv[2]
async function render(name,pose,size){
  const dst=new PNG({width:size*foot.length,height:240})
  for(const [i,id] of [...foot,...horse].entries()){
    let row=orig.indexOf(id),f='band'
    if(row<0){
      row=list.findIndex(e=>e.id===id)
      if(row<0)throw Error(id)
      f='field/page'+Math.floor(row/8)
      row%=8
    }
    const a=files[f]??=PNG.sync.read(fs.readFileSync(root+f+'.png'))
    PNG.bitblt(a,dst,pose*160+(160-size)/2,row*120,size,120,i%foot.length*size,Math.floor(i/foot.length)*120)
  }
  await sharp(PNG.sync.write(dst)).flatten({background:'#222933'})
    .resize(dst.width*2,dst.height*2,{kernel:'nearest'}).png().toFile(out+'/'+name+'.png')
}
render('idle',0,120).then(()=>render('attack',2,160)).catch(e=>{console.error(e);process.exitCode=1})
