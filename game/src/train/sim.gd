extends RefCounted
# AS2 + AS4 + AS6 command log. Distances in m, speed in m/s, outputs in kW, energy in kWh.
const ROUTES = [
 ["灰烬桥","寒潮",-8,0.19,6,810,70,10,15.5,[0,6,13,3,-4],"先提速再开炉，给上坡留足动能"],
 ["断脊岭","冻雨",1,0.082,12,860,89,12,18.0,[4,24,31,12,-16],"344 米处验货 6 块，湿轨上提前开炉"],
 ["赤风谷","焚风",37,0.22,24,990,81,15,18.5,[-9,0,16,24,3],"热风使散热变慢，进长坡前先开泵"]
]
const EXCLUDED=[4,5,6,9,10,15,20,21,25,26,27,31,32,37,42,43,47,48,53,54,59,60,64,65,69,75,76]
const DT=0.05
const BASE="0123456789abcdefghijklmnopqrstuvwxyz"
const MEDALS=["未送达","铜章","银章","金章"]
const Incident=preload("res://src/world/incident.gd")
var incident=null
func enable_risk(id):
 if incident or classic or t or commands.size() or id<1 or id>Incident.TOTAL:return false
 route=route.duplicate(true)
 route[6]+=Incident.GRACE[m]
 incident=Incident.new(m,id)
 return true
func stride():
 return 8 if incident else (4 if classic else 5)
var m:int
var variant:int
var route:Array
var air:int
var wind:int
var grade:Array
var x=0.0
var v=8.0
var t=0
var temp=56.0
var used=0.0
var work=0.0
var lost=false
var drive=true
var heat=false
var pump=false
var peak=56.0
var habitat_kg=0.0
var wear=0
var started_short=false
var reason=""
var commands:Array=[]
var release_tick=-1
var release_v=0.0
var release_x=0.0
# The three wagons are ordered tail -> locomotive. An attachment stays with
# its host. The three couplers are numbered from tail to head.
const CAR=["补给厢","熔炉厢","冷却厢","机车"]
const GEAR=["空槽","加强母线","蓄电组","增压炉芯","高效散热器"]
const WEIGHT=[0,3,7,4,4]
const CAR_MASS=[45,50,40,65]
const STOCK="012000"
const TRIP_STEPS=60
var design=STOCK
var order=[0,1,2,3]
var gear=[0,0,0]
var classic=false
var overload=[0,0,0]
var tripped=-1
var trips=0
var last_trip=-1
var extra_used=0.0
var power_log=[]
var congestion=0.0
var trip_requested=0
static func valid_design(key):
 if typeof(key)!=TYPE_STRING or key.length()!=6:return false
 for i in range(3):
  if not key.left(3).contains(str(i)):return false
  if not key[i+3] in ["0","1",str(i+2)]:return false
 return true
func setup(key,old=false):
 if not valid_design(key) or (old and key!=STOCK) or t!=0 or commands.size():return false
 design=key
 classic=old
 for i in range(3):
  order[i]=int(key[i])
  gear[i]=int(key[i+3])
 return true
func signature():
 if incident:return "AS6-%s-%d"%[design,incident.bulletin]
 return "AS2" if classic else "AS4-"+design
func record_key():
 var base="%d-%d"%[m,variant]
 if incident:return base+"-"+design+"-D"+str(incident.bulletin)
 return base if classic else base+"-"+design
func present(car,cut=false):
 return not ((lost or cut) and order[0]==car)
func mass(cut=false):
 var kg=65000.0+(habitat_kg if present(0,cut) else 0.0)
 for car in range(3):
  if present(car,cut):kg+=1000.0*(CAR_MASS[car]+WEIGHT[gear[car]])
 return kg
func capacity(cut=false):
 return route[8]+(2.5 if present(0,cut) and gear[0]==2 else 0.0)
func remaining(cut=false):
 return maxf(0.0,route[8]-used)+((2.5-extra_used) if present(0,cut) and gear[0]==2 else 0.0)
func supply(car,cut=false):
 return present(car,cut) and order.find(car)>tripped and remaining(cut)>0
func furnace_kw():
 return 680 if gear[1]==3 else 540
func pump_kw():
 return 165 if gear[2]==4 else 130
func rating(j):
 return [460,600,800][j]+(220 if gear[order[j]]==1 else 0)
func grid(full_load=false,cut=false,reset=false):
 var flow=[0,0,0]
 var requests=[0,0,0]
 var current=0
 for i in range(3):
  var car=order[i]
  if not present(car,cut):continue
  if not reset and i<=tripped:continue
  if remaining(cut)<=0:continue
  if car==1 and (full_load or heat):requests[1]=furnace_kw()
  if car==2 and (full_load or pump):requests[2]=pump_kw()
  current+=requests[car]
  flow[i]=current
 return [flow,requests]
func weakest(flow):
 var worst=-1
 var peak_load=1.0
 for j in range(3):
  var load_ratio=float(flow[j])/rating(j)
  if load_ratio>peak_load:
   peak_load=load_ratio
   worst=j
 return worst
func reset_blocker():
 return weakest(grid(false,false,true)[0])
func process_grid():
 if classic:return
 var flow=grid()[0]
 for j in range(3):
  if flow[j]>rating(j):
   overload[j]+=1
   congestion=maxf(congestion,float(flow[j])/rating(j))
  else:overload[j]=0
 # A single fault opens the affected feeder. Its upstream current drops
 # immediately; the next physical tick starts with the isolated topology.
 for j in range(2,-1,-1):
  if overload[j]>=TRIP_STEPS:
   tripped=j
   trips+=1
   last_trip=t
   trip_requested=flow[j]
   power_log.append([t,j,flow[j],rating(j)])
   overload.fill(0)
   return
func hazard():
 if classic:return -1
 var n=overload.max()
 return overload.find(n) if n>0 else -1
func _init(level=0,number=0):
 m=level
 variant=number
 route=ROUTES[m]
 var z=variant%7-3 if variant else 0
 air=route[2]+z
 wind=route[4]+z
 for j in range(5):
  grade.append(route[9][j]+(variant*(j*6+1)%11-5 if variant else 0))
func plates():
 return floori(work/600.0)
func medal():
 if reason!="抵达":return 0
 if lost:return 1
 return 3 if plates()>=route[7]+4 else 2
func on_grid():
 return remaining()>0
func command(c):
 if reason!="" or commands.size()>=3000:return
 match c:
  0:drive=not drive
  1:
   if not present(1):return
   heat=not heat
  2:
   if not present(2):return
   pump=not pump
  3:
   if lost:return
   lost=true
   release_tick=t
   release_v=v
   release_x=incident.odometer if incident else x
   if order[0]==1:heat=false
   if order[0]==2:pump=false
   overload[0]=0
   if tripped==0:tripped=-1
  4:
   if classic or tripped<0 or reset_blocker()>=0:return
   tripped=-1
   overload.fill(0)
  5,6,7:
   if not incident or not incident.control(self,c):return
  _:return
 commands.append(t*stride()+c)
func forces(preview=false):
 var weight=mass(preview)
 var slope=grade[mini(4,int(x*5/route[5]))]
 if incident:slope/=incident.length_scale(x)
 var angle=atan(slope/1000.0)
 var drag=0.5*1.23*12*(v+wind)*absf(v+wind)
 var roll=0.002*weight*9.81*cos(angle)
 var hill=weight*9.81*sin(angle)
 var distribution=grid(false,preview)[1]
 var heater=distribution[1]
 var cooling=distribution[2]
 var cap=(1000.0-heater-cooling)*1000 if remaining(preview)>0 and drive else 0.0
 var efficiency=0.9-0.035*wear
 var mu=route[3]
 var resist=0.0
 if incident:
  mu=incident.adhesion(self,mu)
  resist=incident.braking(self,weight)+incident.snow_drag(self)
  if incident.traction_cut(self,weight):cap=0.0
 var pull=minf(150000,minf(mu*65000*9.81*cos(angle),efficiency*cap/maxf(v,0.01)))
 var traction=pull*v/efficiency/1000
 var kw=traction+heater+cooling
 var ratio=minf(1,remaining(preview)*3600/(DT*kw)) if kw>0 else 1.0
 var rise=(ratio*((0.1+0.035*wear)*traction+0.32*heater+0.1*cooling)-(0.72+0.015*v+((5.8 if gear[2]==4 else 3.6)*ratio if cooling else 0))*(temp-air))/105
 if incident:rise+=incident.waste_heat()/105.0
 return [slope,kw*ratio,rise,(pull*ratio-roll-drag-hill-resist)/weight,pull*ratio,heater*ratio,drag,roll,hill,resist,mu,cooling*ratio]
func step():
 if reason!="":return
 var f=forces()
 t+=1
 var energy=f[1]*DT/3600
 # Draw the primary battery first. Dropping a wagon loses its remaining pack.
 if energy>route[8]-used and gear[0]==2 and present(0):
  extra_used=minf(2.5,extra_used+energy-(route[8]-used))
 used=minf(route[8],used+energy)
 process_grid()
 work+=f[5]*0.68*DT
 temp+=f[2]*DT
 peak=maxf(peak,temp)
 var old=v
 v=maxf(0,v+f[3]*DT)
 if incident:incident.advance(self,(old+v)*0.5*DT)
 else:x+=(old+v)*0.5*DT
 if reason:return
 if temp>=105:reason="冷却回路过热"
 elif m==1 and x>=344 and plates()<6:reason="坡口验货未通过"
 elif not on_grid() and v==0 and x<route[5]:reason="失电停车"
 elif x>=route[5]:reason="抵达" if plates()>=route[7] else "钢板不足"
 elif t>=route[6]*20:reason="风暴追上列车"
func code():
 var value=signature()+"-%d-%d"%[m,variant]
 if reason!="":
  for cmd in commands:
   var h=int(cmd)
   var part=""
   while true:
    part=BASE[h%36]+part
    h=floori(h/36.0)
    if h==0:break
   value+="-"+part
  value+="-Z"
 return value
static func decode(text:String):
 if text.length()>13000:return []
 var parts=text.strip_edges().split("-")
 if parts.is_empty():return []
 var old=parts[0]=="AS2"
 var key=STOCK
 var risk=0
 if parts[0]=="AS6":
  if parts.size()<5 or not parts[2].is_valid_int():return []
  risk=int(parts[2])
  if risk<1 or risk>Incident.TOTAL or parts[2]!=str(risk):return []
  parts.remove_at(2)
  parts[0]="AS4"
 if not old:
  if parts.size()<4 or parts[0]!="AS4" or not valid_design(parts[1]):return []
  key=parts[1]
  parts.remove_at(1)
  parts[0]="AS2"
 if parts.size()<3 or parts.size()>3004 or parts[0]!="AS2":return []
 if parts[1].length()!=1 or parts[2].length()>2 or not parts[1].is_valid_int() or not parts[2].is_valid_int():return []
 var level=int(parts[1])
 var number=int(parts[2])
 if risk and number!=0:return []
 if level<0 or level>2 or number<0 or number>77 or (level==1 and number in EXCLUDED):return []
 var cmds=[]
 if parts.size()>3:
  if parts[-1]!="Z":return []
  for j in range(3,parts.size()-1):
   if parts[j].length()>3 or parts[j].is_empty():return []
   var k=0
   for char_ in parts[j]:
    var idx=BASE.find(char_)
    if idx<0:return []
    k=36*k+idx
   cmds.append(k)
 return [level,number,cmds,parts.size()>3,key,old,risk]
