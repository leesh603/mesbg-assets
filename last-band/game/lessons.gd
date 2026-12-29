extends RefCounted
# The very first three victories open the game step by step: walking and striking, then weapon arts and defence,
# then heroic actions, spells and items. From the third on everything is there. Can be switched off in the settings.
const NEED = {"art":1,"guard":1,"hero":2,"magic":2,"item":2}
const KEY = ["art","","guard","magic","hero","item"] # by number of the action button
const NEWS = {1:"기술  ·  방어",2:"영웅  ·  마법  ·  소모품"}
var r

func step():
	if not r or not r.active or not r.state.get("lessons",true):
		return 3
	return mini(3,int(r.state.legacy.count.get("win",0)))

func open(what): return step()>=NEED.get(what,0)
func shown(i): return KEY[i]=="" or open(KEY[i])
func news(): return NEWS.get(step(),"")

# A button that has just been opened glows until it was pressed once.
func fresh(i): return KEY[i]!="" and step()<3 and NEED[KEY[i]]==step() and i not in r.job.get("tried",[])
func tried(i):
	if step()<3 and i not in r.job.get("tried",[]):
		r.job.tried = r.job.get("tried",[])+[i]
