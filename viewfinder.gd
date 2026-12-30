extends RefCounted
var focus=0
var light=0
var exporting=false
var message=""
var folder="user://photos"
var path=""
var zoom=1.0
var origin=Vector2.ZERO

func open(g):
 focus=0
 light=0
 message=""
 g.show_panel("photo")
func key(g,k):
 if exporting:return
 match k:
  KEY_ESCAPE,KEY_V:g.dismiss()
  KEY_LEFT,KEY_RIGHT:light=posmod(light+(1 if k==KEY_RIGHT else -1),g.world.FILTERS.size())
  KEY_0,KEY_1,KEY_2,KEY_3,KEY_4:
   focus=k-KEY_0
   if focus==1 and g.s.lost:focus=0
  KEY_P:save(g)
  KEY_O:
   var target=ProjectSettings.globalize_path(folder)
   if DirAccess.make_dir_recursive_absolute(target)!=OK or OS.shell_open(target)!=OK:
    message="无法打开照片目录"
 g.queue_redraw()
func frame(g):
 zoom=2.92 if g.panel=="photo" and focus else 1.0
 origin=Vector2.ZERO
 if zoom>1:
  var cx=clampf(195.5+350*(focus-1),720/zoom,1440-720/zoom)
  origin=Vector2(720,405)-Vector2(cx,377)*zoom
 transform(g)
func transform(g,offset=Vector2.ZERO,angle=0.0):
 g.draw_set_transform(origin+offset*zoom,angle,Vector2.ONE*zoom)
func overlay(g):
 if exporting:return
 g.box(0,0,1440,55,Color(g.INK,.89))
 g.box(0,756,1440,54,Color(g.INK,.89))
 g.text(42,36,"行车摄影   /   "+g.s.route[0],22,g.GOLD)
 g.mid(720,36,"◀    "+g.world.LABELS[light]+"    ▶",20,g.ICE)
 g.text(1177,35,"快门锁定    %.1f ×"%zoom,18,g.PALE)
 g.text(42,790,"0 全景     1 – 4 车厢特写     ← → 光照     P 保存     O 打开目录     V / Esc 返回",19)
 if message:g.text(841,790,message,17,g.GOLD)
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
 message="已保存到 photos   ·   O 查看" if err==OK else "保存失败，请检查磁盘空间和权限"
 exporting=false
 g.queue_redraw()
