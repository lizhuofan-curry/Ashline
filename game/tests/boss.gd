extends "res://tests/combat.gd"
func duel_run(capture=false):
 var d=g.freight.duel
 var phases=[]
 press(KEY_SPACE)
 for i in range(450):
  if not g.live:break
  if d.stage not in phases:
   phases.append(d.stage)
   if capture:await snap("phase"+str(d.stage))
  if d.attack=="电弧" and d.incoming==18:press(KEY_2)
  if d.boss==2 and d.attack=="齐射" and g.freight.f.notch==1:press(KEY_1)
  if d.incoming==6 and d.attack!="电弧" and not d.recharge:press(KEY_K)
  if not d.reload_ticks and not d.locked:press(KEY_J)
  if capture and d.age==70:await snap("interception")
  ticks(1)
 print("Fight ",d.variant," ",d.kit.label(d.kit)," ",phases," ",d.result," age=",d.age," hits=",d.impacts," shots=",d.shots," ",g.freight.f.reason)
 verify(phases==[1,2,3] and d.result=="击破"+d.variant,"three phases and win")
 verify(d.payout.size()==7 and d.payout[1]==36 and d.payout[4]==2+int(d.kit.gun==4),"payout")
func delivery(id):
 var n=g.atlas.n
 var initial=n.a.duplicate(true)
 press(KEY_ENTER)
 press(KEY_ENTER)
 if id==1:approach()
 else:
  press(KEY_SPACE)
  for k in range(1400):
   if not g.live:break
   ticks(1)
 if id==1:
  await snap("contract")
  await click("hunt")
 else:press(KEY_4)
 verify(g.freight.duel.boss==id and g.atlas.n.choice==2,"select hunt")
 await duel_run(id==1)
 verify(n.a==initial and n.read_file(path)==initial,"no early award")
 if id==1:
  await snap("winner")
  press(KEY_R)
  verify(n.a==initial and n.trip.boss==0 and n.choice==-1,"retry rollback")
  approach()
  press(KEY_4)
  await duel_run()
 var f=g.freight.f
 var bonus=n.trip.pay+36+(f.payload-f.TARGET[f.map])/10
 press(KEY_SPACE)
 if id==2:press(KEY_1)
 for k in range(3200):
  if not g.live:break
  if f.left()+9<=f.stopping():press(KEY_3)
  ticks(1)
 if g.panel=="net_dock":press(KEY_ENTER)
 print("Dock ",id," ",g.panel," ",f.reason," ",n.a.report)
 verify(f.success and n.a.tech.get("relics",0)==id and n.a.report.contains(n.Tech.RELICS[id]),"first reward")
 verify(n.a.cash==initial.cash+bonus and n.a.parts==initial.parts+3 and not n.complete(f),"single credit")
 verify(n.read_file(path)==n.a,"reward stored")
 await snap("dock"+str(id))
 press(KEY_ENTER)
 press(KEY_ESCAPE)
 press(KEY_N)
 verify(n.a.tech.get("relics",0)==id,"reward reload")
 press(KEY_L)
 press(KEY_H)
 press(KEY_1)
 var kit=g.freight.f.kit
 verify(kit.duration()==(27 if id==1 else 22) and is_equal_approx(kit.cooling(),1.2 if id==2 else 1.0),"active relic")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("boss-%d.dat"%Time.get_ticks_usec())
 spawn()
 var n=g.atlas.n
 var initial_train=g.s
 await snap("title16")
 await click("more")
 await click("bounty")
 await snap("bounty")
 await click("boss1")
 var d=g.freight.duel
 verify(d.boss==1 and d.target==2 and not g.live,"brief")
 await snap("armor")
 press(KEY_SPACE)
 await click("lock0")
 press(KEY_J)
 ticks(10)
 verify(not d.shots and d.hp[0]==8,"immune")
 press(KEY_SPACE)
 ticks(22)
 verify(d.age==10,"pause")
 press(KEY_SPACE)
 ticks(60)
 press(KEY_K)
 ticks(19)
 verify(d.blocks==2 and not d.impacts and d.volley==1,"double")
 press(KEY_R)
 d=g.freight.duel
 press(KEY_SPACE)
 ticks(62)
 press(KEY_K)
 ticks(27)
 verify(d.blocks==1 and d.impacts==1,"early guard")
 press(KEY_R)
 d=g.freight.duel
 press(KEY_SPACE)
 ticks(210)
 verify(d.result=="防线失守" and not d.payout[1],"loss")
 press(KEY_R)
 g.action("lock1")
 press(KEY_SPACE)
 for i in range(80):
  if not g.freight.duel.reload_ticks:press(KEY_J)
  ticks(1)
 verify(g.freight.duel.attack=="齐射" and not g.freight.duel.hp[1] and not g.freight.duel.impacts,"interrupt")
 press(KEY_ESCAPE)
 press(KEY_2)
 d=g.freight.duel
 press(KEY_SPACE)
 press(KEY_1)
 ticks(50)
 await snap("arc")
 press(KEY_K)
 ticks(18)
 verify(d.pulses==1 and d.drained==1.5 and d.heat==38,"arc pierces guard")
 for coast in [11,12]:
  press(KEY_R)
  d=g.freight.duel
  press(KEY_SPACE)
  press(KEY_1)
  ticks(68-coast)
  press(KEY_2)
  ticks(coast)
  verify(d.pulses==1 and d.evaded==int(coast==12),"exact isolation")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 verify(g.panel=="title" and not FileAccess.file_exists(path) and g.s==initial_train,"no practice save")
 # Select the red valley hunt from a real offer, then abandon it without settlement.
 g.atlas.enabled=true
 n.start_world(1)
 n.a.city=2
 n.target=3
 g.freight.f.decode(g.freight.f.STOCK[2])
 g.freight.start(g)
 approach()
 press(KEY_4)
 verify(g.freight.duel.boss==2,"valley opponent")
 await duel_run()
 press(KEY_ESCAPE)
 verify(n.a.tech.get("relics",0)==0 and not n.active,"abandon boss")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 press(KEY_L)
 for body in range(4):
  for gun in range(4):
   for id in [1,2]:
    g.action("node"+str(3*body))
    press(KEY_ENTER)
    g.action("node"+str(3*gun+1))
    press(KEY_ENTER)
    press(KEY_H)
    press(KEY_1 if id==1 else KEY_2)
    verify(g.freight.f.kit.body==body+1 and g.freight.f.kit.gun==gun+1,"kit")
    await duel_run()
    press(KEY_ESCAPE)
    press(KEY_ESCAPE)
    verify(g.panel=="tech","return")
 press(KEY_ESCAPE)
 for id in [1,2]:
  press(KEY_N)
  if g.panel=="net_map":g.action("new")
  g.atlas.seed_id=2
  press(KEY_ENTER)
  g.action("city"+str(id))
  if id==1:await snap("chart")
  await delivery(id)
  var bad=n.a.duplicate(true)
  bad.tech.relics=3
  verify(not n.valid(bad),"two trophies one day")
  bad.tech.relics=4
  verify(not n.valid(bad),"unknown trophy")
 var kit=g.freight.f.Tech.new()
 var both={"levels":[0,0,0,0],"points":4,"body":0,"gun":0,"relics":3}
 verify(kit.valid(both,2),"dual drops")
 kit.configure(both)
 verify(kit.duration()==27 and is_equal_approx(kit.cooling(),1.2),"combine drops")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Boss checks ",checks," failures=",errors)
 quit(int(errors>0))
