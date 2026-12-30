extends "res://tests/combat.gd"
const Tech=preload("res://src/combat/research.gd")
func confirm(i):
 g.action("node"+str(i))
 press(KEY_ENTER)
func profiles():
 var t=g.lab.data
 for i in range(4):
  for j in range(4):
   confirm(3*i)
   confirm(3*j+1)
   press(KEY_B)
   var f=g.freight.f
   var d=g.freight.duel
   verify(d.kit.body==i+1 and d.kit.gun==j+1 and d.kit.enhanced,"mix")
   verify(f.capacity==[26.0,24.0,24.5,23.5][i] and f.mass==(223 if i==0 else 219),"curve")
   verify(is_equal_approx(f.available,1298.0 if i==1 else 1100.0),"power")
   verify(d.kit.dodge()==(.6 if i==1 else 1.1),"dodge")
   var charge=g.s.remaining()
   press(KEY_Q)
   press(KEY_SPACE)
   press(KEY_J)
   verify(is_equal_approx(g.s.remaining(),charge-Tech.ENERGY[j+1]),"energy")
   verify(d.reload_ticks==Tech.LOAD[j+1] and d.heat==Tech.HEAT[j+1],"gun")
   ticks(9)
   verify(d.hp[1]==[0,1,0,1][j],"turret")
   if i==2 and j==2:verify(d.heat<10,"vent")
   if i==j:await snap("battle"+str(i))
   if j==3:
    ticks(12)
    press(KEY_J)
    ticks(9)
    verify(d.recovered,"salvage")
   ticks(72-d.age)
   verify(d.impacts==int(i!=0),"first shield")
   press(KEY_K)
   verify(d.guard==(32 if not i else 22) and d.recharge==(80 if not i else 104),"guard")
   press(KEY_ESCAPE)
   verify(g.panel=="tech" and g.lab.data==t,"return from practice")
 print("Mixed kits 16")
func delivery():
 var f=g.freight.f
 press(KEY_SPACE)
 for k in range(3300):
  if g.panel=="net_event":
   press(KEY_1)
   press(KEY_SPACE)
  if not g.live:break
  if not f.shield and not f.passed and g.s.v>=f.SAFE[f.map]-.3 and f.notch==0:press(KEY_2)
  if f.left()+9<=f.stopping():press(KEY_3)
  ticks(1)
 if g.panel=="net_dock":press(KEY_ENTER)
 verify(f.success and g.panel=="net_report","delivery")
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("research-%d.dat"%Time.get_ticks_usec())
 spawn()
 var n=g.atlas.n
 await snap("title15")
 await click("more")
 await click("lab")
 verify(g.panel=="tech" and g.lab.demo,"test room")
 await snap("lab")
 await profiles()
 press(KEY_R)
 verify(g.lab.data.body==0 and g.lab.data.gun==0,"factory")
 press(KEY_ESCAPE)
 verify(not FileAccess.file_exists(path) and g.panel=="title","demo isolation")
 press(KEY_N)
 press(KEY_ENTER)
 await snap("map15")
 await click("lab")
 verify(not g.lab.demo and n.a.tech==Tech.initial(),"first day")
 await snap("research")
 await click("node10")
 await click("install")
 verify(n.a.tech.points==4 and g.lab.note.contains("前置"),"tier lock")
 press(KEY_LEFT)
 press(KEY_ENTER)
 verify(n.a.tech.body==4 and n.a.tech.points==2,"unlock")
 press(KEY_ENTER)
 verify(n.a.tech.points==2,"equip free")
 confirm(10)
 verify(n.a.tech.gun==4 and n.a.tech.points==0,"workshop gun")
 confirm(11)
 verify(g.lab.note.contains("不足") and n.a.tech.levels[3]==2,"budget")
 await snap("budget")
 var snapshot=n.a.duplicate(true)
 await click("range")
 var d=g.freight.duel
 verify(d.kit.gun==4 and not d.kit.enhanced,"station practice")
 press(KEY_Q)
 press(KEY_Q)
 press(KEY_SPACE)
 fight()
 print("Range ",d.result," ",d.payout)
 verify(d.payout[4]==2 if d.result=="击退黑旗" else d.payout[4]==1,"one recovery")
 press(KEY_R)
 verify(g.freight.duel.kit.gun==4,"retry retains kit")
 press(KEY_ESCAPE)
 verify(g.panel=="tech" and n.a==snapshot and n.read_file(path)==snapshot,"trial isolation")
 press(KEY_ESCAPE)
 press(KEY_ENTER)
 await snap("yard15")
 press(KEY_ENTER)
 var f=g.freight.f
 verify(f.kit.body==4 and f.kit.gun==4 and f.capacity==23.5,"carry")
 press(KEY_R)
 verify(n.a==snapshot and f.capacity==23.5,"retry no stacking")
 await delivery()
 print("Production ",n.a.report)
 verify(n.a.parts==4 and n.a.tech.points==2 and n.read_file(path)==n.a,"reward")
 verify(not n.complete(f) and n.a.tech.points==2,"once")
 await snap("income")
 press(KEY_ENTER)
 press(KEY_L)
 confirm(0)
 verify(n.a.tech.body==1 and n.a.tech.gun==4 and n.a.tech.points==0,"formal mix")
 await snap("mixed")
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 press(KEY_N)
 verify(n.a.tech.body==1 and n.a.tech.gun==4,"reload")
 var bad=n.a.duplicate(true)
 bad.tech.gun=3
 verify(not n.valid(bad),"locked gun")
 bad.tech.gun=4
 bad.tech.points=99
 verify(not n.valid(bad),"bad points")
 n.start_world(1)
 n.a.step=2
 n.a.journal=["A","B"]
 n.a.tech={"points":1,"levels":[0,0,0,3],"body":4,"gun":4}
 n.target=1
 if n.link(1)==n.closed():n.a.embargo=2
 g.atlas.select_job(g)
 press(KEY_ENTER)
 var fuel=n.a.fuel-n.trip.fuel
 await delivery()
 print("Refine ",n.a.report," fuel=",n.a.fuel," remaining=",g.s.remaining())
 verify(n.a.fuel==fuel+1 and n.a.report.contains("油"),"refine")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Research checks ",checks," failures=",errors)
 quit(int(errors>0))
