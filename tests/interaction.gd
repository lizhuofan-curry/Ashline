extends SceneTree
func _initialize():
 run.call_deferred()
func check(ok,context):
 if not ok:
  push_error(context)
  quit(1)
  return false
 return true
func run():
 var scene=load("res://main.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 scene.action("go")
 scene.action("1")
 scene._process(0.2)
 if not check(scene.live and scene.s.heat and scene.s.t>0,"start"):return
 scene.action("3")
 var before=scene.s.t
 scene._process(.25)
 if not check(before==scene.s.t and scene.panel=="cut","autopause"):return
 scene.action("back")
 if not check(scene.live and not scene.s.lost,"cancel"):return
 scene.action("3")
 var v=scene.s.v
 scene.action("yes")
 if not check(scene.s.lost and scene.s.v==v,"decouple"):return
 scene.action("maps")
 await process_frame
 scene.action("line1")
 if not check(scene.s.m==1 and not scene.live,"map"):return
 if not check(not scene.challenge("AS2-2-0-5w5-Z"),"invalid code accepted"):return
 if not check(scene.challenge("AS2-2-0-1up-28m-3rp-Z") and scene.ghost.size()==1380,"replay"):return
 for id in ["meter","manual","back","new","share","back","maps","line0"]:
  scene.action(id)
  await process_frame
 scene.s.reason="钢板不足"
 scene.show_panel("result")
 await process_frame
 scene.action("retry")
 if not check(scene.s.t==0 and scene.s.reason=="","retry"):return
 scene.release_audio()
 await create_timer(0.3).timeout
 scene.queue_free()
 await process_frame
 await process_frame
 print("PASS: Godot native interactions")
 quit(0)
