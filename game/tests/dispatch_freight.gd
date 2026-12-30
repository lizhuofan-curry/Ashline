extends SceneTree
var g
var dir=""
var render=false
var checks=0
var fails=0
func _initialize():
 run.call_deferred()
func verify(ok,why):
 checks+=1
 if not ok:
  fails+=1
  push_error(why)
func key(k):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=k
 g._input(e)
func click(id):
 g.queue_redraw()
 await process_frame
 await process_frame
 for target in g.hits:
  if target[1]!=id:continue
  var e=InputEventMouseButton.new()
  e.pressed=true
  e.button_index=MOUSE_BUTTON_LEFT
  e.position=target[0].get_center()
  root.push_input(e,true)
  e.pressed=false
  root.push_input(e,true)
  return
 verify(false,"missing "+id)
func snap(label):
 if not render:return
 g.queue_redraw()
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(dir.path_join(label+".png"))
func run():
 dir=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and dir!=""
 var path=(dir if dir else "user://").path_join("test-freight-%d.ini"%Time.get_ticks_usec())
 g=load("res://main.tscn").instantiate()
 g.record_path=path+".rec"
 g.freight.file=path
 g.start_title=true
 g.testing=true
 root.add_child(g)
 g.set_process(false)
 var f=g.freight.f
 await snap("menu")
 key(KEY_F)
 verify(g.panel=="works","menu")
 await snap("works")
 await click("save0")
 await click("add1")
 verify(f.cars[1][0]==1,"add motor")
 key(KEY_RIGHT)
 verify(f.cars[2][0]==1 and g.freight.selected==2,"move")
 await click("fit1")
 verify(f.cars[2][1]==1,"fit")
 await click("loco2")
 verify(f.motor==2,"power")
 await click("pick0")
 verify(g.freight.selected==0,"pick")
 await click("remove")
 key(KEY_ENTER)
 verify(g.panel=="works" and f.blocked()!="","invalid")
 await click("load0")
 verify(f.code()==f.STOCK[0],"restore")
 await click("line2")
 await click("preset")
 verify(f.code()==f.STOCK[2],"preset")
 await snap("long")
 await click("test")
 verify(g.panel=="freight" and not g.live,"parked")
 key(KEY_SPACE)
 for i in range(100):g._process(.05)
 key(KEY_SPACE)
 g._process(.2)
 verify(f.train.t==100 and not g.live,"pause")
 key(KEY_R)
 verify(f.train.t==0 and not g.live,"reset")
 key(KEY_SPACE)
 for i in range(3100):
  if not g.live:break
  if f.left()+9<=f.stopping():key(KEY_3)
  g._process(.05)
 verify(f.success and g.freight.personal==f.score,"delivery")
 await snap("result")
 await click("edit")
 for m in [0,1,2]:
  await click("line"+str(m))
  await click("preset")
  key(KEY_ENTER)
  await click("gear1")
  verify(f.notch==1,"coast")
  key(KEY_1)
  key(KEY_SPACE)
  for i in range(720):g._process(.05)
  verify(f.train.t==720,"driving")
  await snap("drive"+str(m))
  key(KEY_ESCAPE)
 key(KEY_ESCAPE)
 verify(g.panel=="title" and not g.live,"return")
 await click("more")
 await click("free_build")
 verify(g.panel=="works" and f.code()==f.STOCK[2],"disk")
 verify(not FileAccess.file_exists(g.record_path),"isolation")
 g.release_audio()
 g.free()
 if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("Freight input ",checks," failures=",fails)
 quit(int(fails>0))
