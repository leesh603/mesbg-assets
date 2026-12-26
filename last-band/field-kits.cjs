// Explicit kit decisions take precedence over the legacy role (which includes
// mounted heroes, birds, and unarmed monsters). These tags only drive sound, effects and locomotion timing.
const kits={}
function assign(kit,ids){
  for(const id of ids.split(' ')){
    if(kits[id])throw Error('Conflicting kits for '+id)
    kits[id]=kit
  }
}
assign('wolf','warg warg_alpha wild_warg wild_warg_alpha huan sauron_wolf carcharoth draugluin werewolf war_hound')
assign('oak','ent quickbeam leaflock beechbone huorn')
assign('bat','thuringwethil bat_swarm gulavhar')
assign('eagle','crebain_swarm')
assign('spider','shelob ungoliant mirkwood_spider spider_queen')
assign('dragon','smaug scatha ancalagon glaurung cave_drake')
assign('wyvern','witchking_fellbeast nazgul_fellbeast fellbeast')
assign('firelord','balrog gothmog_balrog')
assign('water','watcher_in_the_water')
assign('bear','beorn_bear')
assign('camel','camel_rider mahud_camel_raider')
assign('mammoth','mumakil great_beast_gorgoroth')
assign('goat','goat_rider')
assign('boar','dain_boar')
assign('cart','khandish_chariot')
assign('hare','rhosgobel_rabbit')
assign('troll','isengard_troll olog_hai buhrdur')
assign('giant','stone_giant half_troll stone_troll hill_troll mountain_troll goblin_king troll_shaman')
assign('mace','morgoth melkor sauron gothmog azog azog_foot bolg numenorean_marshal dungeon_keeper')
assign('ranger','aragorn arathorn ranger_north mablung beren madril barahir huor')
assign('ranger2','bill_ferny ruffian grima angbor turin')
assign('prince','aragorn_blackgate arpharazon elendil isildur mt_captain earnur dol_amroth_knight_foot arvedui')
assign('shieldLord','boromir')
assign('captain','irolas beregond cirion hurin hirluin dervorin ingold derufin anarion')
assign('dwarf','gimli thorin dwarf_guardian dwarf_axeshield dain balin durin_vi dwalin gloin')
assign('axe','lossarnach_axeman forlong rohan_helmingas hera frealaf helm_hammerhand')
assign('elf','elrond arwen eol thingol feanor elrohir elladan erestor gildor cirdan luthien melian')
assign('lady','eowyn galadriel goldberry')
assign('king','golden_king eomer_foot erkenbrand elfhelm hama deorwine')
assign('small','pippin_citadel')
assign('forestBow','legolas elf_bow silvan_archer galadhrim_elite_bow mirkwood_ranger beleg')
assign('hood','ithilien_ranger faramir blackroot_archer damrod duinhir anborn arnor_ranger')
assign('spear','mt_spear mt_fountain_guard mt_spearshield citadel_guard dol_amroth_man_at_arms numenorean_spearman')
assign('greenSpear','rohan_spear rohan_royal_guard dunhere rohan_yeoman guthlaf haleth')
assign('footpike','osgiliath_spearshield pelennor_militia')
assign('knight','gondor_knight dol_amroth_knight imrahil_mounted aragorn_blackgate_mounted arnor_knight numenorean_knight')
assign('highKing','theoden')
assign('grey','gandalf radagast alatar pallando')
assign('marshal','eomer dunhere_mounted eorl_the_young_mounted')
assign('rider','eomund rohan_redshield rohan_royal_guard_mounted sons_of_eorl')
assign('steed','eowyn_mounted')
assign('scoutHorse','aragorn_mounted faramir_mounted arathorn_mounted turin_mounted boromir_mounted')
assign('whiteHorse','gandalf_mounted gandalf_white_mounted')
assign('chief','shagrat grishnakh gorbag guritz orc_sergeant')
assign('brute','uruk_berserker2 mauhur orc_twohanded')
assign('uruk','morannon_swordshield black_numenorean uruk_swordshield2 uruk_captain black_guard castellan')
assign('orcBow','uruk_scout_archer orc_elite_tracker lurtz hunter_orc narzug')
assign('orcSpear','orc_spearman morannon_orc orc_spear2')
assign('orcPike','uruk_pike targsh goblin_spear')
assign('cross','vrasku uruk_crossbow')
assign('wraith','necromancer barrow_wight king_of_the_dead forsaken')
assign('goblin','gollum snaga morgul_rat')
assign('sunSpear','haradrim_spearman haradrim_spear mahud_chieftain suladan knight_of_umbar far_harad_chieftain mahud_raider serpent_guard abrakhan_guard')
assign('south','harad_chieftain hasharin watcher_karna corsair_umbra dalamyr')
function kit(id,u){
  if(kits[id])return kits[id]
  const f=u.faction,w=u.weapon,evil=u.side==='evil'
  const dwarf=['dwarf','iron_hills'].includes(f)
  const elven=['elf','rivendell','lothlorien','doriath','mirkwood'].includes(f)
  const orc=['mordor','gundabad','moria','isengard','angband'].includes(f)
  if(f==='eagle')return 'eagle'
  if(u.traits.includes('mounted')||u.role==='cavalry'){
    if(/warg|sharku|bolg_mounted|guritz_mounted/.test(id))return 'wargRider'
    if(w==='bow')return 'horseBow'
    if(['angmar','mordor','dol_guldur','dead'].includes(f))return 'blackHorse'
    if(f==='rohan')return w==='spear'?'marshal':'rider'
    if(elven)return ['spear','lance'].includes(w)?'knight':'steed'
    if(['lance','spear','banner'].includes(w))return 'lancer'
    return f==='gondor'?'knight':'rider'
  }
  if(f==='angmar'&&id!=='muzgur')return 'wraith'
  if(w==='banner')return 'standard'
  if(w==='crossbow')return 'cross'
  if(w==='bow'||w==='blowpipe')return elven?'longbow':orc?'orcBow':f==='gondor'?'bow':f==='rohan'?'hood':'woods'
  if(w==='staff'||/shaman|scribe/.test(id))return 'mage'
  if(f==='shire')return 'small'
  if(dwarf)return ['twohanded','mattock','hammer','club','axe'].includes(w)?'hill':'dwarf'
  if(['spear','spear_shield','pike','glaive'].includes(w))return orc?'orcPike':elven||['gondor','dead'].includes(f)?'spear':'footpike'
  if(orc)return f==='moria'?'goblin':w==='sword_shield'||f==='isengard'?'uruk':'orc'
  if(['axe','twohanded','club','hammer'].includes(w)&&!elven)return 'axe'
  if(f==='rohan')return 'round'
  if(elven)return w==='sword_shield'?'captain':w==='dagger'?'gold':'elf'
  if(['harad','umbar'].includes(f))return 'south'
  if(evil)return f==='dunland'?'ranger2':'mace'
  if(w==='sword_shield'||f==='gondor')return 'shield'
  return u.hero?'ranger':'shield'
}
module.exports={kit,kits}
