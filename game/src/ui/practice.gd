extends RefCounted
# Advice is derived from actual damage, orders and readiness. No tutorial
# timers and no hidden changes to the simulation or the player's inventory.
static func rescue(g):
 var f=g.freight.f
 var w=g.atlas.n.watch
 if f.reason or f.damage.removed:return []
 var slot=f.damage.state.find(2)
 if slot<0:slot=f.damage.state.find(1)
 var in_cab=g.panel=="freight"
 if slot<0:
  if not in_cab:return ["leave","抢修完成，返回驾驶台准备进站"]
  return [] if g.live else ["go","抢修完成，继续行车，在青色站台区内停稳"]
 var role="灭火" if f.damage.state[slot]==2 else "抢修"
 var goal="%02d 号车厢"%[slot+1]
 for member in w.team:
  if member.dest!=slot or member.task not in [w.FIRE,w.FIX,w.WATCH]:continue
  var name_=g.atlas.n.NAMES[member.id]
  if member.task==w.FIX and g.onboard.spares(g)<1:
   return ["inside","缺少零件，进入车厢拆件补给"]
  if not g.live:
   return ["go" if in_cab else "resume",name_+" 已接令，"+("继续行车" if in_cab else "选择恢复行车")+"后开始"+role]
  if w.moving(member):return ["",name_+" 正赶往"+goal+"，保持行车"]
  return ["",name_+" 正在"+role+("，灭火后会自动抢修" if role=="灭火" else "，修复后返回驾驶台")]
 if in_cab:return ["watch",goal+("起火" if role=="灭火" else "受损")+"，打开乘员调度派人"+role]
 for i in range(w.team.size()):
  var person=w.team[i]
  if person.id==2 and person.hp>12 and person.tired<90 and person.task==w.REST and w.selected!=i:
   return ["crew"+str(i),"先选 "+g.atlas.n.NAMES[person.id]+"，"+role+"速度更快"]
 return ["car"+str(slot),"选择"+goal+"，派"+g.atlas.n.NAMES[w.team[w.selected].id]+"去"+role]

static func combat(g):
 var d=g.freight.duel
 if d.boss or d.result or g.freight.f.reason:return []
 if not g.live:
  if d.age:return ["go","继续交火，击破牵引机即可获胜"]
  return ["go","先开战，再向牵引机开火，击破它就能获胜"]
 if d.incoming<=20 and not d.guard and not d.recharge:return ["guard","敌炮即将命中，立即拦截"]
 if d.incoming<=28 or d.status_ticks:return []
 if not d.shots and not d.locked and not d.reload_ticks:return ["fire","开火攻击"+d.MODULES[d.target]+"，留意上方敌炮倒计时"]
 if d.locked:return ["","炮温过高，等待散热后再开火"]
 return []

static func cue(g):
 if g.saved_yard==null or g.panel not in ["net_watch","freight"]:return []
 var f=g.freight.f
 if g.freight.duel!=null:return combat(g)
 if g.panel=="freight" and (f.left()<=f.stopping()+35 or f.ratio>1):return []
 if g.panel=="net_watch" and f.left()<=f.stopping()+10:return ["leave","立即返回驾驶台，准备制动"]
 return rescue(g)

static func highlight(g):
 if g.pad_active or g.nav.keyboard:return
 var step=cue(g)
 if not step or not step[0]:return
 for h in g.hits:
  if h[2]!=g.panel or h[1]!=step[0]:continue
  var rect=h[0].grow(2)
  g.draw_rect(rect,g.INK,false,7)
  g.draw_rect(rect,g.GOLD,false,3)
  var p=rect.position
  for i in range(4):g.box(p.x+6+i*5,p.y-4,4,8,g.GOLD)
  return
