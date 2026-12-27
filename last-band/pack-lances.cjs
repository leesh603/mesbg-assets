// Rebuild cavalry sprites from individual riders and their rigid weapons.
// Hand centres and angle in degrees follow field-poses.cjs, then rally and fall.
// The game and the roster both consume these baked sprites.
const fs = require('node:fs')
const {PNG} = require('pngjs')
const {paletteFor,indexPixels} = require('./sprite-palette.cjs')
const {width,height,slots} = require('./field-poses.cjs')
const folder = __dirname+'/art/'
const read = id => PNG.sync.read(fs.readFileSync(folder+'lances/'+id+'.png'))
// Length, grip distance from butt, maximum thickness in game pixels.
const weapons = {
  dead_rider: [116,36,7],
  ash: [96,16,11], light: [106,36,5], guard: [106,34,7], pike: [106,33,5]
}
const loadout = {
  numenorean_knight:'guard',
  dead_rider:'guard',
  dragon_knight:'guard', variag_horseman:'light', easterling_kataphrakt:'pike',
  arnor_knight:'guard',
  celegorm_mounted:'light',
  elf_knight:'light', elven_lancer:'guard',
  galadhrim_knight:'pike',
  morgul_knight:'guard', black_numenorean_mounted:'pike',
  imrahil_mounted:'ash', dol_amroth_knight:'ash',
  rohan_rider:'light', rohan_redshield:'light', dunhere_mounted:'light',
  rohan_royal_guard_mounted:'guard', sons_of_eorl:'guard',
  eorl_the_young:'light', eorl_the_young_mounted:'guard', eomund:'pike'
}
const grips = {
  numenorean_knight: [
    [73,63,-40],[76,66,-30],[84,64,0],[70,45,-22],[79,72,16],
    [48,18,-11],[84,74,20],[73,62,-30],[54,8,-4],[80,100,9]
  ],
  dead_rider: [
    [73,55,-35],[75,56,-26],[76,68,-9],[64,41,-22],[78,70,16],
    [52,17,-10],[87,66,28],[76,56,-26],[55,8,-3],[76,74,26]
  ],
  dragon_knight: [
    [69,55,-34],[77,59,-30],[77,55,0],[66,49,-16],[80,66,12],
    [52,25,-17],[86,67,21],[68,57,-27],[52,10,-5],[78,87,20]
  ],
  variag_horseman: [
    [74,62,-32],[77,64,-30],[81,62,0],[66,55,-16],[78,73,15],
    [55,26,-18],[84,73,24],[73,61,-30],[51,10,-5],[77,87,20]
  ],
  easterling_kataphrakt: [
    [74,56,-29],[76,58,-23],[78,58,0],[67,44,-18],[79,67,14],
    [52,26,-18],[78,70,20],[70,61,-30],[56,9,-4],[76,85,22]
  ],
  arnor_knight: [
    [73,55,-37],[75,60,-26],[82,58,0],[72,43,-18],[78,64,15],
    [71,39,-8],[83,57,22],[77,58,-29],[51,8,-4],[78,76,30]
  ],
  celegorm_mounted: [
    [80,58,-42],[78,62,-31],[82,49,0],[70,53,-26],[83,62,18],
    [57,50,-5],[89,66,24],[75,54,-29],[75,9,-5],[85,79,29]
  ],
  elf_knight: [
    [71,63,-48],[80,66,-35],[84,44,1],[72,56,-25],[86,60,16],
    [55,42,2],[78,63,23],[75,54,-37],[55,12,-6],[80,74,32]
  ],
  elven_lancer: [
    [71,62,-29],[79,60,-17],[84,43,4],[76,48,-28],[74,61,11],
    [60,47,4],[85,62,19],[77,59,-24],[61,9,-3],[87,76,28]
  ],
  galadhrim_knight: [
    [76,57,-43],[74,61,-31],[83,43,0],[66,49,-21],[81,60,15],
    [61,42,2],[84,65,21],[78,58,-37],[76,15,-7],[87,78,28]
  ],
  morgul_knight: [
    [79,56,-43],[86,55,-29],[87,59,1],[74,47,-17],[81,57,19],
    [79,52,-6],[84,57,23],[80,55,-35],[81,48,-38],[86,72,33]
  ],
  black_numenorean_mounted: [
    [80,54,-41],[82,58,-31],[86,62,0],[75,49,-26],[78,59,21],
    [77,57,-10],[87,62,15],[84,54,-33],[83,48,-39],[85,74,34]
  ],
  rohan_rider: [
    [80,63,-50],[85,67,-35],[86,69,1],[76,56,-23],[82,70,17],
    [76,65,-9],[85,68,19],[82,64,-40],[82,55,-47],[82,79,31]
  ],
  rohan_royal_guard_mounted: [
    [81,53,-38],[89,55,-28],[86,62,0],[70,45,-29],[82,64,20],
    [80,57,-5],[88,56,22],[85,57,-35],[80,48,-39],[82,69,39]
  ],
  sons_of_eorl: [
    [81,55,-31],[88,60,-30],[86,63,0],[78,48,-10],[82,67,25],
    [83,58,-6],[88,61,18],[85,61,-30],[79,52,-36],[85,74,33]
  ],
  dunhere_mounted: [
    [79,55,-41],[89,62,-28],[87,65,0],[78,49,-26],[84,68,17],
    [80,58,-9],[84,61,12],[84,58,-32],[79,50,-39],[84,74,35]
  ],
  eorl_the_young: [
    [80,52,-39],[86,55,-30],[89,59,-3],[69,46,-20],[83,61,18],
    [84,55,-7],[87,59,22],[87,55,-32],[79,49,-40],[83,72,31]
  ],
  eorl_the_young_mounted: [
    [79,50,-32],[87,54,-32],[86,58,0],[68,44,-20],[80,60,20],
    [84,51,-6],[86,54,21],[83,54,-33],[78,46,-35],[84,66,38]
  ],
  rohan_redshield: [
    [83,58,-43],[87,63,-32],[88,64,0],[72,54,-29],[81,68,23],
    [81,61,-4],[81,62,20],[85,60,-35],[80,54,-44],[84,75,30]
  ],
  eomund: [
    [78,55,-37],[83,58,-32],[85,62,0],[69,49,-18],[81,61,20],
    [83,54,-6],[86,58,18],[81,54,-36],[78,48,-39],[83,70,34]
  ],
  imrahil_mounted: [
    [80,46,-33],[77,52,-34],[68,58,0],[69,43,-8],[78,53,26],
    [72,51,-4],[76,49,30],[82,48,-33],[77,43,-29],[76,60,40]
  ],
  dol_amroth_knight: [
    [82,54,-36],[76,56,-30],[71,66,0],[74,51,9],[69,63,22],
    [69,61,-6],[73,60,24],[81,57,-30],[78,52,-34],[74,72,33]
  ]
}
function equip(tile,lance,[length,pivot,thickness],[gx,gy,degrees]){
  // Keep the grip and weapon dimensions in world pixels. Sample the original
  // lance separately for each atlas, including the close-up views.
  const {width:w,height:h}=tile
  const density=h/height
  gx*=density
  gy*=density
  if(!tile.data[(gy*w+gx)*4+3])throw Error('Missing grip '+[gx,gy])
  const c = Math.cos(degrees*Math.PI/180), s = Math.sin(degrees*Math.PI/180)
  // Paint behind the fingers between -3 and +3.
  const r=Math.ceil(Math.hypot(Math.max(pivot,length-pivot),thickness/2)*density)
  for(let y=-r;y<=r;y++)for(let x=-r;x<=r;x++){
    const u=(x*c+y*s)/density, v=(-x*s+y*c)/density
    if(Math.abs(u)<3 || u< -pivot || u>=length-pivot || Math.abs(v)>=thickness/2)continue
    const ix=Math.floor((u+pivot)*lance.width/length), iy=Math.floor((v+thickness/2)*lance.height/thickness)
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
  const riders=read(id), weapon=read(loadout[id])
  const dimensions=weapons[id] || weapons[loadout[id]]
  const detailed=fs.existsSync(folder+'lances/'+id+'-hd.png')
  if(detailed)indexPixels(weapon.data,paletteFor(weapon.data,8))
  if(riders.width!==width*anchors.length || riders.height!==height)throw Error(id)
  function save(kind,first,count,source=riders){
    const {height:h}=source,w=width*h/height
    if(source.width!==w*anchors.length)throw Error('Bad rider strip: '+id)
    const sheet=new PNG({width:w*count,height:h})
    for(let i=0;i<count;i++){
      const tile=new PNG({width:w,height:h})
      PNG.bitblt(source,tile,(first+i)*w,0,w,h,0,0)
      equip(tile,weapon,dimensions,anchors[first+i])
      const column = id==='rohan_rider' && [1,7].includes(i) ? 8-i : i
      PNG.bitblt(tile,sheet,0,0,w,h,column*w,0)
    }
    if(kind==='individual' && id==='rohan_rider'){
      const file=__dirname+'/game/band.png'
      const band=PNG.sync.read(fs.readFileSync(file))
      const row=JSON.parse(fs.readFileSync(__dirname+'/game/battle.gd','utf8').match(/const ORIGINAL = (\[[^\]]+\])/)[1]).indexOf(id)
      if(row<0 || sheet.width!==band.width)throw Error('Missing cavalry row')
      const start=row*sheet.data.length
      if(process.argv.includes('--check')){
        if(!band.data.subarray(start,start+sheet.data.length).equals(sheet.data))throw Error('Stale rider in band')
      }else{
        sheet.data.copy(band.data,start)
        fs.writeFileSync(file,PNG.sync.write(band))
      }
      return
    }
    const path=(kind==='details'?__dirname+'/game/':folder)+kind+'/'+id+'.png'
    if(process.argv.includes('--check')){
      if(!PNG.sync.read(fs.readFileSync(path)).data.equals(sheet.data))throw Error('Stale lance in '+path)
    }else fs.writeFileSync(path,PNG.sync.write(sheet))
  }
  save('individual',0,slots.length)
  save('signals',8,1)
  save('defeat',9,1)
  if(detailed){
    const hd=read(id+'-hd')
    if(hd.height!==2*height)throw Error('Bad close-up height: '+id)
    save('details',0,anchors.length,hd)
  }
}
