extends "res://src/core/checkpoint.gd"
# Record the trip inputs and results. Trust, faction support and unlocked
# equipment are derived, so re-opening an arrival never grants rewards twice.
const Sim=preload("res://src/train/sim.gd")
const CHAPTERS=["最后一班车","冰湖急电","白塔合闸"]
const STOPS=["北港","冰湖","石脊","白塔港"]
const TITLES=["诊所的灯","炉火重燃","满线长明"]
const EPILOGUES=[
 ["苏禾在灯下放好最后一副担架。","沈桐提着手灯，守了一夜道岔。"],
 ["沈桐为复工的钢厂铆上第一枚钉。","诊所没电，苏禾提灯挨家出诊。"],
 ["电台里，沈桐第一次笑出了声。","天刚亮，工区的药车开进了冰湖。"]]
const RIGS=["标准车组","蓄电组","高效散热器","双联改装"]
const RIG_NOTES=["无额外负重","多 2.5 kWh，增重 7 吨","散热更快，增重 4 吨","电池与散热器同时装配，增重 11 吨"]
const DESIGNS=["012000","012200","012004","012204"]
const OPTIONS=[
 [["接走六名矿工",720,0],["运走发电机",4200,2]],
 [["接走四名伤员",480,0],["装上抢修轨料",6200,2]],
 [["给诊所通电",1000,0],["重启轧钢厂",4000,2],["两地同时合闸",5000,4]]]
var active=false
var path=""
var journal_origin=""
func fresh(lap=1,seen=[]):
 return {"version":25,"lap":lap,"seen":seen.duplicate(),"log":[],"pick":-1,"rig":0,"report":false}
func open(file):
 path=file
 active=true
 journal_origin=""
 message=""
 a=read_file(file)
 if a.is_empty():
  a=read_file(file+".bak")
  if not a.is_empty():message="已从上一次停站备份恢复"
  elif FileAccess.file_exists(file) or FileAccess.file_exists(file+".bak"):
   message="无法读取战役存档。可返回主页，或确认另开一局。"
   return false
  else:a=fresh()
 return true
func step():
 return a.log.size()
func screen():
 if a.is_empty():return "story_damaged"
 if step()==3:return "story_end"
 if a.report:return "story_report"
 return "story_ready" if a.pick>=0 else "story_call"
func slots(d):
 return 4 if d.lap>1 else mini(3,d.log.size()+1)
func target(i,pick,lap):
 return Sim.ROUTES[i][7]+OPTIONS[i][pick][2]+(2 if lap>1 else 0)
func reputation(d):
 var rep=[0,0]
 for i in range(d.log.size()):
  var row=d.log[i]
  if row.pick==2:rep=[rep[0]+1,rep[1]+1]
  else:
   rep[row.pick]+=1
   if row.plates>=target(i,row.pick,d.lap)+2:rep[1-row.pick]+=1
 return rep
func shared(d):
 return reputation(d).min()>=1
func trust(d):
 var bonds=[0,0]
 for i in range(d.log.size()):
  var row=d.log[i]
  if row.peak<9500:bonds[0]+=1
  if row.plates>=target(i,row.pick,d.lap)+2:bonds[1]+=1
 return bonds
func passengers():
 var n=0
 for i in range(mini(2,step())):
  if a.log[i].pick==0:n+=6 if i==0 else 4
 return n
func count():
 return 3 if step()==2 and shared(a) else 2
func current():
 return OPTIONS[step()][a.pick]
func configure(i,pick,rig,bonds,lap):
 var s=Sim.new(i)
 s.setup(DESIGNS[rig])
 s.route=s.route.duplicate(true)
 # The work train is dispatched early to clear the long 31 per mille grade.
 if i==1:s.route[6]+=7
 s.route[6]+=3*bonds[0]
 s.route[7]=target(i,pick,lap)
 s.route[8]+=.8*bonds[1]
 # The cargo is unloaded at the next stop. On subsequent runs two extra
 # plates are required at every station, even with both upgrades fitted.
 s.habitat_kg=float(OPTIONS[i][pick][1])
 return s
func train():
 if screen()!="story_ready":return null
 return configure(step(),a.pick,a.rig,trust(a),a.lap)
func complete(s):
 if screen()!="story_ready" or s.lost or s.reason!="抵达" or s.t<=0:return false
 var ref=train()
 if s.m!=ref.m or s.variant!=0 or s.design!=ref.design or s.route!=ref.route or s.mass()!=ref.mass() or s.incident!=null:return false
 if s.plates()<ref.route[7] or s.x<ref.route[5]:return false
 a.log.append({"pick":a.pick,"rig":a.rig,"ticks":s.t,"plates":s.plates(),"peak":floori(s.peak*100.)})
 if step()==3 and a.pick not in a.seen:a.seen.append(a.pick)
 a.pick=-1
 a.report=step()<3
 return true
func change(op,s=null):
 match op:
  "new":
   if screen()!="story_damaged":return false
   a=fresh()
  "again":
   if screen()!="story_end":return false
   a=fresh(a.lap+1,a.seen)
  "arrive":return complete(s)
  "next":
   if screen()!="story_report":return false
   a.report=false
  "revise":
   if screen()!="story_ready":return false
   a.pick=-1
  "rig":
   if screen()!="story_ready" or slots(a)==1:return false
   a.rig=(a.rig+1)%slots(a)
  "pick0","pick1","pick2":
   if screen()!="story_call" or int(op[-1])>=count():return false
   a.pick=int(op[-1])
  _:return false
 return true
func commit(op,s=null):
 var old=a.duplicate(true)
 if not change(op,s):return false
 if save(path):
  message=""
  return true
 a=old
 message="保存失败，检查磁盘空间后重试"
 return false
func valid(d):
 if typeof(d)!=TYPE_DICTIONARY or d.get("version")!=25:return false
 for key in ["lap","pick","rig"]:
  if typeof(d.get(key))!=TYPE_INT:return false
 if d.lap<1 or d.lap>999999 or typeof(d.get("report"))!=TYPE_BOOL:return false
 if typeof(d.get("log"))!=TYPE_ARRAY or d.log.size()>3 or typeof(d.get("seen"))!=TYPE_ARRAY or d.seen.size()>3:return false
 if d.rig<0 or d.rig>=slots(d) or d.pick< -1 or d.pick>2:return false
 if d.report and (d.log.size() not in [1,2] or d.pick!=-1):return false
 if d.log.size()==3 and d.pick!=-1:return false
 for ending in d.seen:
  if typeof(ending)!=TYPE_INT or ending<0 or ending>2 or d.seen.count(ending)!=1:return false
 if d.lap>1 and d.seen.is_empty():return false
 if d.seen.size()>d.lap-1+int(d.log.size()==3):return false
 var before=fresh(d.lap)
 for i in range(d.log.size()):
  var row=d.log[i]
  if typeof(row)!=TYPE_DICTIONARY:return false
  for key in ["pick","rig","plates","peak","ticks"]:
   if typeof(row.get(key))!=TYPE_INT:return false
  if row.rig<0 or row.rig>=slots(before) or row.pick<0 or row.pick>2:return false
  if row.pick==2 and (i!=2 or not shared(before)):return false
  var ref=configure(i,row.pick,row.rig,trust(before),d.lap)
  if row.plates<ref.route[7] or row.plates>100 or row.peak<0 or row.peak>10500 or row.ticks<1 or row.ticks>ref.route[6]*20:return false
  before.log.append(row)
 if d.log.size()==3 and d.log[2].pick not in d.seen:return false
 if d.pick==2 and (d.log.size()!=2 or not shared(d)):return false
 return true
func summary():
 var lines=["《灰烬桥》白塔来电 · 第 %d 周目"%a.lap]
 for i in range(step()):
  var row=a.log[i]
  lines.append("%s · %s · %d 块 · %.2f 秒"%[STOPS[i+1],OPTIONS[i][row.pick][0],row.plates,row.ticks/20.])
 if step()==3:lines.append("结局 · "+TITLES[a.log[2].pick]+"    已收集 %d/3"%a.seen.size())
 return "\n".join(lines)
