extends SceneTree
var scene
var failed=0
var folder=OS.get_environment("ASHLINE_TEST_DIR")
var path=(folder if folder else "user://").path_join("test-yard-"+str(Time.get_ticks_usec())+".ini")
func _initialize():
 test.call_deferred()
func verify(ok,context):
 if not ok:
  failed+=1
  push_error(context)
func spawn():
 scene=load("res://main.tscn").instantiate()
 scene.record_path=path
 scene.save_path=path+".journey"
 scene.mute=true
 root.add_child(scene)
func button(id):
 for hit in scene.hits:
  if hit[1]==id and scene.panel==hit[2]:return hit[0].get_center()
 verify(false,"missing "+id)
 return Vector2.ZERO
func drawn():
 if DisplayServer.get_name()=="headless":
  await process_frame
  await process_frame
 else:await RenderingServer.frame_post_draw
func click(id):
 await drawn()
 var at=button(id)
 var e=InputEventMouseButton.new()
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 e.position=at
 root.push_input(e,true)
 e.pressed=false
 root.push_input(e,true)
 await process_frame
 await drawn()
func test():
 spawn()
 await click("tools")
 await click("yard")
 verify(scene.panel=="yard","yard control")
 await click("select_0")
 await click("equip_2")
 verify(scene.draft.design=="012200","reserve battery")
 await click("right")
 verify(scene.draft.design=="102200","ordering")
 await click("preset_3")
 await click("bench")
 verify(scene.panel=="bench" and scene.experiments[2][0].trips==1,"bench")
 await click("yard_return")
 await click("install")
 verify(scene.s.design=="201030" and scene.panel=="","apply")
 scene.queue_free()
 await process_frame
 spawn()
 verify(scene.s.design=="201030","restore after reload")
 await click("1")
 await click("2")
 await click("go")
 verify(scene.s.heat and scene.s.pump and scene.live,"switched on")
 for i in range(15):
  if scene.live:scene._process(.25)
 verify(scene.panel=="breaker" and not scene.live,"breaker popup")
 await click("2")
 await click("reset_grid")
 verify(scene.live and scene.s.tripped==-1,"return to game")
 await click("3")
 await click("yes")
 verify(scene.s.lost and not scene.s.present(2),"pump lost")
 await click("tools")
 await click("tour")
 await click("launch_stock")
 verify(scene.panel=="depot" and scene.rail.state.money==24,"stock depot")
 await click("buy_charge")
 verify(scene.rail.state.money==16 and scene.rail.state.reserve==1,"pay")
 await click("undo")
 verify(scene.rail.state.money==24 and scene.rail.state.reserve==0,"undo")
 await click("depart")
 await click("go")
 await click("tools")
 await click("leave_ask")
 verify(scene.panel=="return_check" and not scene.live,"station pause")
 await click("station")
 await click("return_single")
 verify(not scene.touring and scene.panel=="","return")
 await click("tools")
 await click("tour")
 await click("continue_tour")
 verify(scene.panel=="depot","restore journey")
 var esc=InputEventKey.new()
 esc.pressed=true
 esc.keycode=KEY_ESCAPE
 scene._input(esc)
 await drawn()
 verify(scene.panel=="" and button("tools")!=Vector2.ZERO,"esc redraw")
 scene.release_audio()
 scene.queue_free()
 await process_frame
 for suffix in ["",".journey",".journey.bak",".journey.pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Click and persistence tests: ",failed," failures")
 quit(1 if failed else 0)
