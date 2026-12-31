extends SceneTree
const Achievements=preload("res://src/core/achievements.gd")
var errors=0
func verify(ok,why):
 if not ok:
  errors+=1
  push_error(why)
func _initialize():
 var path="/tmp/ashline-achievements-%d.ini"%Time.get_ticks_usec()
 var a=Achievements.new()
 a.open(path)
 a.record_result({"success":true,"rank":3,"peak":82.,"trips":0,"incident":true})
 verify(a.unlocked.size()==5,"result achievements")
 verify(a.steam_id("gold_delivery")=="ASHLINE_GOLD_DELIVERY","stable steam id")
 verify(a.icon_path("first_dispatch").ends_with("unlocked/first_dispatch.png"),"icon path")
 var notice=a.take_notice()
 verify(notice.begins_with("成就解锁"),"unlock notice")
 a.record_share()
 verify(a.unlocked.has("share_run"),"share achievement")
 verify(a.take_notice().contains("发车广播"),"share notice")
 print("Achievement checks ",6-errors," failures=",errors)
 DirAccess.remove_absolute(path)
 quit(int(errors>0))
