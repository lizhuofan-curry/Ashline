extends RefCounted
# Positions in car pitches. Only the results of a successful contract reach the save.
const DT=0.05
const PITCH=12.0
const REST=0
const WATCH=1
const FIRE=2
const FIX=3
const SORT=4
const AID=5
const TASK=["轮休","值守","灭火","抢修","分拣","包扎"]
const TIME=[0.,0.,4.,6.,12.,5.]
const TRAIT=["分拣 ×1.5","机车抢修 ×1.5","灭火抢修 ×1.5","包扎恢复 25","电气抢修 ×1.5"]
const SMOKE_LIMIT=3.0
var team=[]
var sorted_cargo=false
var kit=true
var repairs=0
var message=""
var selected=0
var slow=true
var log_time=0
func begin(a,f):
 team=[]
 kit=true
 repairs=0
 sorted_cargo=false
 message=""
 log_time=0
 selected=0
 slow=true
 var fatigue=a.get("fatigue",[0,0,0,0,0])
 for i in range(5):
  if a.hp[i]>0:
   team.append({"id":i,"smoke":SMOKE_LIMIT if a.get("smoke",0)&(1<<i) else 0.,"hp":float(a.hp[i]),"tired":float(fatigue[i]),"pos":float(f.cars.size()),"dest":f.cars.size(),"task":REST,"work":0.0})
static func valid(a):
 if typeof(a.get("smoke",0))!=TYPE_INT or a.get("smoke",0)<0 or a.get("smoke",0)>31:return false
 for i in range(5):
  if a.get("smoke",0)&(1<<i) and a.hp[i]<=0:return false
 if not a.has("fatigue"):return true
 if typeof(a.fatigue)!=TYPE_ARRAY or a.fatigue.size()!=5:return false
 for v in a.fatigue:
  if typeof(v)!=TYPE_INT or v<0 or v>100:return false
 return true
func finish(a):
 a.smoke=0
 var fatigue=[0,0,0,0,0]
 for p in team:
  if p.smoke>=SMOKE_LIMIT:a.smoke|=1<<p.id
  a.hp[p.id]=ceili(p.hp)
  fatigue[p.id]=roundi(p.tired)
 a.fatigue=fatigue
func say(f,msg):
 message=msg
 log_time=f.train.t+100
func moving(p):
 return p.pos!=p.dest
func rate(p,f):
 var kind=f.kind(p.dest)
 var skill=(p.id==0 and p.task==SORT) or (p.id==2 and p.task in [FIRE,FIX]) or (p.id==1 and p.task==FIX and kind==5) or (p.id==4 and p.task==FIX and kind in [1,2])
 return (1.5 if skill else 1.0)*(1.0-.005*p.tired)*(.6+.004*p.hp)*(.8 if p.smoke>=SMOKE_LIMIT and p.task!=AID else 1.)
func set_job(p,j,dest):
 p.task=j
 p.dest=dest
 p.work=0.
func recall(p,f):
 set_job(p,REST,f.cars.size())
func occupied(count):
 for p in team:
  if p.pos<count-.5 or p.dest<count:return true
 return false
func shorten(count):
 for p in team:
  p.pos=maxf(0,p.pos-count)
  p.dest-=count
func order(g,i,room,aid=false):
 var f=g.freight.f
 if i<0 or i>=team.size() or room<0 or room>f.cars.size():return false
 var p=team[i]
 var j=WATCH
 if aid:
  if not kit or (p.hp>=100 and p.smoke<SMOKE_LIMIT) or team.any(func(q):return q.task==AID):
   say(f,"需有伤员和未占用的急救包")
   return false
  j=AID
 else:
  if p.hp<=12 or p.tired>=90:
   say(f,"身体状况不适合出勤，请轮休或包扎")
   return false
  var v=f.damage.state[room]
  if v>=3:
   say(f,"已拆件，只能到站整备")
   return false
  if team.any(func(q):return q!=p and q.task not in [REST,AID] and q.dest==room):
   say(f,"该岗位已有乘员，先让其轮休")
   return false
  if v==2:j=FIRE
  elif v==1:j=FIX
  elif f.kind(room)==0 and not sorted_cargo and not team.any(func(q):return q!=p and q.task==SORT):j=SORT
 if p.task!=j or p.dest!=room:set_job(p,j,room)
 say(f,"%s    /    前往 %02d 号%s%s"%[g.atlas.n.NAMES[p.id],room+1,f.KIND[f.kind(room)],TASK[j]])
 return true
func waiting(g,p):
 return (g.onboard.fixing==p.dest and g.panel=="net_inside") or (p.task==FIX and g.onboard.spares(g)<1)
func tick(g):
 var f=g.freight.f
 var d=f.damage
 var n=g.atlas.n
 for p in team:
  var name=n.NAMES[p.id]
  var walking=moving(p)
  if walking:
   # Compressed traversal time. Injury and exhaustion slow movement.
   p.pos=move_toward(p.pos,p.dest,DT*6.0/PITCH*(1.-.003*p.tired)*(.7+.003*p.hp))
  var i=roundi(p.pos)
  var hot=d.state[i]==2
  var load=1.5 if walking else [-3.0,.38,6.,4.,2.5,0.][p.task]
  if not walking and p.task in [FIX,FIRE,SORT] and waiting(g,p):load=.38
  p.tired=clampf(p.tired+DT*load,0,100)
  # Abstract exposure, not a medical model. Rest and first aid use the sheltered cab.
  if walking or p.task not in [REST,AID]:
   if hot and p.smoke<SMOKE_LIMIT:
    p.smoke=minf(SMOKE_LIMIT,p.smoke+DT)
    if p.smoke>=SMOKE_LIMIT:say(f,name+" 吸入浓烟，作业减速 20%，可按 H 包扎")
   var dose=maxf(0,d.temp[i]-60)*.035+(2. if hot else 0.)
   p.hp=maxf(1,p.hp-DT*dose)
   if p.task not in [REST,AID] and (p.hp<=12 or p.tired>=100):
    recall(p,f)
    say(f,name+" 负伤或力竭，已撤回机车")
    continue
  if walking or p.task==REST:continue
  if p.task!=AID:
   if d.state[i]>=3:
    recall(p,f)
    say(f,name+" 所在设备已停用，正在撤回")
    continue
   var j=FIRE if hot else (FIX if d.state[i]==1 else (SORT if p.task==SORT else WATCH))
   if p.task!=j:set_job(p,j,i)
  if p.task==WATCH:continue
  # Manual service owns its worksite. Both modes debit the same parts on completion.
  if waiting(g,p):continue
  p.work+=DT*rate(p,f)
  if p.work<TIME[p.task]:continue
  if p.task==AID:
   p.hp=minf(100,p.hp+(25 if n.a.hp[3]>0 else 15))
   p.smoke=0.
   kit=false
   recall(p,f)
   say(f,name+" 包扎完毕，转入轮休")
  elif p.task==SORT:
   sorted_cargo=true
   set_job(p,WATCH,i)
   say(f,name+" 分拣完成，到站 +1 零件")
  elif d.repair(f,i,g.onboard.spares(g)):
   repairs+=1
   set_job(p,FIX if d.state[i] else WATCH,i)
   say(f,name+(" 已灭火，准备抢修" if d.state[i] else " 已完成抢修"))
  g.sound(1)
