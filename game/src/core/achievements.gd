extends RefCounted

const DEFINITIONS={
 "first_dispatch":["首趟交付","完成第一次行车记录"],
 "gold_delivery":["金色时刻","取得金章"],
 "physics_aware":["读懂铁轨","在峰温低于 90°C 的情况下完成交付"],
 "clean_run":["无跳闸运行","完成交付且全程没有跳闸"],
 "storm_runner":["穿过风暴","完成一段灾难调度"],
 "share_run":["发车广播","复制并分享一条行车记录"]
}
var path=""
var unlocked={}
var pending=[]
func open(file):
 path=file
 var cfg=ConfigFile.new()
 if cfg.load(path)!=OK:return
 for id in DEFINITIONS:
  if cfg.get_value("achievements",id,false):unlocked[id]=true
func save():
 if not path:return
 var cfg=ConfigFile.new()
 for id in unlocked:cfg.set_value("achievements",id,true)
 cfg.save(path)
func unlock(id):
 if not DEFINITIONS.has(id) or unlocked.has(id):return false
 unlocked[id]=true
 pending.append(id)
 save()
 return true
func record_result(run):
 unlock("first_dispatch")
 if run.get("success",false):
  if run.get("rank",0)>=3:unlock("gold_delivery")
  if run.get("peak",999.)<90.:unlock("physics_aware")
  if run.get("trips",1)==0:unlock("clean_run")
  if run.get("incident",false):unlock("storm_runner")
func record_share():unlock("share_run")
func take_notice():
 if pending.is_empty():return ""
 var names=[]
 for id in pending:names.append(DEFINITIONS[id][0])
 pending.clear()
 return "成就解锁 · "+"、".join(names)
func summary():
 return "%d / %d 成就"%[unlocked.size(),DEFINITIONS.size()]
