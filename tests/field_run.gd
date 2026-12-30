# Full 02 route from a new save, including two unblocked hits, fire, service and arrival.
extends "res://tests/combat.gd"
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 path=(folder if folder else "user://").path_join("real-repair-%d.dat"%Time.get_ticks_usec())
 spawn()
 var n=g.atlas.n
 press(KEY_N)
 press(KEY_RIGHT)
 press(KEY_ENTER)
 await click("city1")
 press(KEY_ENTER)
 press(KEY_ENTER)
 var f=g.freight.f
 var parts=n.a.parts
 approach()
 press(KEY_3)
 press(KEY_Q)
 press(KEY_Q)
 press(KEY_SPACE)
 var d=g.freight.duel
 for i in range(425):
  if not g.live:break
  if d.incoming==14 and d.volley and not d.recharge:press(KEY_K)
  if not d.reload_ticks and d.heat<55:press(KEY_J)
  ticks(1)
 print(d.result," ",d.impacts," ",f.damage.state)
 verify(d.result=="击退黑旗" and d.impacts==2 and f.damage.state==[0,2,0,1],"real battery hit")
 press(KEY_SPACE)
 press(KEY_C)
 await click("walk1")
 ticks(80)
 press(KEY_T)
 press(KEY_E)
 ticks(30)
 verify(f.damage.state[1]==1,"extinguished")
 press(KEY_E)
 ticks(40)
 verify(f.damage.state==[0,0,0,1] and f.damage.spare_delta==-1,"restored")
 verify(n.read_file(path).parts==parts,"no early settlement")
 press(KEY_C)
 press(KEY_SPACE)
 for i in range(2800):
  if not g.live:break
  if f.left()+9<=f.stopping():press(KEY_3)
  ticks(1)
 print(f.reason," ",n.a.report," ",n.a.fleet)
 verify(f.success and n.a.parts==parts+1 and n.a.fleet[2]==[0] and n.a.fleet[5]==[1],"one spare used, two gained")
 verify(n.read_file(path)==n.a and not n.complete(f),"durable exactly once")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Field checks ",checks," failures=",errors)
 quit(int(errors>0))
