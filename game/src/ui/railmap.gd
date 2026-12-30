extends RefCounted
const Network=preload("res://src/world/network.gd")
const View=preload("res://src/ui/network_view.gd")
var survey=preload("res://src/ui/survey_map.gd").new()
var siding=preload("res://src/world/siding.gd").new()
var n=Network.new()
var enabled=false
var note=""
var seed_id=1
var locked=false
var cut_count=1
func panel(g,id):
 survey.down=false
 g.panel="net_"+id
 g.live=false
 g.queue_redraw()
func open(g):
 survey.reset()
 enabled=true
 locked=false
 n.message=""
 note=""
 if n.restore(n.path):
  n.select_first()
  note=n.message
  panel(g,"end" if n.a.end else "map")
 else:
  seed_id=1
  note=n.message
  panel(g,"new")
func commit(g):
 locked=not n.save(n.path)
 if locked:note="保存失败。请检查磁盘权限和空间。"
 return not locked
func select_job(g):
 var o=n.offer(n.target)
 note=n.requirement(o)
 if note:return
 var yard=g.freight
 if FileAccess.file_exists(yard.file):yard.shelf.load(yard.file)
 yard.f.decode(n.a.plans[o.map])
 yard.selected=0
 yard.saved=true
 yard.edit(g)
func back_from_yard(g):
 n.active=false
 n.choice=-1
 n.trip={}
 note=""
 panel(g,"map")
func encounter(g):
 panel(g,"event")
 note=""
func arrive(g):
 if not n.complete(g.freight.f):return
 survey.reset()
 note=""
 panel(g,"end" if n.a.end else "report")
 if commit(g) and g.motion:
  g.scenery_fx.exit_screen=g.panel
  g.scenery_fx.dock=0.0
  g.scenery_fx.unloading=true
  panel(g,"dock")
func key(g,k):
 if locked:
  if k==KEY_ENTER:act(g,"retry_save")
  return
 if g.panel in ["net_signal","net_spur"]:
  siding.key(g,k)
  return
 if k==KEY_ESCAPE:act(g,"back")
 elif g.panel=="net_release":
  if k in [KEY_1,KEY_2]:act(g,"tail"+str(k-KEY_1+1))
  elif k==KEY_ENTER:act(g,"detach")
 elif g.panel=="net_depot" and k>=KEY_1 and k<=KEY_6:act(g,"restore"+str(k-KEY_1))
 elif g.panel=="net_event" and k==KEY_4:act(g,"hunt")
 elif g.panel=="net_event" and k==KEY_3:act(g,"fight")
 elif g.panel=="net_event" and k in [KEY_1,KEY_2]:act(g,"decision"+str(k-KEY_1))
 elif g.panel=="net_new":
  if k==KEY_ENTER:act(g,"begin")
  elif k==KEY_LEFT:act(g,"minus")
  elif k==KEY_RIGHT:act(g,"plus")
 elif g.panel=="net_map":
  var shortcuts={KEY_E:"signal",KEY_0:"reset_map",KEY_EQUAL:"magnify",KEY_PLUS:"magnify",KEY_MINUS:"shrink",KEY_W:"north",KEY_S:"south",KEY_A:"west",KEY_D:"east",KEY_C:"focus"}
  if k in shortcuts:act(g,shortcuts[k])
  elif k==KEY_ENTER:act(g,"dispatch")
  elif k==KEY_L:act(g,"lab")
  elif k==KEY_P:act(g,"depot")
  elif k==KEY_M:act(g,"market")
  elif k in [KEY_LEFT,KEY_RIGHT]:
   var list=n.neighbors()
   act(g,"city"+str(list[posmod(list.find(n.target)+(1 if k==KEY_RIGHT else -1),list.size())]))
 elif g.panel=="net_report" and k==KEY_ENTER:act(g,"back")
func act(g,id):
 g.queue_redraw()
 if locked:
  if id=="retry_save" and commit(g):note="进度已补存"
  return
 note=""
 if g.panel in ["net_signal","net_spur"]:
  siding.act(g,id)
  return
 if g.panel=="net_map":
  if survey.action(g,id):return
  if id=="signal":
   siding.open(g)
   return
 var num=int(id.right(1)) if id.right(1).is_valid_int() else -1
 if g.panel=="net_release":
  var f=g.freight.f
  if id=="back":g.panel="freight"
  elif id in ["tail1","tail2"]:cut_count=num
  elif id=="detach":
   if n.watch.occupied(cut_count):return
   if f.release_tail(cut_count):
    n.watch.shorten(cut_count)
    g.freight.motion.detach(cut_count)
    g.panel="freight"
    g.freight.selected=0
    g.onboard.relocate(f,cut_count)
    f.damage.announce("已脱离 %d 节    /    按空格恢复行车"%cut_count)
    g.machinery.fx(0,g.gain())
   else:note="剩余货物不足或无法继续解挂"
  return
 if id=="lab" and g.panel=="net_map":g.lab.open(g,false)
 elif id=="depot" and g.panel=="net_map":panel(g,"depot")
 elif id.begins_with("restore") and g.panel=="net_depot":
  if n.rebuild_stock(num):
   if commit(g):note="检修完成，已更新路网库存"
  else:note="无需整备或零件不足，可前往集市采购"
 elif id=="back":
  if g.panel in ["net_map","net_end"] or (g.panel=="net_new" and n.a.is_empty()):
   enabled=false
   g.go_title()
  elif g.panel=="net_event":
   n.active=false
   g.freight.edit(g)
  else:panel(g,"end" if n.a.end else "map")
 elif id=="new":
  seed_id=n.a.id%12+1
  panel(g,"new")
 elif id=="minus" or id=="plus":seed_id=posmod(seed_id-1+(-1 if id=="minus" else 1),12)+1
 elif id=="begin":
  survey.reset()
  n.start_world(seed_id)
  panel(g,"map")
  commit(g)
 elif id.begins_with("city"):
  if num in n.neighbors():
   n.target=num
   if not survey.FIELD.grow(-52).has_point(survey.project(survey.HUB[num])):survey.center(num)
  else:note="只能选相邻且未封锁的城市"
 elif id=="dispatch":select_job(g)
 elif id in ["market","log","shift"]:panel(g,id)
 elif id=="work":
  if n.shift():
   panel(g,"end" if n.a.end else "report")
   commit(g)
 elif id.begins_with("buy") or id.begins_with("sell"):
  if n.trade(num,id.begins_with("buy")):
   note="交易完成    /    "+n.GOODS[num]+" × "+str(n.a[n.KEYS[num]])
   commit(g)
  else:note="余额、库存不足或已达到单项上限 30"
 elif id.begins_with("hire") or id=="clinic":
  if n.staff(id):
   note="全员治疗完成" if id=="clinic" else n.NAMES[num]+" 已登车"
   commit(g)
  else:note="请检查零件、空床与成员状态"
 elif id in ["fight","hunt"] and g.panel=="net_event":
  if n.fight(g.freight.f,id=="hunt"):
   g.freight.engage(g)
 elif id.begins_with("decision"):
  if n.decide(num,g.freight.f):
   g.panel="freight"
   g.phase=0
   g.live=false
   g.sound(1)
  else:note="资源不足，需保留救援口粮"
func render(g):
 View.render(g,self)
