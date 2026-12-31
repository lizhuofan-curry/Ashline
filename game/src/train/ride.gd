extends RefCounted
# A visual suspension response sampled at the same 20 Hz as the train.
# Two bogie springs per carriage. Wheels stay on the rail plane.
var z=PackedFloat64Array()
var speed=PackedFloat64Array()
var load_shift=0.0
var braking=0.0
var acceleration=0.0
# Three independent draft springs, SI units. Cosmetic response only. Approximate
# the throttle, aerodynamic drag and emergency brake as forces at the locomotive.
const K=1600000.0
const SPAN=380.0/24.0
var stretch=[0.,0.,0.]
var rate=[0.,0.,0.]
var previous_distance=0.
var joint=0.
var strike=false
func tonnes(s,car):
 if car==3:return float(s.CAR_MASS[3])
 return s.CAR_MASS[car]+s.WEIGHT[s.gear[car]]+(s.habitat_kg*.001 if car==0 else 0.)
func draft(s,f,distance):
 var total=s.mass()
 var rear=0.
 for i in range(3):
  if i==0 and s.lost:
   stretch[i]=0.
   rate[i]=0.
   continue
  rear+=1000.*tonnes(s,s.order[i])
  var load=rear*(f[3]+(f[7]+f[8])/total)
  var reduced=rear*(total-rear)/total
  var damping=1.4*sqrt(K*reduced)
  for n in range(5):
   rate[i]+=(load-K*stretch[i]-damping*rate[i])*(s.DT/5.)/reduced
   stretch[i]+=rate[i]*(s.DT/5.)
   if absf(stretch[i])>.08:
    stretch[i]=clampf(stretch[i],-.08,.08)
    rate[i]=0.
 # The leading wheel at x=1362 crosses a 380 px girder seam.
 var axle=1362./24.
 strike=distance>previous_distance and floori((distance+axle)/SPAN)>floori((previous_distance+axle)/SPAN)
 previous_distance=distance
 joint=clampf(s.v/16.,0.,1.) if strike else joint*exp(-s.DT/.095)
func displacement(slot):
 var shift=0.
 for i in range(slot,3):shift-=stretch[i]
 return shift*56. # Exaggerate the small draft travel at game resolution.

var toggles=[0.0,0.0,1.0]
var crash=-1.0
var debris=[]
const DURATION=1.70
func _init():
 z.resize(8)
 speed.resize(8)
func reset(train):
 embers=0.0
 rpm=0.0
 shaft=0.0
 z.fill(0.0)
 speed.fill(0.0)
 stretch.fill(0.)
 rate.fill(0.)
 joint=0.
 strike=false
 previous_distance=train.incident.odometer if train.incident else train.x
 load_shift=0.0
 braking=0.0
 acceleration=0.0
 toggles=[float(train.heat),float(train.pump),float(train.drive)]
 crash=-1.0
 debris.clear()
func step(s,f):
 equipment(s)
 acceleration=f[3]
 braking=s.incident.braking(s,s.mass())/s.mass() if s.incident else 0.0
 load_shift=lerpf(load_shift,-acceleration*1.7,0.32)
 var distance=s.incident.odometer if s.incident else s.x
 draft(s,f,distance)
 for i in range(8):
  var wagon=i>>1
  var car=s.order[wagon]
  var pos=distance-((3-wagon)*350+(1-i%2)*183)/24.0
  var omega=10.0*sqrt(50.0/tonnes(s,car))
  var amplitude=minf(1.55,s.v/12.0)
  var rail=amplitude*(.58*sin(pos*0.83)+.32*sin(pos*1.93)+.19*sin(pos*.31))
  if floori(pos/6.0)!=floori((pos-s.v*.05)/6.0):speed[i]-=8.0*amplitude
  if strike and i==7:speed[i]-=14.*joint
  var target=rail+load_shift*(1.0 if i%2 else -1.0)
  # Semi-implicit integration of z'' + 2 ζ ω z' + ω² (z - target) = 0.
  for sub in range(4):
   speed[i]+=(omega*omega*(target-z[i])-.68*omega*speed[i])*.0125
   z[i]=clampf(z[i]+speed[i]*.0125,-4.0,4.0)
func begin_crash():
 crash=0.0
 debris.clear()
 var rng=RandomNumberGenerator.new()
 rng.seed=6192
 for i in range(96):
  var origin=Vector2(rng.randf_range(878,1400),rng.randf_range(486,529))
  var v=Vector2(rng.randf_range(-392,212),rng.randf_range(-280,-30))
  debris.append([origin,v,rng.randf_range(0,.36),rng.randf_range(-9,9),rng.randf_range(2,11)])
func update(dt,s):
 if crash>=0:crash=minf(DURATION,crash+dt)
 var moving=false
 var states=[s.heat,s.pump,s.drive]
 for i in range(3):
  var v=move_toward(toggles[i],float(states[i]),dt*7.0)
  if v!=toggles[i]:
   toggles[i]=v
   moving=true
 return moving
func collapse():
 return crash>=0 and crash<DURATION
func fall(index):
 if crash<0:return 0.0
 var u=maxf(0.0,crash-.11-(3-index)*.22)
 return minf([0,34,172,420][index],.5*9.81*95.0*u*u)

# Visual thermal inertia and impeller coast. No feedback into the simulation.
var embers=0.0
var rpm=0.0
var shaft=0.0
func equipment(s):
 var heat=s.furnace_kw()/680.0 if s.heat and s.supply(1) else 0.0
 embers=lerpf(embers,heat,1-exp(-s.DT/(.28 if heat else 1.45)))
 var target=4.0*s.pump_kw()/165.0 if s.pump and s.supply(2) else 0.0
 rpm=lerpf(rpm,target,1-exp(-s.DT/.36))
 shaft=fposmod(shaft+rpm*TAU*s.DT,TAU)
