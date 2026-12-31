// Deterministic one-shots. Run with Node from any directory. No samples or runtime synthesis.
const fs=require('fs'),path=require('path')
const game=path.join(__dirname,'game'),out=path.join(game,'skill_audio')
const {heroes,acts}=require('./game/lore.json'),roster=require('./game/roster.json')
const rate=24000,tau=2*Math.PI
fs.mkdirSync(out,{recursive:true})
function render(name,recipe){
 let seed=7281
 for(const c of name)seed=(Math.imul(seed,31)+c.charCodeAt(0))>>>0
 const rand=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)
 const x=new Float64Array(rate*2),material=.88+.24*rand()
 // Log-frequency sweeps and band-limited air, with separate attack and decay.
 function sweep(t,d,a,b,v,attack=.003,air=false,decay=4){
  let phase=0,lo=0,hi=0,f=a*material,step=(b/a)**(1/(d*rate))
  for(let i=0,j=Math.round(t*rate);i<d*rate&&j<x.length;i++,j++){
   const u=i/(rate*d),env=Math.min(1,i/(rate*attack),(1-u)*20)*Math.exp(-decay*u)
   f*=step
   if(air){
    let w=2*rand()-1
    lo+=(w-lo)*Math.min(.94,8*f/rate)
    hi+=(w-hi)*Math.min(.94,1.7*f/rate)
    x[j]+=v*(lo-hi)*env*2.5
   }else{
    phase+=tau*f/rate
    x[j]+=v*Math.sin(phase)*env
   }
  }
 }
 const wind=(t,d,a,b,v=1,r=.012)=>sweep(t,d,a,b,v,r,true,2.9)
 function ring(t,f,v=1,d=.46){
  for(const h of [1,1.48,2.37,3.83,5.22]){
   let q=f*h*(.99+rand()*.02)
   if(q<9200)sweep(t,d/Math.sqrt(h),q,q*.993,v*.46/h**.68,.002)
  }
 }
 function hit(t,f=140,v=1){
  sweep(t,.18,f*1.5,f*.44,v*.7)
  wind(t,.13,f*4,f,v,.001)
  wind(t,.046,5300,1200,v*.61,.001)
 }
 function scatter(t,d,f,n,v){
  for(let i=0;i<n;i++){
   let u=rand(),q=f*(.62+rand()*.85)
   ring(t+d*u,q,v*(1-u*.7),.047+rand()*.13)
  }
 }
 const slash=(t,v=1)=>{wind(t,.25,3200,250,v,.045);wind(t+.035,.14,5200,1800,v*.45)}
 const steel=(t,v=1)=>{hit(t,266,v);ring(t,950,v);ring(t+.012,1360,v*.52)}
 const shield=(t,v=1)=>{hit(t,142,v);ring(t,377,.68*v,.17);scatter(t,.15,1580,9,.28*v)}
 const bow=t=>{sweep(t,.19,254,118,.7);wind(t,.11,4100,1400,.62,.001);wind(t+.055,.28,3100,320,.9,.04)}
 const frost=t=>{wind(t,.8,2900,870,.64,.07);scatter(t,.55,2700,27,.44);ring(t,1470,.57,.76)}
 const bloom=(t,f=620)=>{wind(t,.88,640,3000,.54,.11);ring(t,f,.85,.95);scatter(t+.08,.59,1830,14,.36)}
 const voids=(t,f=380)=>{sweep(t,.68,f,50,.8,.055,false,1.8);wind(t,.77,1840,96,.94,.09);sweep(t,.64,f*1.041,78,.5,.08)}
 const blast=t=>{hit(t,98,1.3);wind(t,.72,1380,112,.91,.003);sweep(t,.45,174,38,.81)}
 const fire=t=>{wind(t,.86,230,1600,1,.03);wind(t+.06,.85,2100,164,.84);scatter(t,.68,660,37,.41);hit(t+.078,123)}
 // Foley plays one separately controllable signal over these actions.
 // Retain only a soft breath, consuming the same noise samples as before.
 let withCall=false
 const breath=(t,d=.54)=>{withCall=true;wind(t,d,280,580,.16,.09)}
 const march=(t,n,gap)=>{for(let i=0;i<n;i++){hit(t+i*gap,120+rand()*55,.9);scatter(t+i*gap,.09,940,5,.26)}}
 const crack=t=>{wind(t,.11,5400,840,1.15,.001);hit(t,209);scatter(t,.21,1180,12,.62)}
 const suck=t=>{wind(t,.37,110,3700,1.6,.29);sweep(t,.33,105,685,1.2,.25,false,1.25);hit(t+.32,119)}
 const shapes={
  bind:()=>{wind(0,.24,700,3700);scatter(.045,.25,1170,19,.61);steel(.23);ring(.25,393,.5)},
  command:()=>{breath(0,.42);sweep(.11,.42,412,152,.47);wind(.21,.29,1800,370)},
  blast:()=>{suck(0);blast(.31)},dart:()=>{sweep(0,.28,1600,178,.51);slash(0);hit(.17,149);voids(.18,230)},
  chill:()=>{frost(0);crack(.24);voids(.27,540)},flame:()=>{fire(0);blast(.19)},
  flood:()=>{for(let i=0;i<4;i++)wind(i*.1,.94,260+i*180,3100-i*610,1,.105);hit(.28,92);scatter(.31,.66,770,24,.4)},
  wrath:()=>{blast(0);for(let i=0;i<7;i++)hit(.048+i*.058,88+rand()*139,.83-i*.064);wind(.16,.85,480,1340)},
  light:()=>{bloom(0,1050);sweep(.03,.9,650,1360,.33,.21);scatter(.17,.4,3200,17,.3)},
  fury:()=>{march(0,3,.11);breath(.12);fire(.19)},
  heal:()=>{bloom(0,465);sweep(.09,.72,287,442,.45,.15);wind(.16,.65,320,1020,.5)},
  will:()=>{suck(0);bloom(.32,790)},dread:()=>{voids(0,195);wind(.13,1,600,92,.72,.12)},
  sap:()=>{suck(0);voids(.27,754);scatter(.39,.19,855,10,.49)},
  curse:()=>{ring(0,351,1,.86);ring(0,370,.74,.86);crack(.23);voids(.25,310)},
  wither:()=>{scatter(0,.49,402,29,.61);wind(0,.7,3500,310,.83,.03);hit(.33,153,.65)},
  banish:()=>{suck(0);steel(.31);frost(.33);wind(.38,.86,1600,5300,.78,.09)},
  fail:()=>{sweep(0,.24,354,85,.62);wind(.04,.28,1510,188,.64);scatter(.1,.1,810,6,.29)},
  resist:()=>{ring(0,870,.93,.38);shield(.03);wind(.04,.39,2100,490);ring(.09,1320,.52,.39)},
  move:()=>{slash(0);march(.07,2,.105)},charge:()=>{march(0,4,.085);wind(.08,.6,140,950,1,.1)},
  combat:()=>{steel(0);slash(.09);steel(.2,.76)},shoot:()=>{bow(0);bow(.15)},
  march:()=>march(0,4,.148),strike:()=>{slash(0);steel(.11);ring(.13,1700,.32)},
  defence:()=>{shield(0);shield(.145,.7);ring(.17,491,.54)},strength:()=>{hit(0,124);suck(.02);blast(.32)},
  challenge:()=>{steel(0);breath(.12,.58)},resolve:()=>{breath(0);ring(.11,631,.71,.64)},
  accuracy:()=>{wind(0,.34,2350,480,.71,.04);ring(.155,1210,.43,.21);hit(.15,332,.54)},
  channel:()=>{wind(0,.6,186,2450,1,.21);sweep(0,.56,174,537,.6,.25,false,1.4);ring(.33,935,.51)},
  bash:()=>{shield(0);hit(.082,105)},brace:()=>{scatter(0,.25,1140,13,.5);hit(.12,260);hit(.18,183)},
  sweep:()=>{wind(0,.46,4100,228,1,.085);ring(.05,818,.37,.24)},
  smash:()=>{sweep(0,.21,314,73,.64);wind(0,.25,890,144,1,.055);scatter(.04,.14,426,9,.5)},
  flurry:()=>{slash(0);slash(.105);slash(.21)},slip:()=>wind(0,.43,2850,325,.9,.025),
  pin:()=>{bow(0);sweep(.05,.26,1830,445,.36)},rush:()=>{march(0,3,.069);ring(.03,550,.42,.24)},
  hurl:()=>{wind(0,.48,408,1310,1,.082);sweep(.04,.36,118,354,.41)},
  shock:()=>{hit(0,99);ring(0,288,.64,.52)},cheer:()=>{shield(0);scatter(.11,.26,1175,19,.39)},
  leap:()=>{wind(0,.36,246,2850,1,.041);scatter(0,.08,730,6,.28)},
  barge:()=>{hit(0,122);hit(.09,94);scatter(.09,.16,541,15,.41)},
  rend:()=>{for(let i=0;i<3;i++)wind(i*.052,.145,4700,660,.92);scatter(.05,.17,1740,13,.36)}
 }
 if(name.startsWith('hero_')){
  const id=name.slice(5),act=acts[id],profile=roster[Object.keys(heroes).find(k=>heroes[k]===id)]
  const special={gandalf:'light',saruman:'command',elrond:'heal',galadriel:'will',witchking:'curse',legolas:'shoot',gimli:'combat',aragorn:'resolve',theoden:'charge',sauron:'wrath',eowyn:'strike',glorfindel:'banish',frodo:'bind',boromir:'challenge',eomer:'rush',radagast:'flood'}
  const verbs={mark:'strike',protect:'resolve',guard:'defence',hold:'brace',combat:'combat',reroll:'move',rally:'cheer',aim:'accuracy',veil:'slip',slow:'bind',riposte:'flurry',restore:'will',volley:'shoot',hit:'smash',push:'bash',heal:'heal',drain:'sap',fear:'dread'}
  const [,verb,key,n]=act.actions[0].split('.')
  const style=special[id]||(verb==='buff'?(+n<0?'wither':({fight:'strike',strength:'strength',defence:'defence',attacks:'combat',courage:'resolve',move:'march'})[key]):verbs[verb])
  if(!style)throw Error(id)
  shapes[style]()
  const delay=.045+rand()*.153
  if(id==='legolas')bow(.29)
  if(id==='gimli'||id==='sauron')hit(.26,99,1.32)
  if(id==='boromir')breath(.065,.86)
  if(profile.side==='evil')voids(delay,132+rand()*166)
  else if(/elf|rivendell|lothlorien|doriath|mirkwood/.test(profile.faction))bloom(delay,693+rand()*445)
  else if(/dwarf|erebor|iron_hills/.test(profile.faction))modesign()
  else if(profile.traits.includes('mounted'))march(delay,3,.068+rand()*.034)
  else if(act.resource==='will')frost(delay)
  else scatter(delay,.26,690+rand()*780,11,.43)
  function modesign(){ring(delay,360+rand()*227,.82,.43);hit(delay+.07,140)}
 }else if(name.startsWith('boss_')){
  const i=['bolt','fire','wave','dive','mist','maul'].indexOf(recipe)
  if(name.includes('_warn_')){
   const f=[2500,450,166,1800,3700,242][i]
   wind(0,.7,f,320+i*184,1,.11)
   if(i===0||i===4)scatter(.025,.39,f*.56,21,.56)
   if(i===2||i===5)march(0,2,.17)
   sweep(0,.63,f*.42,112+i*42,.55,.14,false,2.5)
  }else [()=>{crack(0);blast(.038);hit(.19,91);wind(.1,1.15,502,76)},()=>{fire(0);fire(.22)},()=>{blast(0);voids(.08,284);blast(.39)},()=>{slash(0);wind(.024,.53,3600,190);shield(.134)},()=>{wind(0,1.12,4800,610);scatter(.09,.77,602,42,.43);voids(.12,163)},()=>{hit(0,88);crack(.028);ring(.036,255,.67,.37);blast(.1)}][i]()
 }else shapes[recipe]()
 for(let j=x.length-1;j>2600;j--)x[j]+=.12*x[j-694]+.073*x[j-1317]+.045*x[j-2533]
 const peak=x.reduce((m,v)=>Math.max(m,Math.abs(v)),0)
 const n=Math.min(x.length,480+x.findLastIndex(v=>Math.abs(v)>peak*.001))
 const energy=Math.sqrt(x.reduce((m,v)=>m+v*v,0)/n)
 const gain=withCall?Math.min(.51/peak,.074/energy):Math.min(.81/peak,.119/energy)
 const b=Buffer.alloc(44+n*2)
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16)
 b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28)
 b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(n*2,40)
 for(let i=0;i<n;i++)b.writeInt16LE(Math.round(x[i]*gain*32767*Math.min(1,(n-i)/160)),44+i*2)
 fs.writeFileSync(path.join(out,name+'.wav'),b)
}
for(const [prefix,ids] of Object.entries({
 spell:'bind command blast dart chill flame flood wrath light fury heal will dread sap curse wither banish fail resist',
 deed:'move charge combat shoot march strike defence strength challenge resolve accuracy channel',
 art:'bash brace sweep smash flurry slip pin charge hurl blast cheer leap barge rend'
}))for(const id of ids.split(' '))render(prefix+'_'+id,prefix==='art'?({charge:'rush',blast:'shock'}[id]||id):id)
for(const id of Object.keys(acts))render('hero_'+id)
for(const id of ['bolt','fire','wave','dive','mist','maul'])for(const phase of ['warn','hit'])render('boss_'+phase+'_'+id,id)
