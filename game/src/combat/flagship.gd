extends "res://src/combat/black_flag.gd"
# Phase changes affect future wind-ups only. Committed shots keep their clock.
const PHASE=["","Ⅰ  破盾","Ⅱ  突入","Ⅲ  过载"]
const GUN=["","双联炮","弧光塔"]
var pulses=0
var drained=0.0
func begin(f):
 super.begin(f)
 variant=kit.BOSSES[boss]
 stage=1
 hull=[8 if boss==1 else 10,3,3 if boss==1 else 2]
 hp=hull.duplicate()
 target=2
 interval=76 if boss==1 else 68
 schedule(special(),interval)
func special():
 return "双发" if boss==1 else "电弧"
func schedule(kind,ticks):
 attack=kind
 incoming=ticks
 cycle_ticks=ticks
func module(i):
 return ["核心",GUN[boss],"护盾机"][i]
func damage_for(i):
 if i==0 and hp[2]:return 0
 return kit.firepower(i)*(2 if stage==3 and i==0 else 1)
func fire(g):
 if target==0 and hp[2]:
  say("核心有护盾    /    Q 切换到护盾机")
  return
 super.fire(g)
func module_down(i):
 if i==2:
  stage=2
  say("护盾瓦解    /    核心已暴露")
 elif i==1:
  # The current salvo has already left the turret at ten ticks.
  if incoming>10 and attack!="齐射":
   schedule("齐射",incoming+42)
  say("副武器损毁    /    后续特殊攻击取消")
 else:say("核心停机")
func hit(g):
 super.hit(g)
 if stage==2 and hp[0]*2<=hull[0]:
  stage=3
  say("核心过载    /    弱点伤害翻倍，敌方加速装填")
  g.sound(5)
func impact(g,f):
 if attack!="电弧":
  super.impact(g,f)
  return
 pulses+=1
 if coast==12:
  evaded+=1
  say("电弧已泄放    /    按 1 恢复牵引，留意限速与站台距离")
  g.sound(1)
 else:
  var loss=minf(1.5,f.train.remaining())
  f.train.used+=loss
  drained+=loss
  burst=12
  heat=minf(100,heat+38)
  if heat>=90:locked=true
  say("电弧灼烧    /    −%.1f kWh    炮温 +38%%"%loss)
  g.freight.motion.burst(g,false,destination,3)
  g.machinery.cue("arc",g.gain(),.72)
func next_attack(f):
 if attack=="双发" and hp[1]:
  schedule("追射",13)
  aim_speed=f.train.v
  destination=(destination+1)%(f.cars.size()+1)
  return
 volley+=1
 var mode=special() if hp[1] and (stage==3 or volley%2==0) else "齐射"
 schedule(mode,interval+(0 if hp[1] else 42)-(20 if stage==3 else 0))
func advice():
 if attack=="电弧":
  return "已隔离    /    保持滑行至电弧消散" if coast==12 else "电弧穿透拦截    /    按 2 连续滑行 0.6 秒    ·    %d%%"%roundi(coast*100/12.0)
 if guard:return "拦截生效    /    剩余 %.2f 秒"%(guard*.05)
 if attack=="双发" and not recharge:
  return "现在按 K    /    连挡两发" if incoming<kit.duration()-13 else "双发间隔 0.65 秒    /    等到最后 %.2f 秒按 K"%((kit.duration()-14)*.05)
 if recharge:return "拦截复位中    /    变速 %.1f m/s 规避"%kit.dodge()
 return "现在按 K 拦截"
func objective():
 if stage==1:return "先打护盾机    /    核心暂时无敌"
 if stage==2:return "击毁核心    /    打掉副武器可停止特殊攻击"
 return "过载    /    核心受伤翻倍，下一轮装填缩短 1 秒"
