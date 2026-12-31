extends RefCounted
const Lab=preload("res://src/combat/armory.gd")
const METAL=Color("223849")
const RED=Color("ff764e")
const PEARL=Color("f6edd9")
static func trace_round(g,a,b,t,c):
 var p=a.lerp(b,t)
 p.y-=36*4*t*(1-t)
 var q=a.lerp(b,maxf(t-.095,0))
 q.y-=36*4*maxf(t-.095,0)*(1.095-t)
 g.line(q.x,q.y,p.x,p.y,c,5)
 g.world.glow(g,p.x,p.y,59,44,Color(c,.87))
 g.draw_circle(p,4,Color.WHITE)
static func blast(g,p,count,c):
 if count<=0:return
 g.world.glow(g,p.x,p.y,125,95,Color(c,.91))
 if not g.motion:return
 for i in range(21):
  var dir=Vector2.from_angle(i*2.4)*(.6+.33*sin(i*7.7))
  var b=p+dir*(13-count)*10
  g.draw_line(b-dir*19,b,c if i%2 else PEARL,3)
static func gun(g,x,y,look,c):
 var p=Vector2(x,y)
 var end=p+p.direction_to(look)*58
 g.draw_line(p,end,g.INK,14)
 g.draw_line(p,end,c,5)
 g.draw_circle(p,19,g.INK)
 g.draw_circle(p,12,METAL)
 g.draw_circle(p,7,c)
 g.box(x-29,y+11,58,10,g.INK)
 return end
static func render(g,yard,d,scale):
 var f=yard.f
 var s=f.train
 var demo=g.saved_yard!=null
 var back="返回档案    Esc" if d.boss and demo else ("返回改装    Esc" if g.lab.testing_kit else ("退出练习    Esc" if demo else "回编组场    Esc"))
 var arc=d.attack=="电弧"
 var danger=d.incoming<=28 and not d.result
 var enemy=Vector2(d.nose()-100,238)
 var home=Vector2(1390-207*scale,495-(200 if d.kit.gun else 156)*scale)
 var victim=Vector2(1390-(155+350*(f.cars.size()-d.destination))*scale,495-115*scale)
 var goal=enemy-Vector2(212*d.aim,0)
 var look=goal if d.shell else enemy-Vector2(212*d.target,0)
 var kit=d.kit
 var tint=kit.COLOR[kit.gun] if kit.gun else g.ICE
 var shake=yard.motion.offset if g.motion else Vector2.ZERO
 home+=shake
 if g.motion:home-=home.direction_to(look)*yard.motion.recoil
 var muzzle=home+home.direction_to(look)*[58,60,80,86,67][kit.gun]
 if kit.gun:
  g.draw_set_transform(home,home.direction_to(look).angle(),Vector2(.34,-.34))
  Lab.weapon(g,kit.gun,tint)
  g.draw_set_transform(Vector2.ZERO)
 else:muzzle=gun(g,home.x,home.y,look,g.ICE)
 var turret=Vector2(enemy.x-212,201) if d.boss else gun(g,enemy.x-212,203,victim,RED if d.hp[1] else Color.SLATE_GRAY)
 for i in range(3):
  var p=enemy-Vector2(212*i,0)
  var x=p.x
  var alive=d.hp[i]>0
  var selected=i==d.target and alive and not d.result
  var accent=g.GOLD if selected else (PEARL if alive else g.PALE)
  if not alive:g.box(x-93,188,192,110,Color(g.INK,.66))
  g.box(x-84,115,168,57,g.INK)
  if selected:
   g.draw_rect(Rect2(x-84,115,168,57),accent,false,2)
   for j in [-1,1]:
    for k in [-1,1]:
     var q=p+Vector2(47*j,32*k)
     g.draw_line(q,q-Vector2(18*j,0),accent,3)
     g.draw_line(q,q-Vector2(0,14*k),accent,3)
   g.draw_circle(p,4,accent)
  g.mid(x,141,("◆  " if selected else "")+(d.module(i) if d.boss else d.MODULES[i])+("" if alive else "  ×"),17,accent)
  var size=142.0/d.hull[i]
  for h in range(d.hull[i]):g.box(x-71+size*h,153,size-3,6,accent if h<d.hp[i] else METAL)
  if alive:g.hits.append([Rect2(x-98,109,196,193),"lock"+str(i),g.panel])
 if d.guard>0:
  g.box(18,320,1404,167,Color(g.ICE,.16))
  for y in [320,486]:g.line(18,y,1422,y,g.ICE,4)
 if danger:
  var safe=(d.coast==12) if arc else d.guard>0
  var c=g.ICE if safe else RED
  var a=turret
  for i in range(0,30,2):
   g.draw_line(a.lerp(victim,i/30.0),a.lerp(victim,(i+1)/30.0),c,3)
  g.draw_arc(victim,42,0,TAU,36,c,3)
  if arc:
   for k in range(18):
    var t=k/18.0
    var u=(k+1)/18.0
    var offset=d.age*.31 if g.motion else 0
    g.draw_line(a.lerp(victim,t)+Vector2(0,11*sin(17*k+offset)),a.lerp(victim,u)+Vector2(0,11*sin(17*(k+1)+offset)),g.ICE,3)
  g.box(victim.x-76,440,152,39,g.INK)
  g.mid(victim.x,466,("已隔离" if safe else "电弧  %.2f s"%(d.incoming*.05)) if arc else ("防御中" if d.guard else "锁定  %.2f s"%(d.incoming*.05)),18,c)
 if d.shell:trace_round(g,muzzle,goal,clampf(1-(d.shell-g.phase/.05)/9.0,0,1),tint)
 if d.enemy_flash and not arc:trace_round(g,turret,victim,clampf(1-(d.enemy_flash-g.phase/.05)/10.0,0,1),RED)
 if g.motion:yard.motion.render(g,d,f,scale)
 else:
  blast(g,goal,d.sparks,g.GOLD)
  blast(g,victim,d.burst,RED)
 if d.shell>6:
  blast(g,muzzle,d.shell,g.GOLD)
  if g.motion:
   var dir=home.direction_to(look)
   var normal=dir.orthogonal()
   var length=(d.shell-6)*24
   for j in [-1,0,1]:
    g.draw_colored_polygon(PackedVector2Array([muzzle-normal*12,muzzle+dir.rotated(.36*j)*length,muzzle+normal*12]),Color(1,.76,.34,.81))
   g.draw_line(muzzle,muzzle+dir*length*.68,Color.WHITE,7)
 g.box(0,0,1440,98,g.INK)
 g.box(0,94,1440,4,METAL)
 g.box(0,94,1440*(1-d.age/float(d.LIMIT)),4,RED)
 g.box(41,23,6,50,RED)
 g.text(63,38,(d.variant+"   /   "+d.PHASE[d.stage]) if d.boss else ("练习" if demo else "黑旗")+"  /  "+d.variant,17,RED)
 g.text(62,75,"%.1f s"%((d.age if d.result else d.LIMIT-d.age)*.05),28,PEARL)
 g.text(258,36,"交火结束" if d.result or f.reason else "敌方%s    /    %.2f s"%[d.attack,d.incoming*.05],18,RED if danger else g.PALE)
 for j in range(16):g.box(258+16*j,57,13,10,(RED if danger else g.GOLD) if not d.result and j<ceil(16.0*d.incoming/d.cycle_ticks) else METAL)
 g.text(555,36,"车速    /    风暴余时",17,g.PALE)
 g.text(555,73,"%.1f m/s    ·    %.1f s"%[s.v,f.time_left()],23,PEARL)
 g.text(848,36,"线路警戒    /    车钩 %d%%"%roundi(100*f.ratio),17,g.RED if f.ratio>1 else g.PALE)
 g.text(848,73,"已通过落石区" if f.passed else ("装甲防护" if f.shield else "%d m 后限速 %d m/s"%[ceil(f.ROCK[f.map]-s.x),f.SAFE[f.map]]),21,RED if not f.passed and not f.shield and s.v>=f.SAFE[f.map] else g.ICE)
 g.pad(1182,24,213,48,back,"edit")
 g.box(0,514,1440,296,g.INK)
 if d.result or f.reason:
  g.hits.clear()
  g.text(47,581,f.reason if f.reason else d.result,30 if f.reason else 35,g.GOLD)
  g.text(45,638,"射击 %d 次     /     拦截 %d 次     /     规避 %d 次     /     中弹 %d 次"%[d.shots,d.blocks,d.evaded,d.impacts],22,g.PALE)
  if d.result:
   g.text(45,696,("练习模拟    ·    不写入存档" if demo else "到站结算")+"    /    铁路币 %+d    零件 %+d    全员健康 %+d"%[d.payout[1],d.payout[4],d.payout[5]],21,g.ICE)
  if f.damage.damaged() and not demo:g.text(45,751,"车厢受损    /    恢复行车后进入抢修，或预览尾厢脱钩",19,g.RED)
  if d.boss and d.payout and d.payout[1]>0:
   g.text(521,581,("练习预览    /    " if demo else ("已持有    /    " if kit.relics&d.boss else "交付后获得    /    "))+kit.RELICS[d.boss]+"   ·   "+kit.REWARDS[d.boss],19,g.GOLD)
  if demo:g.text(46,746,kit.label(kit)+"    /    仅练习，不消耗研发点",18,g.GOLD)
  g.pad(1053,580,339,62,"再练一次    R" if demo else "继续驾驶    空格","go",true)
  g.pad(1053,673,339,49,back if demo else "放弃本段    Esc","edit")
  return
 var msg="打掉牵引机即可击退    ·    炮塔受损减慢齐射    ·    断电后伤害翻倍"
 if d.status_ticks:msg=d.status
 if danger:msg="拦截已开启" if d.guard else ("立即拦截" if not d.recharge and d.incoming<=20 else "敌炮锁定    /    改变速度 %.1f m/s 可规避"%kit.dodge())
 if not g.live:msg="已暂停    /    恢复行车    ·    可预选目标与挡位" if d.age else "开战后瞄准牵引机开火，敌炮倒计时低于 1 秒时拦截"
 if d.boss:
  msg=d.status if d.status_ticks else d.objective()
  if danger:msg=d.advice()
  if not g.live:
   msg="已暂停    /    恢复行车    ·    "+msg if d.age else "开战后切换目标，开火破盾    ·    "+("首发前 0.4 秒拦截，连挡两炮" if d.boss==1 else "电弧前切至滑行至少 0.6 秒")
 var immune=d.boss>0 and d.target==0 and d.hp[2]>0
 var ready=not immune and not d.locked and not d.reload_ticks and s.remaining()>=kit.ENERGY[kit.gun]
 var step_hint=g.Practice.cue(g)
 if step_hint:msg=step_hint[1]
 yard.console.frame(g,msg,RED if danger and not (d.coast==12 if arc else d.guard>0) else g.GOLD)
 yard.console.combat(g,d,ready,immune,danger,arc)
 yard.console.controls(g,f,d)
