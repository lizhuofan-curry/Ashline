extends RefCounted
const Sim=preload("res://src/train/sim.gd")
const ROUTE=[0,1,2,1,0,2]
const STOPS=["北港","冰湖","石脊","灰井","雾岭","残桥","晨星港"]
const NAMES=["林岚","周野","沈桐","苏禾","程川"]
const JOBS=["领队","司机","机械师","医生","工程师"]
const SKILLS=["组织补给，消耗 1 份口粮","每段时限增加 4 秒","每段额外回收 1 零件","全员每段少损失 6 健康","电池容量增加 1.5 kWh"]
const ROOMS=["医疗室","温室","宿舍","武器库"]
const INFO=["每段减伤 8，可治疗","每段收获 3 口粮","床位从 3 增至 5","击退敌车，保住物资"]
const TONS=[3,5,2,6]
const EVENTS=["废弃站台","雪中来客","黑旗列车","失温的哨所","地下油库"]
const FLAVOR=["候车室里还亮着一盏灯。月台正在下沉，只来得及搬走一车物资。","一队流浪者推着雪橇靠近货场。他们带着一封写给晨星港的信。","黑旗机车封住道岔。对方的探照灯扫过补给厢，要求交出过路费。","信号员烧尽了最后一把木椅。没有人替他们接班，附近还有一列车没到。","泵房深处传来柴油机的回声。罐体已经开裂，搬运油桶会有危险。"]
var a={}
var message=""
func begin(id,winter=false):
 if id<1 or id>12:return false
 var rng=RandomNumberGenerator.new()
 rng.seed=8700+id
 var events=[0,1,2,3,4]
 for i in range(4,0,-1):
  var k=rng.randi_range(0,i)
  var temp=events[i]
  events[i]=events[k]
  events[k]=temp
 a={"version":8,"winter":winter,"id":id,"step":0,"food":10,"fuel":8,"parts":6,"hp":[100,-1,-1,-1,-1],
 "rooms":[],"events":events,"pending":false,"help":0,"boost":false,"journal":[],"end":"","report":"北港发车。每段消耗 2 燃料，每人 1 口粮。"}
 if winter:
  a.food=6
  a.fuel=7
  a.report="严冬发车。每段用 3 燃料，无保底零件。建议多制钢板。"
 message=""
 return true
func living():
 var n=0
 for hp in a.hp:
  if hp>0:n+=1
 return n
func beds():
 return 5 if 2 in a.rooms else 3
func mass_t():
 var total=0
 for r in a.rooms:total+=TONS[r]
 return total
func fuel_cost():
 return 2+int(a.winter)+int(a.boost)
func reserve():
 return ceili(maxi(0,2+int(a.winter)-a.fuel)/2.0)
func salvage():
 return a.rooms.size()-int(2 in a.rooms and living()>3)
func shortage():
 return maxi(0,living()-a.food-(3 if 1 in a.rooms else 0))
func damage():
 return maxi(0,(16 if a.winter else 10)-(6 if a.hp[3]>0 else 0)-(8 if 0 in a.rooms else 0))+(35 if shortage()>0 else 0)
func at_camp():
 return not a.is_empty() and a.end=="" and not a.pending
func can_leave():
 return at_camp() and a.fuel>=fuel_cost()
func train():
 if not at_camp():return null
 var m=ROUTE[a.step]
 var s=Sim.new(m)
 if a.step>=3:s.enable_risk(a.id)
 s.route=s.route.duplicate(true)
 if a.hp[1]>0:s.route[6]+=4
 if a.hp[4]>0:s.route[8]+=1.5
 if a.boost:s.route[8]+=2
 s.habitat_kg=mass_t()*1000.0
 return s
func act(op):
 if not at_camp():return false
 if op in ["hire1","hire2","hire3","hire4"]:
  var i=int(op[-1])
  if a.hp[i]!=-1 or living()>=beds() or a.parts<2:return false
  a.hp[i]=100
  a.parts-=2
  message=NAMES[i]+"登车。"+SKILLS[i]+"。"
 elif op in ["room0","room1","room2","room3"]:
  var i=int(op[-1])
  if i in a.rooms:
   if i==2 and living()>3:return false
   a.rooms.erase(i)
   a.parts+=1
   message="拆除"+ROOMS[i]+"，回收 1 零件。"
  else:
   if a.rooms.size()>=2 or a.parts<3:return false
   a.parts-=3
   a.rooms.append(i)
   message="建成"+ROOMS[i]+"，车重增加 %d 吨。"%TONS[i]
 elif op=="food" or op=="fuel":
  if a.parts<1:return false
  a.parts-=1
  a[op]+=3 if op=="food" else 2
  message="补给已入库。"
 elif op=="heal":
  if not 0 in a.rooms or a.parts<1 or not a.hp.any(func(h):return h>0 and h<100):return false
  a.parts-=1
  health(30)
  message="医疗室为在世成员各恢复 30 点健康。"
 elif op=="boost":
  if not a.boost and a.fuel<3+int(a.winter):return false
  a.boost=not a.boost
  message="本段多用 1 燃料，额外供电 2 kWh。" if a.boost else "已恢复标准供电。"
 else:return false
 # Keep enough parts to buy the minimum fuel. No dead ends from shopping.
 return true
func transact(op):
 var old=a.duplicate(true)
 var previous=message
 if not act(op) or (a.parts<reserve() and not (op.begins_with("room") and a.rooms.size()<old.rooms.size())):
  a=old
  message=previous
  return false
 return true
func available(op):
 var old=a
 a=a.duplicate(true)
 var previous=message
 var ok=transact(op)
 a=old
 message=previous
 return ok
func health(amount):
 var lost=[]
 for i in range(5):
  if a.hp[i]>0:
   a.hp[i]=clampi(a.hp[i]+amount,0,100)
   if not a.hp[i]:lost.append(NAMES[i])
 return "   ·   失去 "+"、".join(lost) if lost else ""
func finish():
 if living()==0:a.end="无人应答"
 elif a.step==6:
  if a.help>=3 and living()>=3:a.end="北境灯塔"
  elif a.hp.has(0):a.end="空着的座位"
  else:a.end="归港之夜"
 elif not a.pending and a.parts+salvage()<reserve():a.end="最后的炉火"
func settle(s):
 if not can_leave() or s.m!=ROUTE[a.step] or not s.medal() or s.lost:return false
 var expected=train()
 if s.route!=expected.route or s.mass()!=expected.mass() or (s.incident.bulletin if s.incident else 0)!=(a.id if a.step>=3 else 0):return false
 var extra=s.plates()-s.route[7]
 var parts=int(not a.winter)+mini(2,extra>>1)+int(a.hp[2]>0)
 var aid=s.incident!=null and s.incident.support
 var hit=damage()+(8 if s.peak>=95 else 0)
 var hungry=shortage()>0
 a.food=maxi(0,a.food+(3 if 1 in a.rooms else 0)-living())
 a.parts+=parts
 a.fuel-=fuel_cost()
 a.boost=false
 if aid:a.help+=1
 a.report="%s  %.1f 秒  零件 +%d  健康 %+d"%[s.route[0],s.t/20.0,parts,-hit]
 if hungry:a.report+="  缺粮"
 if aid:a.report+="  救援 +1"
 a.report+=health(-hit)
 a.journal.append(a.report)
 a.step+=1
 a.pending=a.step<6 and living()>0
 finish()
 message=""
 return true
func choices():
 if not a.pending:return []
 var secure=3 in a.rooms
 # Text, food, fuel, parts, health, assistance.
 match a.events[a.step-1]:
  0:return [["搬走粮箱",6,0,0,0,0],["拆下发电机",0,2,2,-8,0]]
  1:return [["分给他们口粮",-3,0,1,0,1],["沿路采集",2,0,0,0,0]]
  2:return [["护卫队驱离" if secure else "强行突围",0,0,2 if secure else 0,0 if secure else -24,0],["交出零件",0,0,-2,0,0]]
  3:return [["提供燃料",0,-1,0,0,1],["留守一晚",0,0,0,-12,1],["连夜离开",0,0,0,0,0]]
  4:return [["回收燃料",0,4,0,-15,0],["修复公共油泵",0,2,-1,0,1],["取走工具",0,0,2,0,0]]
 return []
func allowed(c):
 return a.food+c[1]>=0 and a.fuel+c[2]>=0 and a.parts+c[3]>=0
func warning(c):
 var before=a
 a=a.duplicate(true)
 a.food+=c[1]
 a.fuel+=c[2]
 a.parts+=c[3]
 var loss=health(c[4])
 var stuck=a.parts+salvage()<reserve()
 a=before
 if loss:return loss.strip_edges().trim_prefix("·").strip_edges()
 return "将耗尽出发物资" if stuck else ""
func choose(i):
 var ops=choices()
 if i<0 or i>=ops.size() or not allowed(ops[i]):return false
 var c=ops[i]
 a.food+=c[1]
 a.fuel+=c[2]
 a.parts+=c[3]
 a.help+=c[5]
 var note=EVENTS[a.events[a.step-1]]+" · "+c[0]+health(c[4])
 a.journal[-1]+=" / "+note
 a.pending=false
 message=note
 finish()
 return true
func summary():
 return "《灰烬桥》北境远征 %02d  %s  %d/6 段  生还 %d 人  援助 %d 次\n"%[a.id,("严冬 · " if a.winter else "标准 · ")+a.end,a.step,living(),a.help]+"\n".join(a.journal)
func valid(d):
 if typeof(d)!=TYPE_DICTIONARY or d.get("version")!=8:return false
 for k in ["id","step","food","fuel","parts","help"]:
  if typeof(d.get(k))!=TYPE_INT or d[k]<0 or d[k]>200:return false
 if d.id<1 or d.id>12 or d.step>6 or d.help>8:return false
 for k in ["pending","boost","winter"]:
  if typeof(d.get(k))!=TYPE_BOOL:return false
 for k in ["report","end"]:
  if typeof(d.get(k))!=TYPE_STRING:return false
 for k in ["hp","rooms","events","journal"]:
  if typeof(d.get(k))!=TYPE_ARRAY:return false
 if d.hp.size()!=5 or d.rooms.size()>2 or d.events.size()!=5 or d.journal.size()!=d.step:return false
 for hp in d.hp:
  if typeof(hp)!=TYPE_INT or hp< -1 or hp>100:return false
 for i in d.rooms:
  if typeof(i)!=TYPE_INT or i<0 or i>3 or d.rooms.count(i)>1:return false
 for i in range(5):
  if not d.events.has(i) or typeof(d.events[i])!=TYPE_INT:return false
 for j in d.journal:
  if typeof(j)!=TYPE_STRING:return false
 if d.pending and (d.step<1 or d.step>=6 or d.end!=""):return false
 if d.step==6 and not d.end:return false
 if d.hp[0]<0 or d.hp.filter(func(h):return h>0).size()>(5 if 2 in d.rooms else 3):return false
 if d.end=="" and not d.hp.any(func(h):return h>0):return false
 if d.end not in ["","无人应答","空着的座位","最后的炉火","北境灯塔","归港之夜"]:return false
 return true
func read_file(path):
 if not FileAccess.file_exists(path):return {}
 var f=FileAccess.open(path,FileAccess.READ)
 if not f or f.get_length()<8 or f.get_length()>65536:return {}
 var d=f.get_var(false)
 f.close()
 return d if valid(d) else {}
func restore(path):
 a=read_file(path)
 if a.is_empty():
  a=read_file(path+".bak")
  if not a.is_empty():message="已读取上一份远征备份。"
  elif FileAccess.file_exists(path):message="远征存档损坏，无法恢复。"
 return not a.is_empty()
func save(path):
 if not valid(a):return false
 var temp=path+".pending"
 var parent=ProjectSettings.globalize_path(path.get_base_dir())
 if DirAccess.make_dir_recursive_absolute(parent)!=OK:return false
 var f=FileAccess.open(temp,FileAccess.WRITE)
 if not f:return false
 f.store_var(a,false)
 f.close()
 if read_file(temp)!=a:return false
 var absolute=ProjectSettings.globalize_path(path)
 var backup=absolute+".bak"
 if not read_file(path).is_empty():
  if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup)!=OK:return false
  if DirAccess.rename_absolute(absolute,backup)!=OK:return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),absolute)==OK
