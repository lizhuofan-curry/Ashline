extends RefCounted

const DEFINITIONS={
 "first_dispatch":["首次行车","完成第一次独立行车记录"],
 "gold_delivery":["金色时刻","取得金章"],
 "physics_aware":["读懂铁轨","峰温低于 90°C 并完成交付"],
 "clean_run":["无跳闸运行","完成交付且全程没有跳闸"],
 "storm_runner":["穿过风暴","完成一段灾难调度"],
 "share_run":["发车广播","在结算页复制行车记录"]
}
const STEAM_IDS={
 "first_dispatch":"ASHLINE_FIRST_DISPATCH",
 "gold_delivery":"ASHLINE_GOLD_DELIVERY",
 "physics_aware":"ASHLINE_PHYSICS_AWARE",
 "clean_run":"ASHLINE_CLEAN_RUN",
 "storm_runner":"ASHLINE_STORM_RUNNER",
 "share_run":"ASHLINE_SHARE_RUN"
}
const ICONS={
 "first_dispatch":"res://art/achievements/%s/first_dispatch.png",
 "gold_delivery":"res://art/achievements/%s/gold_delivery.png",
 "physics_aware":"res://art/achievements/%s/physics_aware.png",
 "clean_run":"res://art/achievements/%s/clean_run.png",
 "storm_runner":"res://art/achievements/%s/storm_runner.png",
 "share_run":"res://art/achievements/%s/share_run.png"
}

var path=""
var steam=null
var unlocked={}
var pending=[]
func connect_steam():
 if Engine.has_singleton("Steam"):
  steam=Engine.get_singleton("Steam")
func pump():
 if steam and steam.has_method("run_callbacks"):steam.run_callbacks()
func sync_steam(id):
 if not steam or not STEAM_IDS.has(id):return
 if steam.has_method("setAchievement"):steam.setAchievement(STEAM_IDS[id])
 if steam.has_method("storeStats"):steam.storeStats()
func publish_result(summary):
 if not steam or not steam.has_method("setRichPresence"):return false
 steam.setRichPresence("ashline_result",summary.left(255))
 return true
func open(file):
 path=file
 connect_steam()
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
 sync_steam(id)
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
func steam_id(id):
 return STEAM_IDS.get(id,"")
func icon_path(id,achieved=true):
 return (ICONS.get(id,"")%["unlocked" if achieved else "locked"])

# The clean_run source is a full 3 x 2 contact sheet for both variants.
# Read a region per medal instead of displaying a partial or mixed tile.
const TILES=["first_dispatch","gold_delivery","physics_aware","clean_run","storm_runner","share_run"]
func gallery_icon(id,achieved):
 var tile=TILES.find(id)
 var atlas=AtlasTexture.new()
 atlas.atlas=load(icon_path("clean_run",achieved))
 var cell=Vector2(atlas.atlas.get_size())/Vector2(3,2)
 atlas.region=Rect2(Vector2(tile%3,floori(tile/3.))*cell,cell)
 atlas.filter_clip=true
 return atlas

func summary():
 return "%d / %d 成就"%[unlocked.size(),DEFINITIONS.size()]
