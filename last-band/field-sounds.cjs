const fs=require('fs'),path=require('path')
const rate=32000,dir=path.join(__dirname,'game','field_audio')
fs.mkdirSync(dir,{recursive:true})
let seed=7742
function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const kinds=['flyby','aircut','clash','shield','mail','axe','maul','drawstring','splinter','lance','rattle','claw']
for(const kind of kinds)for(let take=1;take<=3;take++){
 const x=new Float64Array(rate),pi=Math.PI,scale=.92+rand()*.16
 function layer(at,duration,freq,end,gain,noise=false,rise=.001,decay=6){
  let p=0,lo=0,hi=0
  for(let j=0;j<duration*rate;j++){
   const i=j+Math.floor(at*rate),t=j/rate,u=t/duration,f=scale*(freq+(end-freq)*u)
   p+=2*pi*f/rate
   let y=Math.sin(p)
   if(noise){
    let white=rand()*2-1
    lo+=(white-lo)*(1-Math.exp(-8*f/rate))
    hi+=(white-hi)*(1-Math.exp(-2*f/rate))
    y=(lo-hi)*3
   }
   x[i]+=gain*y*Math.min(1,t/rise)*Math.exp(-decay*u)*Math.min(1,(duration-t)*180)
  }
 }
 function body(f,a=1,t=0){
  layer(t,.135,f,f*.34,a*.6)
  layer(t,.18,f*3,f,a,true)
  layer(t,.044,4600,1300,a*.53,true)
 }
 function modes(t,f,a,len){
  for(const ratio of [1,1.54,2.31,3.76,5.18,7.36]){
   let h=f*ratio*(.98+.04*rand())
   layer(t,len/Math.sqrt(ratio),h,h*.998,a/Math.sqrt(ratio),false,.0005)
  }
 }
 function links(t,n,f,a){
  for(let j=0;j<n;j++){
   const u=j/n
   modes(t+u*.19+rand()*.012,f*(.7+rand()),a*(1-u),.05+rand()*.09)
  }
 }
 switch(kind){
  case 'flyby':
   layer(0,.25,4700,630,.92,true,.075,1.9)
   layer(.018,.19,1860,620,.19,false,.055,2.3)
   layer(.04,.24,700,110,.81,true,.042,3.6);break
  case 'aircut':
   layer(0,.29,1500,140,.94,true,.055,3.7)
   layer(.04,.19,3400,500,.4,true,.023,4);break
  case 'clash':
   body(260);modes(0,968,.49,.54);modes(.013,1285,.27,.41)
   layer(.02,.14,5600,1100,.51,true,.009);break
  case 'shield':
   body(148);modes(.002,376,.33,.15);body(197,.56,.024);links(.018,6,1080,.13);break
  case 'mail':
   body(180);modes(0,620,.42,.26);links(.008,14,1760,.22);break
  case 'axe':
   body(149);modes(.002,755,.34,.22);layer(.014,.16,2600,420,.9,true);body(107,.57,.038);break
  case 'maul':
   body(99);body(185,.65,.017);modes(.006,332,.34,.32);layer(.02,.3,320,86,.85,true);break
  case 'drawstring':
   layer(0,.27,177,74,.46);layer(0,.19,348,290,.28);layer(.002,.13,4000,910,.7,true);modes(.008,462,.18,.13);break
  case 'splinter':
   body(281);for(let j=0;j<9;j++)body(480+rand()*730,.27*(1-j/10),.008+j*.009+rand()*.008);break
  case 'lance':
   body(232);body(126,.7,.019);modes(.005,1260,.27,.19);layer(.018,.13,5200,740,.65,true);break
  case 'rattle':
   layer(0,.24,860,240,.62,true,.025);links(0,23,1430,.25);body(222,.55,.081);break
  case 'claw':
   for(let j=0;j<3;j++)layer(j*.022,.14,4100,310,.62,true,.008)
   body(119,.83,.031);break
 }
 for(let i=x.length-1;i>2400;i--)x[i]+=.089*x[i-981]+.047*x[i-1931]
 const peak=x.reduce((m,v)=>Math.max(m,Math.abs(v)),0)
 const n=Math.min(x.length,x.findLastIndex(v=>Math.abs(v)>.001*peak)+640)
 const b=Buffer.alloc(44+2*n)
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16)
 b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28)
 b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(2*n,40)
 for(let i=0;i<n;i++)b.writeInt16LE(Math.round(x[i]*26800/peak*Math.min(1,(n-i)/200)),44+i*2)
 fs.writeFileSync(path.join(dir,kind+'_'+take+'.wav'),b)
}
