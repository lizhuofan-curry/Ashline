extends SceneTree
var scene
var count=0
var failures=0
var folder=OS.get_environment("ASHLINE_TEST_DIR")
var path=""
func _initialize():
 suite.call_deferred()
func check(ok,label):
 count+=1
 if not ok:
  failures+=1
  push_error(label)
func load_scene():
 if scene:
  scene.release_audio()
  scene.free()
 scene=load("res://main.tscn").instantiate()
 scene.testing=true
 scene.mute=true
 scene.save_path=path
 scene.record_path=path+".ini"
 root.add_child(scene)
func key(code):
 var press=InputEventKey.new()
 press.pressed=true
 press.keycode=code
 scene._input(press)
func drive(make_steel=true):
 key(KEY_SPACE)
 for i in range(2400):
  if not scene.live:break
  var sim=scene.s
  if make_steel:
   if sim.t==[600,400,600][sim.m] or (sim.heat and sim.plates()>=sim.route[7]+4):key(KEY_2)
   if (sim.temp>87 and not sim.pump) or (sim.pump and sim.temp<70):key(KEY_3)
  scene._process(.05)
func suite():
 path=(folder if folder else "user://").path_join("dispatch-%s.dat"%Time.get_ticks_usec())
 load_scene()
 key(KEY_T)
 check(scene.panel=="dispatch","dispatch")
 scene.action("launch_stock")
 var initial=scene.rail.state.duplicate(true)
 check(scene.panel=="depot" and FileAccess.file_exists(path),"first station")
 key(KEY_ENTER)
 drive(false)
 check(scene.panel=="leg_fail" and scene.rail.state==initial,"failure")
 key(KEY_SPACE)
 check(not scene.live and scene.s.t==0 and scene.panel=="","retry")
 key(KEY_SPACE)
 key(KEY_T)
 check(scene.panel=="return_check" and not scene.live,"ask")
 key(KEY_ESCAPE)
 check(scene.live,"resume")
 key(KEY_R)
 check(not scene.live and scene.s.t==0,"reset")
 for stage in range(3):
  if stage>0:
   scene.action("buy_charge")
   scene.action("undo")
   check(scene.rail.state.reserve==0,"undo")
   for op in ["repair","pack","pack","charge","express"]:scene.action("buy_"+op)
   var current=scene.rail.state.duplicate(true)
   check(current.cargo==2 and current.express and current.reserve==1 and current.wear==0,"restock")
   load_scene()
   key(KEY_T)
   check(scene.rail.state==current,"reload")
   scene.action("tour_reset")
   check(scene.panel=="confirm_journey","ask before overwrite")
   key(KEY_ESCAPE)
   scene.action("continue_tour")
   check(scene.panel=="depot" and scene.rail.state==current,"keep saved")
   key(KEY_ENTER)
   check(scene.s.m==stage and scene.s.plates()==2,"departure")
  drive()
  check(scene.panel=="leg_result" and scene.rail.state.stage==stage+1,"result "+str(stage))
  var earned=scene.rail.state.money
  scene.score_leg()
  check(earned==scene.rail.state.money,"no duplicate payment")
  key(KEY_SPACE)
  check(scene.panel==("arrival" if stage==2 else "depot"),"station")
 var report=scene.rail.summary()
 check(scene.rail.done() and scene.rail.value()==189 and report.contains("189"),"delivery")
 key(KEY_ESCAPE)
 check(not scene.touring and scene.panel=="","back")
 load_scene()
 key(KEY_T)
 scene.action("continue_tour")
 check(scene.panel=="arrival" and scene.rail.summary()==report,"end report")
 check(not FileAccess.file_exists(scene.record_path),"single records isolated")
 scene.release_audio()
 scene.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
 print("Dispatch checks: ",count," failures=",failures)
 quit(int(failures>0))
