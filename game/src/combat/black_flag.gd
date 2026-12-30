extends RefCounted
# One encounter per accepted freight leg. Integer counters use the 50 ms train tick.
const DT=.05
const LIMIT=420
const MODULES=["牵引机","炮塔","电源"]
const MAX_HP=[7,2,2]
var boss=0
var stage=0
var attack="齐射"
var coast=0
var kit
var insulated=false
var recovered=false
var hp=MAX_HP.duplicate()
var hull=MAX_HP.duplicate()
var variant="游猎型"
var interval=72
var cycle_ticks=72
var age=0
var target=0
var heat=0.0
var locked=false
var reload_ticks=0
var guard=0
var recharge=0
var incoming=72
var volley=0
var impacts=0
var injuries=0
var blocks=0
var shots=0
var gap=0.0
var enemy_v=0.0
var armor=false
var result=""
var payout=[]
var status=""
var status_ticks=0
var shell=0
var aim=0
var sparks=0
var burst=0
var destination=0
var aim_speed=0.0
var evaded=0
var enemy_flash=0
func begin(f):
 kit=f.kit
 insulated=kit.body==1 and kit.enhanced
 enemy_v=f.train.v
 armor=f.shield
 if f.map==1:
  variant="重甲型"
  hp[0]=9
  hull[0]=9
 elif f.map==2:
  variant="突袭型"
  interval=56
  cycle_ticks=interval
  incoming=interval
func nose():
 return 960+gap*14.64
func select(i):
 if hp[i]>0:target=i
func cycle():
 for i in range(1,4):
  var m=(target+i)%3
  if hp[m]>0:
   target=m
   return
func say(msg):
 status=msg
 status_ticks=26
func protect(g):
 if recharge>0:
  say("防御装置正在复位")
  return
 guard=kit.duration()
 recharge=kit.recharge()
 g.sound(1)
func fire(g):
 if locked or reload_ticks>0:
  say("炮管过热，等待散热" if locked else "正在装填")
  return
 if g.s.remaining()<kit.ENERGY[kit.gun]:
  say("余电不足，无法开火")
  return
 g.s.used+=kit.ENERGY[kit.gun]
 shots+=1
 aim=target
 shell=9
 reload_ticks=kit.LOAD[kit.gun]
 heat=minf(100,heat+kit.HEAT[kit.gun])
 if heat>=90:locked=true
 status_ticks=0
 g.freight.motion.fire(g,kit.gun)
 g.machinery.cue("shot",g.gain(),[1.0,.88,1.22,.72,.94][kit.gun])
func damage_for(i):
 return kit.firepower(i)*(2 if not hp[2] else 1)
func hit(g):
 hp[aim]=maxi(0,hp[aim]-damage_for(aim))
 sparks=9
 if hp[aim]==0:
  module_down(aim)
  if aim!=0 and kit.gun==4:
   recovered=true
   say("已回收部件    /    到站额外 +1 零件")
  if aim!=0 and kit.body==3 and kit.enhanced:
   heat=maxf(0,heat-45)
   locked=false
  if target==aim:cycle()
 g.freight.motion.burst(g,true,aim,1 if hp[aim]==0 else 0)
 g.machinery.cue("break" if hp[aim]==0 else "plate",g.gain())
func module_down(i):
 say(["牵引中断","炮塔损毁，敌方射速降低","电源击穿，后续伤害翻倍"][i])
func resolve(g,why):
 var won=why=="击退黑旗"
 var bonus=(36 if boss else 18) if won else 0
 if boss and won:
  why="击破"+variant
  g.atlas.n.trip.trophy=boss
 result=why
 var damage=injuries+(12 if why=="防线失守" else 0)
 payout=[why,bonus,0,0,(2 if boss and won else int(won))+int(recovered),-damage,0]
 g.atlas.n.trip.battle=payout.duplicate()
 g.live=false
 g.phase=0
 g.sound(2 if bonus>0 else 3)
func step(g,f):
 if result:return
 age+=1
 var chamber=reload_ticks==1
 cooldown()
 if chamber:g.machinery.cue("load",g.gain()*.46)
 # Longitudinal motion in the player's reference frame, metres and seconds.
 var v=f.train.v
 var command=clampf(v-gap*.46+3.3*sin(age*.021),0,16.0)
 var next=move_toward(enemy_v,command,.95*DT)
 gap+=((enemy_v+next)*.5-v)*DT
 enemy_v=next
 if gap>22:
  gap=22
  enemy_v=minf(v,enemy_v)
 if shell>0:
  shell-=1
  if shell==0:hit(g)
 if hp[0]<=0:
  resolve(g,"击退黑旗")
  return
 if gap< -22:
  resolve(g,"甩脱追兵")
  return
 if boss:coast=mini(12,coast+1) if f.notch==1 else 0
 incoming-=1
 if incoming==28:
  aim_speed=v
  destination=(volley*3+1)%(f.cars.size()+1)
  g.sound(5)
 if incoming==10:
  enemy_flash=9
  g.machinery.cue("arc" if attack=="电弧" else "shot",g.gain()*.68,.83)
 if incoming==0:
  var old_blocks=blocks
  var old_hits=impacts
  impact(g,f)
  if blocks>old_blocks:
   g.freight.motion.burst(g,false,destination,3)
   g.machinery.cue("guard",g.gain())
  elif impacts>old_hits:g.freight.motion.burst(g,false,destination,2)
  next_attack(f)
 if impacts>=3:
  resolve(g,"防线失守")
 elif age>=LIMIT or f.train.x>=.70*f.train.route[5]:
  resolve(g,"脱离交火")
func impact(g,f):
 if guard>0:
  blocks+=1
  say("拦截成功")
  g.sound(1)
 elif absf(f.train.v-aim_speed)>=kit.dodge():
  evaded+=1
  say("变速规避成功")
  g.sound(0)
 elif insulated:
  insulated=false
  blocks+=1
  say("应急隔舱吸收了本次命中")
  g.sound(1)
 else:
  impacts+=1
  burst=12
  injuries+=4 if f.shield else 8
  f.damage.strike(f,destination)
  say(f.damage.alert)
  g.machinery.cue("break",g.gain(),.85)
func next_attack(_f):
 volley+=1
 incoming=interval+(0 if hp[1] else 54)+[0,9,-5][volley%3]
 cycle_ticks=incoming
func cooldown():
 reload_ticks=maxi(0,reload_ticks-1)
 recharge=maxi(0,recharge-1)
 guard=maxi(0,guard-1)
 status_ticks=maxi(0,status_ticks-1)
 sparks=maxi(0,sparks-1)
 enemy_flash=maxi(0,enemy_flash-1)
 burst=maxi(0,burst-1)
 heat=maxf(0,heat-(.85 if locked else .52)*kit.cooling())
 if heat<=30:locked=false
