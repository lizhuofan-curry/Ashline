extends RefCounted
var focus=0
var light=0
var exporting=false
var hidden=false
var message=""
var folder="user://photos"
var path=""
var zoom=1.0
var origin=Vector2.ZERO

func open(g):
 hidden=false
 focus=0
 light=0
 message=""
 g.show_panel("photo")
func act(g,id):
 if exporting:return
 if id=="photo_clean":
  hidden=not hidden
  g.queue_redraw()
  return
 if id.begins_with("frame_"):
  key(g,KEY_0+int(id.right(1)))
  return
 var buttons={"photo_back":KEY_ESCAPE,"light_prev":KEY_LEFT,"light_next":KEY_RIGHT,"save_png":KEY_P,"open_photos":KEY_O}
 if buttons.has(id):key(g,buttons[id])

func key(g,k):
 if exporting:return
 if hidden:
  hidden=false
  g.queue_redraw()
  return
 match k:
  KEY_ESCAPE,KEY_V:g.dismiss()
  KEY_LEFT,KEY_RIGHT:light=posmod(light+(1 if k==KEY_RIGHT else -1),g.world.FILTERS.size())
  KEY_0,KEY_1,KEY_2,KEY_3,KEY_4:
   focus=k-KEY_0
   if focus==1 and g.s.lost:focus=0
  KEY_P:
   if not g.mobile:save(g)
  KEY_O:
   if g.mobile:return
   var target=ProjectSettings.globalize_path(folder)
   if DirAccess.make_dir_recursive_absolute(target)!=OK or OS.shell_open(target)!=OK:
    message="无法打开照片目录"
 g.queue_redraw()
# The driving camera and photo mode never share a target. Scale the world
# around a world-space anchor under the pointer, keeping the rail at y=495.
var cab=1.
var target=1.
var left=0.
var goal=0.
func reset_cab():
 cab=1.
 target=1.
 left=0.
 goal=0.
func available(g):
 return g.panel=="" and not g.deck.stage and not g.ride.collapse()
func magnify(g,point,ratio,pan=0.):
 if not available(g):return
 var anchor=(point.x-pan-goal)/target
 target=clampf(target*ratio,1.,1.65)
 if target<1.015:target=1.
 goal=clampf(point.x-anchor*target,1440.*(1.-target),0.)
 if not g.motion:
  cab=target
  left=goal
 g.queue_redraw()
func advance(g,delta):
 if not available(g) or (cab==target and left==goal):return
 if g.phone.pending:return
 var weight=1.-exp(-16.*delta) if g.motion else 1.
 cab=lerpf(cab,target,weight)
 left=lerpf(left,goal,weight)
 if absf(cab-target)<.0005 and absf(left-goal)<.4:
  cab=target
  left=goal
 g.queue_redraw()
func project(rect):
 return Rect2(origin+zoom*rect.position,zoom*rect.size).intersection(Rect2(0,207,1440,299))
func frame(g):
 zoom=2.92 if g.panel=="photo" and focus else 1.0
 origin=Vector2.ZERO
 if available(g):
  zoom=cab
  var bump=-g.ride.joint*1.8 if g.motion else 0.
  origin=Vector2(left,495.*(1.-zoom)+bump)
 elif zoom>1:
  var cx=clampf(195.5+350*(focus-1),720/zoom,1440-720/zoom)
  origin=Vector2(720,405)-Vector2(cx,377)*zoom
 transform(g)
func transform(g,offset=Vector2.ZERO,angle=0.0):
 g.draw_set_transform(origin+offset*zoom,angle,Vector2.ONE*zoom)
func overlay(g):
 if exporting:return
 var ui=g.deck
 if hidden:
  g.hits.append([Rect2(0,0,1440,810),"photo_clean",g.panel])
  return
 g.box(0,0,1440,121,Color(g.INK,.9))
 g.box(0,660,1440,150,Color(g.INK,.93))
 g.text(64,61,"行车摄影   /   "+g.s.route[0],22,g.GOLD)
 g.text(64,96,"计时暂停    ·    %.1f ×"%zoom,19,g.PALE)
 ui.button(g,484,22,98,78,"←","light_prev",false,"",27)
 g.mid(720,72,g.world.LABELS[light],26,g.ICE)
 ui.button(g,858,22,98,78,"→","light_next",false,"",27)
 ui.button(g,1172,22,201,78,"返回","photo_back",false,"back",24)
 for i in range(5):
  var x=65+175*i
  if i==1 and g.s.lost:
   g.mid(x+78,734,"已脱离",21,g.PALE)
   continue
  var label="全景" if not i else g.Sim.CAR[g.s.order[i-1]]
  if i and g.on_run and g.s.order[i-1]==0:label="生活舱"
  ui.button(g,x,684,158,82,label,"frame_"+str(i),i==focus,"",23)
 ui.button(g,958,684,415 if g.mobile else 185,82,"纯净取景","photo_clean",false,"",23)
 if not g.mobile:
  ui.button(g,1161,684,212,82,"保存照片","save_png",true,"",23)
  ui.button(g,313,24,145,74,"相册","open_photos",false,"",21)
 var hint="纯净取景后用系统截图保存，轻触画面恢复工具" if g.mobile else "0 全景    1–4 车厢    ← → 光照    P 保存    O 相册    V 返回"
 if g.pad_active:hint="方向键选择    A 确认    B 返回"
 g.mid(720,798,message if message else hint,19,g.GOLD if message else g.PALE)
func save(g):
 if DisplayServer.get_name()=="headless":return
 exporting=true
 message=""
 g.queue_redraw()
 await RenderingServer.frame_post_draw
 if not is_instance_valid(g):return
 var image=g.get_viewport().get_texture().get_image()
 var target=ProjectSettings.globalize_path(folder)
 var err=DirAccess.make_dir_recursive_absolute(target)
 if err==OK:
  var stamp=Time.get_datetime_string_from_system().replace(":","-")
  path=target.path_join("Ashline-%s-%s.png"%[stamp,Time.get_ticks_usec()])
  err=image.save_png(path)
 message="已保存到相册" if err==OK else "保存失败，请检查磁盘空间和权限"
 exporting=false
 g.queue_redraw()
