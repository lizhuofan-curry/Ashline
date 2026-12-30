extends RefCounted
# Persistent stock addresses count from the locomotive within each car class.
# Editing a blueprint cannot manufacture a replacement for a lost car.
const STATE=["完好","受损","起火","已拆件","已脱离"]
const TASK=["加固货架","复位动力保险","修补漏电线路","补焊装甲","接通制动管","更换牵引保险"]
const EFFECT=["损失 10 吨货物","动力下降，持续牵引会过热","容量下降并持续漏电","无法抵御落石","制动力下降，停车距离延长","机车降功率，持续牵引会过热"]
var state=[]
var temp=[]
var spoiled=[]
var spare_delta=0
var reserve=0.0
var leak=0.0
var alert=""
var alert_ticks=0
var removed=[]
var loose=[]
var cut_tick=0
var cut_x=0.0
var cut_speed=0.0
var service_count=0
func _init(count=1):
 for i in range(count):
  state.append(0)
  temp.append(24.0)
  spoiled.append(false)
static func empty_stock():
 return [[],[],[],[],[],[]]
static func valid(stock):
 if typeof(stock)!=TYPE_ARRAY or stock.size()!=6:return false
 for k in range(6):
  var row=stock[k]
  if typeof(row)!=TYPE_ARRAY or row.size()>(1 if k==5 else 6):return false
  for val in row:
   if typeof(val)!=TYPE_INT or val not in [0,1,3,4] or (k==5 and val>1):return false
 return true
static func cost(v):
 return [0,1,1,2,3][v]
static func bill(stock,k):
 var total=0
 for v in stock[k]:total+=cost(v)
 return total
func sync_stock(f,stock,write):
 var counts=[0,0,0,0,0,0]
 for i in range(f.cars.size(),-1,-1):
  var k=f.kind(i)
  var slot=counts[k]
  counts[k]+=1
  if write:
   while stock[k].size()<=slot:stock[k].append(0)
   stock[k][slot]=1 if state[i]==2 else state[i]
  elif slot<stock[k].size():
   state[i]=stock[k][slot]
   if k==0 and state[i]==1:spoiled[i]=true
 for car in removed:
  var k=car[0]
  while stock[k].size()<=counts[k]:stock[k].append(0)
  stock[k][counts[k]]=4
  counts[k]+=1
func damaged():
 return state.any(func(x):return x>0)
func announce(msg):
 alert=msg
 alert_ticks=60
func strike(f,i):
 if state[i]>=3:return
 var k=f.kind(i)
 if k==0:spoiled[i]=true
 state[i]=2 if state[i] or k in [1,2] else 1
 temp[i]=maxf(temp[i],125.0 if state[i]==2 else 66.0)
 announce("%02d %s%s    /    %s"%[i+1,f.KIND[k],STATE[state[i]],EFFECT[k]])
 f.rebuild()
func tick(f,dt):
 alert_ticks=maxi(0,alert_ticks-1)
 if not damaged():return
 var before=temp.duplicate()
 var changed=false
 for i in range(state.size()):
  if state[i]>=3:continue
  var k=f.kind(i)
  var t=before[i]
  # Lumped thermal capacity (kJ/K), heat sources and conduction in kW.
  var watts=780.0 if state[i]==2 else 0.0
  if state[i]==1 and k in [1,5] and f.train.drive:watts+=380
  for j in [i-1,i+1]:
   if j>=0 and j<state.size() and state[j]<3:watts+=2.75*(before[j]-t)
  var cooling=(.46+.014*f.train.v)*(t-f.train.air)
  temp[i]=clampf(t+dt*(watts-cooling)/62.0,-40,280)
  if temp[i]>=105 and state[i]<2:
   state[i]=2
   if k==0:spoiled[i]=true
   announce("火势扩大    /    %02d %s起火"%[i+1,f.KIND[k]])
   changed=true
 if changed:f.rebuild()
 f.train.used=minf(f.capacity,f.train.used+leak*dt/3600.0)
func repair(f,i,parts):
 if state[i]==2:
  state[i]=1
  temp[i]=38.0
  announce("明火已扑灭    /    可继续修复设备")
 elif state[i]==1 and parts>0:
  state[i]=0
  temp[i]=24.0
  spare_delta-=1
  announce("设备修复完成    /    零件 −1")
 else:return false
 service_count+=1
 f.rebuild()
 return true
func strip(f,i):
 if i>=f.cars.size() or f.kind(i)==0 or state[i]!=0:return false
 state[i]=3
 spare_delta+=1
 f.rebuild()
 announce("拆下备用组件    /    零件 +1")
 return true
func detach(count):
 loose=state.slice(0,count)
 state=state.slice(count)
 temp=temp.slice(count)
 spoiled=spoiled.slice(count)
