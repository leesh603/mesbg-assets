// Rebuild the Dol Amroth sprites from unarmed riders and one rigid ash lance.
// Hand centres and angle in degrees follow field-poses.cjs, then rally and fall.
// The game and the roster both consume these baked sprites.
const fs = require('node:fs')
const {PNG} = require('pngjs')
const {width:w,height:h,slots} = require('./field-poses.cjs')
const folder = __dirname+'/art/'
const read = id => PNG.sync.read(fs.readFileSync(folder+'lances/'+id+'.png'))
const lance = read('ash')
const grips = {
  imrahil_mounted: [
    [80,46,-33],[77,52,-34],[68,58,0],[69,43,-8],[78,53,26],
    [72,51,-4],[76,49,30],[82,48,-33],[77,43,-29],[76,60,40]
  ],
  dol_amroth_knight: [
    [82,54,-36],[76,56,-30],[71,66,0],[74,51,9],[69,63,22],
    [69,61,-6],[73,60,24],[81,57,-30],[78,52,-34],[74,72,33]
  ]
}
function equip(tile,[gx,gy,degrees]){
  if(!tile.data[(gy*w+gx)*4+3])throw Error('Missing grip '+[gx,gy])
  const c = Math.cos(degrees*Math.PI/180), s = Math.sin(degrees*Math.PI/180)
  // Same 96px lance throughout. Paint behind the fingers between -3 and +3.
  for(let y=-84;y<=84;y++)for(let x=-84;x<=84;x++){
    const u=x*c+y*s, v=-x*s+y*c
    if(Math.abs(u)<3 || u< -16 || u>=80 || Math.abs(v)>=5.5)continue
    const ix=Math.floor((u+16)*lance.width/96), iy=Math.floor((v+5.5)*lance.height/11)
    if(ix>=lance.width || iy>=lance.height)continue
    const p=4*(iy*lance.width+ix)
    if(lance.data[p+3]<100)continue
    const X=gx+x,Y=gy+y
    if(X<1 || Y<1 || X>=w-1 || Y>=h-1)throw Error('Clipped lance '+[gx,gy,degrees,X,Y])
    const dest=4*(Y*w+X)
    lance.data.copy(tile.data,dest,p,p+3)
    tile.data[dest+3]=255
  }
}
for(const [id,anchors] of Object.entries(grips)){
  const riders=read(id)
  if(riders.width!==w*anchors.length || riders.height!==h)throw Error(id)
  function save(kind,first,count){
    const sheet=new PNG({width:w*count,height:h})
    for(let i=0;i<count;i++){
      const tile=new PNG({width:w,height:h})
      PNG.bitblt(riders,tile,(first+i)*w,0,w,h,0,0)
      equip(tile,anchors[first+i])
      PNG.bitblt(tile,sheet,0,0,w,h,i*w,0)
    }
    const path=folder+kind+'/'+id+'.png'
    if(process.argv.includes('--check')){
      if(!PNG.sync.read(fs.readFileSync(path)).data.equals(sheet.data))throw Error('Stale lance in '+path)
    }else fs.writeFileSync(path,PNG.sync.write(sheet))
  }
  save('individual',0,slots.length)
  save('signals',8,1)
  save('defeat',9,1)
}
