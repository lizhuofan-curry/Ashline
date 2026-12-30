extends RefCounted
# Distance is projected onto the original survey chainage. Detours are longer
# paths connecting the same two points at the same elevations.
const NAMES=["桥梁失稳","暴雪积冰","机舱火警"]
const ACTION=["限速","撒砂","隔离"]
const FAIL=["桥跨坍塌","积雪困车","机舱失火"]
const HINTS=["早些投入限速器，或在道岔前改走支线。","接近冰区再撒砂，留足动能，必要时绕行。","起火后按 4 隔离牵引，灭火需要 4 秒。"]
const TOTAL=12
const GRACE=[0,6,3]
var bulletin:int
var level:int
var entry:float
var end:float
var extra:float
var rescue_at:float
var support=false
var bypass=false
var governor=false
var sand=0
var sand_used=false
var burning=false
var fire_ticks=0
var isolation=0
var safe=false
var severity:int
var clear_tick=-1
var history=[]
var odometer=0.0
var cue=0
var notice_until=0
var notice=""
var ice_distance=0.0

func _init(m,id):
 level=m
 bulletin=id
 # No frame time or global RNG in simulation or replays.
 var n=(id-1+5*m)%TOTAL
 severity=n%3
 entry=[455,525,560][m]+((n*7)%12)*7
 end=entry+[85,146,114][m]
 extra=[84,39,76][m]+severity*7
 rescue_at=-1 if n%4==3 else 195.0+((n*5)%7)*9

func log_event(s,msg):
 history.append([s.t,roundi(s.x),msg])
 notice=msg
 notice_until=s.t+60
 cue+=1
func offer(s):
 return rescue_at>0 and not support and s.x>=rescue_at-130 and s.x<rescue_at
func warning(s):
 return not safe and s.x>=entry-200
func fork_open(s):
 return warning(s) and not bypass and s.x<entry-60 and not governor and not sand_used
func in_zone(pos):
 return pos>=entry and pos<end
func detour_factor():
 return 1.0+extra/(end-entry)
func length_scale(pos):
 return detour_factor() if bypass and in_zone(pos) else 1.0
func distance_left(s):
 return maxf(0,s.route[5]-s.x)+(extra*clampf((end-s.x)/(end-entry),0,1) if bypass else 0.0)
func speed_limit(kg):
 # Convex vertical alignment in the sag. N = m(g + v²/R).
 return sqrt(maxf(0,((2360000.0-40000*severity)/kg-9.81)*90.0))
func target(kg):
 return maxf(1.0,speed_limit(kg)-0.32)
func braking(s,kg):
 if not governor or safe:return 0.0
 return minf(0.85,maxf(0,(s.v-target(kg))/0.05))*kg
func traction_cut(s,kg):
 return isolation>0 or (governor and not safe and s.v>=target(kg)-0.05)
func ice(s):
 return level==1 and not bypass and in_zone(s.x)
func adhesion(s,base):
 if not ice(s):return base
 return 0.082 if sand>0 else 0.026-severity*0.003
func snow_drag(s):
 if not ice(s):return 0.0
 return (6000.0+severity*1600.0)+18.0*s.v*s.v
func waste_heat():
 return (95.0 if isolation>0 else 275.0+severity*40) if burning else 0.0
func can_act(s):
 if safe or bypass or not warning(s):return false
 if level==0:return not governor
 if level==1:return not sand_used
 return burning and isolation==0
func control(s,c):
 if c==7:
  if not offer(s) or s.plates()<1:return false
  s.work-=600.0
  support=true
  log_event(s,"救援完成   −1 块钢板")
 elif c==6:
  if not fork_open(s):return false
  bypass=true
  log_event(s,"转入支线   +%d m"%extra)
 elif c==5:
  if not can_act(s):return false
  if level==0:
   governor=true
   log_event(s,"限速器投入")
  elif level==1:
   sand_used=true
   sand=320
   log_event(s,"撒砂阀开启   16 秒")
  else:
   isolation=80
   log_event(s,"牵引隔离   灭火中")
 else:return false
 return true
func advance(s,meters):
 odometer+=meters
 var old=s.x
 var dest=old+meters
 if bypass and old<end and dest>entry:
  var into=(maxf(old,entry)-entry)*detour_factor()+meters-maxf(0,entry-old)
  dest=entry+minf(into/detour_factor(),end-entry)+maxf(0,into-(end-entry)-extra)
 if ice(s) and sand==0:ice_distance+=meters
 if sand>0:sand-=1
 if burning:
  fire_ticks+=1
  if isolation>0:
   isolation-=1
   if isolation==0:
    burning=false
    log_event(s,"火源扑灭   恢复牵引")
  elif fire_ticks>=160-20*severity:
   s.reason=FAIL[2]
 s.x=dest
 if rescue_at>0 and old<rescue_at-130 and dest>=rescue_at-130:cue+=1
 if old<entry-200 and dest>=entry-200:cue+=1
 if not bypass and old<entry and dest>=entry:
  if level==2:burning=true
  log_event(s,NAMES[level])
 if not bypass and dest>=entry and old<end:
  if level==0 and s.v>speed_limit(s.mass()):s.reason=FAIL[0]
  if level==1 and s.v<=0.01 and sand==0 and sand_used:s.reason=FAIL[1]
 if not safe and dest>=end and not burning and not s.reason:
  safe=true
  clear_tick=s.t
  log_event(s,"支线汇合" if bypass else "通过险段")
func report():
 var route="支线 +%d m"%extra if bypass else ["限速过桥" if governor else "自行控速","撒砂" if sand_used else "未撒砂","已灭火" if not burning and fire_ticks>0 else "未灭火"][level]
 return "调度 %02d · %s · %s"%[bulletin,route,"救援完成" if support else ("无求援" if rescue_at<0 else "未救援")]
