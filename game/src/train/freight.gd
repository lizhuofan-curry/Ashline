extends RefCounted
# Freight contracts have their own composition and input protocol. Legacy
# fixed four-car simulations and AS2/4/6 replays never enter this solver.
const Sim=preload("res://src/train/sim.gd")
const KIND=["货厢","动力厢","蓄电厢","装甲厢","制动厢","机车"]
const INFO=["交付 40 吨物资","分布牵引 +500 kW","可用电量 +10 kWh","穿越落石区免限速","额外制力 55 kN"]
const FIT=["标准","强电缆","重车钩","制动组"]
const ADD=[0,3,4,7]
const MASS=[68,52,46,54,37,65]
const POWER=[850,1100,1450]
const TARGET=[40,80,120]
const LIMIT=[112,155,125]
const AXLE=[19.0,18.5,18.0]
const ROCK=[370.0,430.0,511.0]
const SAFE=[13.0,10.0,9.0]
const STOCK=["FT1-01-002040","FT1-11-0010003020","FT1-21-001000003022"]
const NOTCH=["牵引","滑行","常用制动","紧急制动"]
const ZONE=24.0
var map=0
var crossing=0.0
var bonus_seconds=0
var motor=1
var cars=[]
var train
var mass=0.0
var payload=0
var capacity=0.0
var shield=false
var axle=0.0
var bus=[]
var factor=1.0
var brake_force=0.0
var available=0.0
var stress_time=[]
var force=0.0
var acceleration=0.0
var peak=0.0
var ratio=0.0
var joint=-1
var notch=0
var reason=""
var passed=false
var success=false
var score=0
var bodies=[]
func _init():
 decode(STOCK[0])
func code():
 var result="FT1-%d%d-"%[map,motor]
 for car in cars:result+=str(car[0])+str(car[1])
 return result
func decode(raw):
 if typeof(raw)!=TYPE_STRING or raw.length()>64:return false
 var p=raw.strip_edges().split("-")
 if p.size()!=3 or p[0]!="FT1" or p[1].length()!=2:return false
 if p[2].length()<2 or p[2].length()>12 or p[2].length()%2!=0:return false
 for i in range(2):
  if not "012".contains(p[1][i]):return false
 var parsed=[]
 for i in range(0,p[2].length(),2):
  if not "01234".contains(p[2][i]) or not "0123".contains(p[2][i+1]):return false
  parsed.append([int(p[2][i]),int(p[2][i+1])])
 cars=parsed
 map=int(p[1][0])
 motor=int(p[1][1])
 reset()
 return true
func reset():
 crossing=ROCK[map]
 bonus_seconds=0
 train=Sim.new(map)
 train.v=0
 train.route=train.route.duplicate(true)
 kit=Tech.new()
 damage=Damage.new(cars.size()+1)
 rebuild(true)
 stress_time=[]
 stress_time.resize(cars.size())
 stress_time.fill(0.0)
 peak=0
 ratio=0
 joint=-1
 reason=""
 success=false
 passed=false
 notch=0
 score=0
 acceleration=0
 force=0
const Tech=preload("res://src/combat/research.gd")
var kit
const Damage=preload("res://src/train/damage.gd")
var damage
func kind(i):
 return cars[i][0] if i<cars.size() else 5
func load_stock(stock,tech=null):
 if tech!=null:kit.configure(tech)
 damage.sync_stock(self,stock,false)
 rebuild(true)
func rebuild(full=false):
 var old=capacity
 var energy=train.remaining()
 mass=0.0
 payload=0
 capacity=16.0+damage.reserve-kit.capacity_cost()
 damage.leak=0.0
 shield=false
 axle=0
 factor=1.0
 bus.clear()
 bodies.clear()
 brake_force=0.0
 var load=0
 for i in range(cars.size()+1):
  var loco=i==cars.size()
  var k=5 if loco else cars[i][0]
  var f=0 if loco else cars[i][1]
  var tons=MASS[k]+int(kit.body==1)+(motor*3 if loco else ADD[f])
  var fault=damage.state[i]
  var output=[1.0,.62,.30,0.0,0.0][fault]
  if k==0:payload+=30 if damage.spoiled[i] else 40
  if k==1:load+=500*output
  if k==2:
   capacity+=10*output
   damage.leak+=[0,90,240,0,0][fault]
  if k==3 and not fault:shield=true
  if not loco:
   var rating=1200 if f==1 else 600
   bus.append([load,rating])
   if load>rating:factor=minf(factor,float(rating)/load)
  mass+=tons
  axle=maxf(axle,tons/4.0)
  var service=minf(tons*9.81*train.route[3]*.80,tons*.61+(55 if k==4 else 0)+(32 if f==3 else 0))
  if k==4:service*=output
  brake_force+=service
  var motor_kw=POWER[motor]*(1.18 if kit.body==2 else 1.0)
  bodies.append([tons,service,(motor_kw if loco else (500 if k==1 else 0))*output])
 available=bodies[-1][2]+load*factor
 train.route[8]=capacity
 if not full:
  # A disconnected battery takes its fraction of the remaining energy.
  if capacity<old:energy*=capacity/old
  train.used=clampf(capacity-energy,0,capacity)
func preview(n):
 var other=get_script().new()
 other.motor=motor
 other.map=map
 other.cars=cars.slice(n)
 other.reset()
 other.train.v=train.v
 other.train.x=train.x
 other.train.wind=train.wind
 other.capacity=capacity
 other.train.route[8]=capacity
 other.train.used=train.used
 other.kit=kit
 other.damage.state=damage.state.slice(n)
 other.damage.spoiled=damage.spoiled.slice(n)
 other.damage.reserve=damage.reserve
 other.rebuild()
 return other
func release_tail(n):
 if damage.removed or n<1 or n>2 or n>=cars.size():return false
 if preview(n).payload<TARGET[map]:return false
 damage.cut_tick=train.t
 damage.cut_x=train.x
 damage.cut_speed=train.v
 damage.detach(n)
 damage.removed=cars.slice(0,n)
 cars=cars.slice(n)
 stress_time=stress_time.slice(n)
 rebuild()
 joint=-1
 ratio=0
 return true
func draft():
 var result="FT1-%d%d-"%[map,motor]
 for c in damage.removed+cars:result+=str(c[0])+str(c[1])
 return result
func blocked():
 if 4 in damage.state:return "车厢缺失，请移除或回路网按 P 补购"
 var nominal=cars.filter(func(c):return c[0]==0).size()*40
 if nominal<TARGET[map]:return "货物不足，还需 %d 吨"%[TARGET[map]-nominal]
 if axle>AXLE[map]:return "轴重超限，卸下重件或换轻型机车"
 return ""
func left():
 return train.route[5]-train.x
func grade():
 return train.grade[clampi(floori(train.x*5/train.route[5]),0,4)]
func resistance():
 var pitch=atan(grade()*.001)
 # kN, metric tonnes, m/s. Same rolling and air model as single runs.
 return mass*9.81*(sin(pitch)+.002*cos(pitch))+.5*1.23*12*pow(train.v+train.wind,2)/1000
func stopping():
 var decel=(brake_force+resistance())/mass
 return train.v*train.v/(2*decel) if decel>0 else INF
func time_left():
 return LIMIT[map]+bonus_seconds-train.t*Sim.DT
func step():
 if reason!="":return
 var s=train
 var dt=Sim.DT
 s.drive=notch==0 and s.remaining()>0
 damage.tick(self,dt)
 var resist=resistance()
 var gross=0.0
 var demand=0.0
 var loads=[]
 var fraction=minf(1.0,s.remaining()*3600/(available*dt))
 for i in range(bodies.size()):
  var b=bodies[i]
  var loco=i==cars.size()
  var kw=b[2]*(1.0 if loco else factor)
  var grip=b[0]*9.81*s.route[3]
  var pull=minf(grip,kw*.90/maxf(.5,s.v))*fraction if s.drive else 0.0
  var brake=b[1] if notch==2 else (minf(grip,1.55*b[1]) if notch==3 else 0.0)
  loads.append(pull-brake)
  gross+=pull-brake
  demand+=pull*maxf(.5,s.v)/.90
 force=gross
 acceleration=(gross-resist)/mass
 # Cut the train at each coupler. Balance rear inertia against rear
 # tractive/braking effort. Distribute external resistance by mass.
 var broken=-1
 var rear=0.0
 var efforts=0.0
 ratio=0
 for i in range(cars.size()):
  rear+=bodies[i][0]
  efforts+=loads[i]
  var tension=rear*(acceleration+resist/mass)-efforts
  var rating=(185.0 if cars[i][1]==2 else 96.0)*[1.0,.83,.67,.83,1.0][damage.state[i]]
  var stress=absf(tension)/rating
  stress_time[i]=stress_time[i]+dt if stress>1.0 else 0.0
  if stress_time[i]>=1.0:broken=i
  if stress>ratio:
   ratio=stress
   joint=i
 peak=maxf(peak,ratio)

 s.used=minf(capacity,s.used+demand*dt/3600.0)
 if capacity-s.used<.000001:s.used=capacity
 var vnext=maxf(0,s.v+acceleration*dt)
 s.x+=(s.v+vnext)*.5*dt
 s.v=vnext
 s.t+=1
 if broken>=0:
  reason="%d 号车钩断裂，前移重厢或加装重车钩"%[broken+1]
 elif not passed and s.x>=crossing:
  passed=true
  if not shield and s.v>SAFE[map]:reason="落石击穿货箱，提前减速或编入装甲厢"
 if reason!="":return
 if left() < -ZONE:reason="越过停车线，提前制动"
 elif left()<=0 and s.v<=.001:
  success=true
  reason="交付完成"
  score=payload*10+roundi(time_left()*4+s.remaining()*5+100-absf(left()+ZONE/2)*6)
 elif time_left()<=0:reason="风暴封锁站台，优化编组或减少滑行"
 elif s.remaining()<=0 and s.v<=.001:reason="电量耗尽，增加蓄电厢或提前滑行"
