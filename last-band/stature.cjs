// Art direction, in pixels at the Glorfindel 75/96 scale. Not a game stat.
// Explicit silhouettes take precedence over equipment (e.g. a tall standard).
const silhouettes={
  aragorn:79,aragorn_blackgate:80,aragorn_mounted:99,boromir:76,boromir_mounted:97,
  faramir:74,legolas:73,elrond:78,arwen:71,galadriel:80,thingol:85,maedhros:83,
  elendil:84,isildur:79,beregond:69,mt_spear:72,mt_captain:77,ithilien_ranger:68,
  theoden:95,eomer:103,eomer_foot:79,eowyn:68,eowyn_mounted:91,helm_hammerhand:82,
  rohan_archer:67,rohan_royal_guard:76,rohan_spear:70,
  gimli:58,thorin:63,dwalin:65,balin:56,dain:62,dwarf_ranger:57,kili:59,
  frodo:47,sam:45,merry:52,pippin:50,bilbo:46,gollum:44,pippin_citadel:51,
  gandalf:78,gandalf_white:82,radagast:70,beorn:86,beorn_bear:90,
  witchking_foot:85,witchking_fellbeast:102,nazgul_fellbeast:94,fellbeast:88,
  orc_spearman:67,orc_bow:61,orc_tracker:59,orc_swordshield:66,morannon_orc:72,
  uruk_captain:81,uruk_pike:76,uruk_crossbow:72,lurtz:80,goblin_spear:57,
  goblin_bow:54,azog:86,azog_foot:86,bolg:83,sauron:95,morgoth:105,melkor:105,
  half_troll:77,goblin_king:83,hill_troll:94,stone_giant:109,mountain_troll:104,
  warg:54,warg_alpha:63,war_hound:44,huan:72,carcharoth:78,
  shelob:67,ungoliant:91,mirkwood_spider:47,spider_queen:63,crebain_swarm:48,
  cave_drake:77,smaug:101,ancalagon:109,balrog:106,mumakil:108,
  bat_swarm:45,gulavhar:84,thorondor:99
}
const riders=new Set(['rider','knight','highKing','horseBow','wargRider','marshal','blackHorse','whiteHorse','steed','scoutHorse','lancer','goat','boar','camel','cart'])
module.exports=function stature(id,u,kit,base){
  if(id in silhouettes)return silhouettes[id]
  const delta=(u.slot*3)%5-2
  if(kit==='standard'||riders.has(kit))return base+delta+(u.hero?1:-1)
  if(u.faction==='shire'||kit==='small')return 48+delta
  if(kit==='dwarf'||kit==='hill'||['dwarf','iron_hills','erebor'].includes(u.faction))return 58+delta+(u.hero?3:0)
  if(kit==='goblin'||id.startsWith('goblin_'))return 55+delta+(u.hero?4:0)
  if(['orc','orcSpear','orcBow'].includes(kit))return 65+delta+(u.hero?4:0)
  if(kit==='wraith')return 78+delta
  if(kit==='mace'&&u.mm<40)return 76+delta+(u.hero?3:0)
  if(['elf','rivendell','lothlorien','mirkwood','doriath'].includes(u.faction))return 74+delta+(u.hero?2:0)
  return Math.min(109,base+delta+(u.hero?1:-1))
}

// Height controls the painted body. Scale is applied only in the world,
// where a beast can extend beyond one atlas cell. Bases remain rules data.
const defaults={
  troll:99,giant:96,mage:80,grey:77,uruk:76,brute:79,chief:78,axe:76,
  knight:97,highKing:98,marshal:101,lancer:99,rider:96,horseBow:94,standard:100,
  blackHorse:97,whiteHorse:97,steed:98,scoutHorse:95,wargRider:85,
  wolf:56,eagle:78,spider:58,oak:100,dragon:88,firelord:102,mammoth:98,
  wyvern:84,bear:78,bat:68,water:77,camel:100,goat:90,boar:88,cart:87,hare:68
}
const tall={
  guthlaf:94,halbarad:98,dwarf_banner:82,mt_fountain_guard:84,citadel_guard:82,mt_spearshield:78,
  guthlaf_mounted:109,gamling_mounted:110,halbarad_mounted:109,rohan_banner:103,
  arnor_knight:97,khandish_chariot:83,thranduil_mounted:106,golden_king:79,
  troll_shaman:101,werewolf:83,watcher_in_the_water:71,huorn:92,
  draugluin:70,sauron_wolf:75,scatha:88,stone_troll:101,buhrdur:102,
  great_beast_gorgoroth:95,mumakil:102,quickbeam:97,ent:104,leaflock:103,
  beechbone:101,landroval:85,meneldor:80,gwaihir:88,thuringwethil:78,
  gothmog_balrog:102,glaurung:78,ancalagon:99,smaug:100,
  rhosgobel_rabbit:56,witchking_fellbeast:90,nazgul_fellbeast:87,fellbeast:84
}
const scale={
  thranduil_mounted:1.1, // Leave room for the elk antlers without shrinking the rider.
  // Match mounted body height despite the banners occupying the top of each tile.
  guthlaf_mounted:1.13,gamling_mounted:1.19,rohan_banner:1.07,guthlaf:1.08,uruk_banner:1.16,
  balrog:2.26,gothmog_balrog:2.06,mumakil:2.59,great_beast_gorgoroth:2.1,
  smaug:2.64,ancalagon:3,glaurung:2.46,scatha:2.16,cave_drake:1.83,
  stone_giant:2.21,war_troll:1.69,cave_troll:1.57,hill_troll:1.42,stone_troll:1.6,
  goblin_king:1.5,buhrdur:1.62,mountain_troll:1.76,olog_hai:1.73,troll_shaman:1.47,
  isengard_troll:1.6,half_troll:1.28,ent:1.95,quickbeam:1.72,leaflock:1.79,
  beechbone:1.85,huorn:1.69,beorn_bear:1.5,shelob:1.63,ungoliant:1.92,
  spider_queen:1.41,carcharoth:1.42,draugluin:1.38,sauron_wolf:1.44,huan:1.3,
  witchking_fellbeast:2.68,nazgul_fellbeast:2.35,fellbeast:2.14,gulavhar:1.76,
  great_eagle:1.95,gwaihir:2.15,landroval:2.02,meneldor:1.82,thorondor:2.5,
  watcher_in_the_water:2.09,morgoth:1.36,melkor:1.49,sauron:1.16,khandish_chariot:1.21
,
  warg:1.12,wild_warg:1.09,wild_warg_alpha:1.24,mirkwood_spider:1.17,bat_swarm:1.14,crebain_swarm:1.15,thuringwethil:1.23
}
// Heights compared side by side on 27 December: these stood out from their own people.
Object.assign(scale,{duinhir:1.08,eomer:0.96,eomer_foot:0.95,helm_hammerhand:0.95,orc_bow:1.06,werewolf:1.15,guritz:0.94,uruk_sapper:1.12,warg_alpha:1.3,ruffian:1.08,golfimbul:0.9,half_troll:1.1,witchking_fellbeast:2.55,nazgul_fellbeast:2.61,fellbeast:2.4,carcharoth:1.7,draugluin:1.5,malbeth:0.94,easterling_warlord:0.84,narzug:1.1})
// 28 December: the great powers tower over trolls. Morgoth stood lower than a cave troll.
Object.assign(scale,{morgoth:2.45,melkor:2.25,sauron:1.6,goblin_king:1.6,ungoliant:2.4,shelob:2.0,spider_queen:1.55,carcharoth:2.1,huan:1.55,draugluin:1.7,sauron_wolf:1.65,werewolf:1.25,glaurung:2.85,gothmog_balrog:2.4})
Object.assign(scale,{warg:1.31,wild_warg:1.29,wild_warg_alpha:1.39,warg_alpha:1.46,mirkwood_spider:1.4,cave_drake:2.09,huorn:1.89,scatha:2.42,ghan_buri_ghan:0.92,hurin_thalion:1.1,elendur:1.03,dunlending_warrior:1.07,beorn:1.08,radagast:1.07,rumil:0.92,orophin:0.95,thingol:1.08,necromancer:1.18,arvedui:0.93,azog_foot:1.08,halbarad_mounted:1.15,guthlaf_mounted:1.27,gamling_mounted:1.26,camel_rider:1.16,mahud_camel_raider:1.05,tuor_mounted:1.08,undying_mounted:1.06,khandish_horseman:1.05,thrydan_mounted:0.94,warg_rider_bow:1.07,hera_mounted:1.05})
Object.assign(scale,{uruk_berserker2:1.1,witchking_mounted_sheet:1.07})
Object.assign(scale,{azog:1.34,azog_warg_rider:1.37,azog_foot:1.3,bolg:1.14,bolg_mounted:1.24})
// Remeasure the full painted height where the weapon is carried upright.
// Otherwise the spear tip silently takes height away from the rider.
const raisedWeapons={
  mt_spearshield:91,citadel_guard:94,morannon_orc:84,black_guard:87,rohan_royal_guard:88,
  haleth:86,vault_warden:79,celeborn:88,dead_soldier:88,mahud_chieftain:85,
  dol_amroth_knight:110,gondor_knight:110,sons_of_eorl:108,arnor_knight:109,
  eorl_the_young:110,rohan_redshield:108,eorl_the_young_mounted:110,dunhere_mounted:110,
  black_numenorean_mounted:107,morgul_knight:104,easterling_kataphrakt:108,
  haradrim_raider:106,sharku:107,gundabad_warg_rider:103,goat_rider:106,mahud_camel_raider:111
}
module.exports.height=(id,unit,k)=>raisedWeapons[id]||tall[id]||module.exports(id,unit,k,defaults[k]||73)
module.exports.scale=id=>scale[id]||1

// Match the helmet, shoulders and hand of the dismounted miniature.
// The spear, standard and horse do not measure the rider.
Object.assign(scale,{
  dol_amroth_knight:1.17,imrahil_mounted:1.12,gondor_knight:1.06,arnor_knight:1.12,
  rohan_royal_guard_mounted:1.06,rohan_redshield:1.08,rohan_outrider:1.02,
  elf_knight:1.16,elven_lancer:1.08,galadhrim_knight:1.08,black_numenorean_mounted:1.14,
  morgul_knight:1.14,gundabad_warg_rider:1.18,easterling_kataphrakt:1.08,
  numenorean_knight:1.07,dunlending_horseman:1.15,haradrim_raider:1.05,
  thrydan_mounted:1.09,boromir_mounted:1.07,gandalf_mounted:1.1,elrond_mounted:1.1,
  turgon_mounted:1.05,fingon_mounted:1.08,ecthelion_mounted:1.08,
  hurin_thalion_mounted:1.07,witchking_mounted:1.07,dwimmerlaik_mounted:1.08,
  elendil_mounted:1.08,turin_mounted:1.08,azog_warg_rider:1.05,dark_marshal_mounted:1.1,
  isildur_mounted:1.14,theoden:1.06,eomer:1.04,deorwine_mounted:1.07,
  arvedui_mounted:1.06,arathorn_mounted:1.08,anarion_mounted:1.09,
  easterling_mounted_archer:1.06,camel_rider:1.21,aragorn_mounted:1.07,maedhros_mounted:1.06,
  thranduil_mounted:1.15,harding_mounted:1.07,grimbold_mounted:1.07,sons_of_eorl:1.06,
  theodred:1.06,eorl_the_young:1.08,eorl_the_young_mounted:1.07,eomund:1.05,
  sharku:1.06,khandish_chieftain:0.94,witchking_mounted_sheet:1.15
})
