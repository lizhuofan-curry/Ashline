extends SceneTree
var scene
var path
var checks=0
var failed=0
func _initialize():
 run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  push_error(label)
func spawn():
 if scene:
  scene.release_audio()
  scene.free()
 scene=load("res://main.tscn").instantiate()
 scene.mute=true
 scene.record_path=path+".ini"
 scene.save_path=path+".dat"
 root.add_child(scene)
 scene.set_process(false)
func key(code):
 var ev=InputEventKey.new()
 ev.keycode=code
 ev.pressed=true
 scene._input(ev)
func click(id):
 scene.queue_redraw()
 await process_frame
 await process_frame
 for hit in scene.hits:
  if hit[1]!=id or hit[2]!=scene.panel:continue
  var ev=InputEventMouseButton.new()
  ev.pressed=true
  ev.button_index=MOUSE_BUTTON_LEFT
  ev.position=hit[0].get_center()
  root.push_input(ev,true)
  ev.pressed=false
  root.push_input(ev,true)
  return
 check(false,"missing "+id+" in "+scene.panel)
func tick_to(meters):
 for n in range(2100):
  if not scene.live or scene.s.x>=meters:return
  var s=scene.s
  if s.temp>87 and not s.pump or s.pump and s.temp<70:key(KEY_3)
  if s.heat and s.plates()>=s.route[7]+4:key(KEY_2)
  scene._process(.05)
func run():
 var folder=OS.get_environment("ASHLINE_TEST_DIR")
 path=(folder if folder else "user://").path_join("risk-ui-%d"%Time.get_ticks_usec())
 spawn()
 await click("tools")
 await click("risk")
 check(scene.panel=="risk","screen")
 var original=scene.chosen
 await click("risk_roll")
 check(scene.chosen!=original,"random")
 scene.chosen=12
 key(KEY_RIGHT)
 check(scene.chosen==1,"wrap")
 await click("risk_line0")
 check(scene.s.incident.bulletin==1 and not scene.live,"bridge")
 await click("1")
 await click("go")
 tick_to(140)
 await click("rescue")
 check(scene.s.incident.support,"rescue")
 tick_to(360)
 key(KEY_SPACE)
 await click("resolve")
 check(scene.s.incident.governor and not scene.live,"resolve on pause")
 key(KEY_SPACE)
 tick_to(1100)
 check(scene.panel=="result" and scene.s.medal()==3,"end")
 await click("risk")
 check(scene.panel=="risk" and scene.chosen==1,"change order")
 spawn()
 check(scene.best.get_value("storm","01-0",0)>20000 and scene.best.get_value("aid","01-0",false),"collection")
 key(KEY_D)
 scene.chosen=1
 key(KEY_2)
 key(KEY_2)
 key(KEY_SPACE)
 tick_to(410)
 await click("detour")
 check(scene.s.incident.bypass,"detour")
 tick_to(1100)
 check(scene.s.medal()==3 and scene.s.incident.safe,"rejoin")
 await click("risk")
 key(KEY_3)
 key(KEY_2)
 key(KEY_SPACE)
 tick_to(scene.s.incident.entry+12)
 check(scene.s.incident.burning,"burn")
 key(KEY_4)
 check(scene.s.incident.isolation==80,"isolate")
 tick_to(1150)
 check(scene.s.medal()==3 and not scene.s.incident.burning,"extinguish")
 await click("risk")
 await click("risk_tour")
 await click("launch_stock")
 check(scene.rail.bulletin()==1 and scene.panel=="depot","tour setup")
 await click("depart")
 key(KEY_2)
 key(KEY_SPACE)
 tick_to(1100)
 check(scene.panel=="leg_fail" and scene.s.reason=="桥跨坍塌","failure screen")
 check(scene.ride.collapse(),"collapse starts before result")
 key(KEY_SPACE)
 check(not scene.ride.collapse() and scene.panel=="leg_fail","skip, keep failure panel")
 await click("retry")
 check(scene.s.t==0 and scene.s.incident.bulletin==1,"retry")
 key(KEY_2)
 key(KEY_SPACE)
 tick_to(140)
 key(KEY_6)
 tick_to(350)
 key(KEY_5)
 tick_to(1100)
 check(scene.panel=="leg_result" and scene.rail.state.money==64,"payout")
 await click("station")
 spawn()
 key(KEY_T)
 await click("continue_tour")
 key(KEY_ENTER)
 check(scene.s.m==1 and scene.s.incident.bulletin==1 and scene.s.route[6]==95,"tour restore")
 scene.release_audio()
 scene.free()
 for ext in [".ini",".dat",".dat.bak",".dat.pending"]:
  if FileAccess.file_exists(path+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+ext))
 print("Risk input tests ",checks," failures=",failed)
 quit(1 if failed else 0)
