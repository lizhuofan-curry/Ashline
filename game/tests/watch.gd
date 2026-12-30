extends "res://tests/repair.gd"
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("watch-%d.dat"%Time.get_ticks_usec())
 spawn()
 var main=g.atlas.n
 press(KEY_V)
 var n=g.atlas.n
 var f=g.freight.f
 var w=n.watch
 verify(w.team.size()==2 and w.team[1].id==2 and f.damage.state[0]==2,"crew in drill")
 await snap("drill")
 await click("watch")
 verify(g.panel=="net_watch" and not g.live,"open manifest")
 await click("crew1")
 await click("car0")
 var p=w.team[1]
 verify(p.dest==0 and p.task==w.FIRE and w.occupied(1),"order")
 ticks(100)
 verify(p.pos==3 and p.work==0 and p.hp==100,"paused")
 press(KEY_1)
 press(KEY_TAB)
 press(KEY_1)
 verify(w.team[0].task==w.REST,"no duplicate post")
 press(KEY_TAB)
 press(KEY_U)
 press(KEY_X)
 press(KEY_ENTER)
 verify(g.panel=="net_release" and f.cars.size()==3,"no cutting off crew")
 press(KEY_ESCAPE)
 press(KEY_U)
 press(KEY_SPACE)
 var t=g.s.t
 ticks(80)
 verify(g.s.t==t+20 and p.pos<3 and p.pos>2 and p.work==0,"quarter speed walk")
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 ticks(20)
 verify(not g.live and g.s.t==t+20,"focus loss")
 press(KEY_T)
 press(KEY_SPACE)
 ticks(54)
 await snap("walking")
 ticks(70)
 print("Arrival ",p,"  ",f.damage.temp)
 await snap("fire")
 verify(p.hp<100 and p.work>0 and f.damage.state[0]==2,"heat exposure")
 press(KEY_U)
 press(KEY_SPACE)
 for i in range(120):
  if f.damage.state[0]!=2:break
  ticks(1)
 verify(p.smoke==w.SMOKE_LIMIT and w.rate(p,f)<1.2,"smoke penalty")
 verify(f.damage.state[0]==1 and p.task==w.FIX and f.damage.leak==90,"extinguish in cab")
 press(KEY_U)
 press(KEY_SPACE)
 ticks(35)
 await snap("repair")
 for i in range(160):
  if f.damage.state[0]==0:break
  ticks(1)
 verify(f.damage.state[0]==0 and f.damage.leak==0 and f.damage.spare_delta==-1 and w.repairs==2 and p.task==w.WATCH,"repair once")
 print("Repair ",p," time ",(g.s.t-t)*.05)
 var tired=p.tired
 var hp=p.hp
 await click("aid")
 verify(p.task==w.AID and w.kit and w.occupied(1),"return first")
 ticks(55)
 await snap("evacuate")
 ticks(395)
 print("Recovery ",p," kit ",w.kit)
 verify(p.smoke==0,"aid clears smoke")
 verify(p.hp>hp and not w.kit and p.task==w.REST and p.tired<tired and not w.occupied(1),"aid and rest")
 await snap("safe")
 press(KEY_H)
 verify(p.task==w.REST,"no double aid")
 press(KEY_C)
 verify(g.panel=="net_inside","manual")
 await snap("inside")
 press(KEY_U)
 press(KEY_U)
 press(KEY_R)
 w=g.atlas.n.watch
 f=g.freight.f
 verify(w.kit and w.repairs==0 and w.team[1].hp==100 and w.team[1].tired==0,"retry rollback")
 press(KEY_U)
 press(KEY_TAB)
 press(KEY_1)
 press(KEY_T)
 press(KEY_SPACE)
 p=w.team[1]
 p.hp=13
 ticks(145)
 verify(p.task==w.REST and p.hp<=12 and p.dest==3,"injured retreat")
 press(KEY_1)
 verify(p.task==w.REST,"injured protected")
 p.hp=100
 p.tired=95
 press(KEY_1)
 verify(p.task==w.REST,"exhausted protected")
 press(KEY_U)
 press(KEY_R)
 press(KEY_X)
 press(KEY_ENTER)
 w=g.atlas.n.watch
 verify(w.team[1].pos==2 and w.team[1].dest==2,"renumber after detach")
 press(KEY_ESCAPE)
 verify(g.panel=="title" and g.atlas.n==main and not FileAccess.file_exists(path),"isolated")
 # Main-line trip with a third crew member and real settlement.
 press(KEY_N)
 press(KEY_ENTER)
 var a=main.a
 press(KEY_M)
 await click("hire3")
 verify(main.living()==3 and a.parts==1,"recruit doctor")
 press(KEY_ESCAPE)
 press(KEY_ENTER)
 press(KEY_ENTER)
 w=main.watch
 f=g.freight.f
 var old=a.duplicate(true)
 press(KEY_U)
 press(KEY_1)
 press(KEY_TAB)
 press(KEY_2)
 verify(w.team[0].task==w.SORT and w.team[1].task==w.WATCH,"separate assignments")
 await snap("roster")
 press(KEY_T)
 press(KEY_SPACE)
 ticks(160)
 await snap("sorting")
 verify(w.team[0].work>0 and w.team[1].pos==1,"simultaneous")
 press(KEY_U)
 press(KEY_R)
 verify(a==old and not w.sorted_cargo and w.team[0].task==w.REST,"discard on retry")
 press(KEY_U)
 press(KEY_1)
 press(KEY_U)
 press(KEY_SPACE)
 for i in range(3100):
  if g.panel=="net_event":
   press(KEY_1)
   press(KEY_SPACE)
  if not g.live:break
  if not f.passed and g.s.v>12.6 and f.notch==0:press(KEY_2)
  if f.left()+9<=f.stopping():press(KEY_3)
  ticks(1)
 print("Settlement ",a.report," fatigue ",a.fatigue," parts ",a.parts)
 verify(f.success and a.city==1 and a.parts==2 and a.report.contains("分拣"),"reward")
 verify(a.hp[0]==96 and a.fatigue[0]>0 and a.fatigue[2]==0 and main.read_file(path)==a,"persist fatigue")
 if g.panel=="net_dock":press(KEY_ENTER)
 await snap("report")
 press(KEY_ENTER)
 press(KEY_M)
 await snap("station")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 press(KEY_N)
 press(KEY_ENTER)
 press(KEY_ENTER)
 verify(main.watch.team[0].tired==a.fatigue[0] and main.watch.team[0].hp==96,"reload")
 press(KEY_U)
 await snap("next")
 # Force a fault with one part reserved for the upcoming roadblock.
 var reserve=main.a.parts
 main.a.parts=1
 main.trip.event=2
 main.choice=-1
 f.damage.strike(f,0)
 w.team[0].pos=0.
 w.team[0].tired=0
 w.order(g,0,0)
 for i in range(200):w.tick(g)
 verify(w.team[0].work==0 and f.damage.spare_delta==0,"protect reserved part")
 main.a.parts=reserve+2
 g.onboard.fixing=0
 g.panel="net_inside"
 for i in range(200):w.tick(g)
 verify(w.team[0].work==0 and f.damage.spare_delta==0,"manual lock")
 g.onboard.stop()
 g.panel="net_watch"
 for i in range(200):w.tick(g)
 verify(f.damage.spare_delta==-1 and f.damage.state[0]==0,"resume after lock")
 # Dedicated edge cases use copies, never overwrite the test trip.
 var lab=preload("res://src/world/network.gd").new()
 lab.start_world(1)
 lab.a.hp[2]=61
 lab.a.smoke=4
 lab.watch.begin(lab.a,f)
 verify(lab.watch.team[1].smoke==3,"chronic smoke loaded")
 lab.watch.finish(lab.a)
 verify(lab.a.smoke==4 and lab.valid(lab.a),"smoke carried")
 verify(lab.staff("clinic") and lab.a.smoke==0 and lab.a.hp[2]==86,"station treatment")
 lab.a.smoke=2
 verify(not lab.valid(lab.a),"no smoke for absent crew")
 lab.a.smoke=4
 lab.a.hp[2]=1
 lab.shift()
 verify(lab.a.smoke==0 and lab.valid(lab.a),"clear lost members")
 var legacy=a.duplicate(true)
 legacy.erase("fatigue")
 legacy.erase("smoke")
 verify(main.valid(legacy),"0.18 valid")
 for bad in [[100],null,"",[-1,0,0,0,0],[0,101,0,0,0],[false,0,0,0,0]]:
  legacy.fatigue=bad
  verify(not main.valid(legacy),"invalid fatigue")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Watch checks ",checks," failures=",errors)
 quit(int(errors>0))
