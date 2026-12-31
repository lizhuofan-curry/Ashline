extends RefCounted

# State at a depot is the checkpoint. A running leg never changes that state.
const Sim=preload("res://src/train/sim.gd")
const YARDS=["北港货场","冰湖中继站","山口机务段","赤风终点站"]
const PRICES=[4,6,8,9]
var state={}
var failure=""

func summary():
 if not done():return ""
 var lines=["《灰烬桥》北境三站联运 · %d 分"%value()]
 if bulletin():lines.append("灾难调度 %02d"%bulletin())
 for h in state.history:
  lines.append("%s  %s  %.2f 秒  交付 %d 块  跳闸 %d 次"%[Sim.ROUTES[h.m][0],Sim.MEDALS[h.medal],h.ticks/20.0,h.goal,h.trips])
  if bulletin():lines[-1]+=(" · 绕行" if h.bypass else " · 主线")+(" · 救援" if h.rescued else "")
 lines.append("编组 %s · 余料 %d 块 · 结余 %d 点"%[state.design,state.steel,state.money])
 return "\n".join(lines)

func begin(design,risk=0):
 if typeof(risk)!=TYPE_INT or risk<0 or risk>Sim.Incident.TOTAL:return false
 if not Sim.valid_design(design):return false
 state={"risk":risk,"format":5,"design":design,"stage":0,"money":24,"steel":0,"parts":0,
  "wear":0,"cargo":0,"reserve":0,"tail":true,"express":false,"history":[]}
 return true

func bulletin():
 return state.get("risk",0)
func available():
 return not state.is_empty()
func done():
 return available() and state.stage==3
func goal():
 return Sim.ROUTES[state.stage][7]+(3 if state.express else 0)
func value():
 return state.money+state.steel*PRICES[state.stage]+state.parts*5+(15 if state.tail else 0)-state.wear*8
func supply():
 return state.tail or state.design[0]!="0"
func can_leave():
 return available() and not done() and (state.tail or state.design[0]!="1")
func missing():
 return Sim.CAR[int(state.design[0])]
func cost_restore():
 return [24,32,28][int(state.design[0])]
func repair_spares():
 return 1 if state.parts>0 else 0
func can(id):
 if not available() or done():return false
 match id:
  "pack":return state.steel>0 and state.cargo<4
  "unpack":return state.cargo>0
  "sell":return state.steel>0
  "part":return state.money>=12 and state.parts<4
  "repair":return state.wear>0 and (state.parts>=1 or state.steel>=2)
  "restore":return not state.tail and (state.money>=cost_restore() or state.design[0]!="0")
  "charge":return state.money>=8 and state.reserve<3
  "express":return true
 return false
func purchase(id):
 if not can(id):return false
 match id:
  "pack":
   state.steel-=1
   state.cargo+=1
  "unpack":
   state.steel+=1
   state.cargo-=1
  "sell":
   state.steel-=1
   state.money+=PRICES[state.stage]
  "part":
   state.money-=12
   state.parts+=1
  "repair":
   if repair_spares():state.parts-=1
   else:state.steel-=2
   state.wear-=1
  "restore":
   state.money-=cost_restore()
   state.tail=true
  "charge":
   state.money-=8
   state.reserve+=1
  "express":state.express=not state.express
 return true
func train():
 if not can_leave():return null
 var sim=Sim.new(state.stage)
 sim.setup(state.design)
 if bulletin():sim.enable_risk(bulletin())
 sim.route=sim.route.duplicate(true)
 sim.route[7]=goal()
 sim.route[8]+=state.reserve
 sim.wear=state.wear
 sim.work=600.0*state.cargo
 if state.stage>0:
  # Station heat exchanger, 32 seconds of simulated layover in a 12°C bay.
  # 105 kJ/K thermal capacity, effective conductance 1.2 kW/K.
  sim.temp=12.0+(state.history[-1].arrival_temp-12.0)*exp(-1.2*32.0/105.0)
  sim.peak=sim.temp
 if not state.tail:
  sim.lost=true
  sim.started_short=true
 return sim
func settle(sim):
 if not can_leave() or sim.reason!="抵达" or sim.m!=state.stage or sim.design!=state.design:return false
 if (sim.incident.bulletin if sim.incident else 0)!=bulletin():return false
 if sim.plates()<goal() or sim.route[7]!=goal():return false
 var extra=sim.plates()-goal()
 var lost=state.tail and sim.lost
 var new_damage=1+mini(2,sim.trips)+(1 if sim.peak>=95 else 0)
 var credits=22+(18 if state.express else 0)+(6 if not sim.lost else 0)
 var rescued=sim.incident!=null and sim.incident.support
 if rescued:credits+=12
 var record={"m":sim.m,"ticks":sim.t,"produced":sim.plates()-state.cargo+int(rescued),"goal":goal(),"bonus":extra,
  "payment":credits,"peak":sim.peak,"arrival_temp":sim.temp,"lost":lost,
  "wear":mini(3-state.wear,new_damage),"trips":sim.trips,"express":state.express,
  "balance":state.money+credits,"medal":sim.medal()}
 if bulletin():
  record["rescued"]=rescued
  record["bypass"]=sim.incident.bypass
 state.money+=credits
 state.wear+=record.wear
 state.steel+=extra
 state.tail=not sim.lost
 if not supply():state.parts=0
 elif state.stage==0:state.parts=mini(4,state.parts+1)
 state.history.append(record)
 state.stage+=1
 state.cargo=0
 state.reserve=0
 state.express=false
 return true

# Save to a sibling first, rotate only after a readable file has been written.
func valid(data):
 if typeof(data)!=TYPE_DICTIONARY or data.get("format")!=5:return false
 if typeof(data.get("risk",0))!=TYPE_INT or data.get("risk",0)<0 or data.get("risk",0)>Sim.Incident.TOTAL:return false
 if not Sim.valid_design(data.get("design")):return false
 for k in ["money","steel","cargo","stage","wear","parts","reserve"]:
  if typeof(data.get(k))!=TYPE_INT:return false
 for k in ["tail","express"]:
  if typeof(data.get(k))!=TYPE_BOOL:return false
 if data.cargo<0 or data.cargo>4:return false
 if data.stage<0 or data.stage>3 or data.wear<0 or data.wear>3 or data.reserve<0 or data.reserve>3:return false
 if data.money < -100 or data.money>10000 or data.steel<0 or data.steel>300 or data.parts<0 or data.parts>4:return false
 if typeof(data.get("history"))!=TYPE_ARRAY or data.history.size()!=data.stage:return false
 for i in range(data.stage):
  var h=data.history[i]
  if typeof(h)!=TYPE_DICTIONARY or h.get("m",-1)!=i:return false
  for k in ["ticks","produced","goal","bonus","payment","wear","trips","balance","medal"]:
   if typeof(h.get(k))!=TYPE_INT:return false
  if h.medal<1 or h.medal>3 or h.ticks<=0 or h.ticks>(Sim.ROUTES[i][6]+(Sim.Incident.GRACE[i] if data.get("risk",0) else 0))*20:return false
  if h.produced<0 or h.bonus<0 or h.trips<0 or h.wear<0 or h.wear>3:return false
  if data.get("risk",0) and (typeof(h.get("rescued"))!=TYPE_BOOL or typeof(h.get("bypass"))!=TYPE_BOOL):return false
  for k in ["lost","express"]:
   if typeof(h.get(k))!=TYPE_BOOL:return false
  for k in ["arrival_temp","peak"]:
   if typeof(h.get(k)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(h[k]):return false
  if h.goal!=Sim.ROUTES[i][7]+(3 if h.express else 0):return false
  if h.peak>=105.0 or h.arrival_temp>h.peak or h.arrival_temp< -20.0:return false
 return true
func read_data(path):
 if not FileAccess.file_exists(path):return {}
 var file=FileAccess.open(path,FileAccess.READ)
 if not file or file.get_length()<8 or file.get_length()>65536:return {}
 var candidate=file.get_var(false)
 file.close()
 return candidate if valid(candidate) else {}
func restore(path):
 var loaded=read_data(path)
 failure=""
 if loaded.is_empty():
  loaded=read_data(path+".bak")
  if loaded.is_empty():
   if FileAccess.file_exists(path):failure="联运存档读取失败"
   return false
  failure="已从上一份站点备份恢复"
 state=loaded
 return true
func save(path):
 if not valid(state):return false
 var tmp=path+".pending"
 var parent=ProjectSettings.globalize_path(path.get_base_dir())
 if DirAccess.make_dir_recursive_absolute(parent)!=OK:return false
 var file=FileAccess.open(tmp,FileAccess.WRITE)
 if file==null:return false
 file.store_var(state,false)
 file.close()
 if read_data(tmp)!=state:return false
 var absolute=ProjectSettings.globalize_path(path)
 var backup=absolute+".bak"
 if not read_data(path).is_empty():
  if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup)!=OK:return false
  if DirAccess.rename_absolute(absolute,backup)!=OK:return false
 if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),absolute)!=OK:return false
 failure=""
 return true
