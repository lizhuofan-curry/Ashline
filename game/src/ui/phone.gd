extends RefCounted
# Reuse the game's logical hit boxes. The OS may also emit a mouse event for
# the first finger, so native touch is routed only once.
var contacts={}
var first=-1
var pending=[]
var origin=Vector2.ZERO
var pinch=0.
var pinch_panel=""
var duration=0.
var detail=""
var slide=0
func clear_press():
 pending=[]
 duration=0.
 detail=""
 slide=0
func device(g):
 return pending and pending[2]=="" and g.photo.available(g) and pending[1] in ["0","1","2"]
func advance(g,delta):
 if not pending:return
 if pending[2]!=g.panel:
  cancel(g)
  return
 if not device(g) or slide or detail!="":return
 duration+=delta
 if duration>=.44:
  detail=pending[1]
  g.pulse()
  g.queue_redraw()
func cancel(g):
 first=-1
 clear_press()
 contacts.clear()
 pinch=0.
 pinch_panel=""
 g.queue_redraw()
 g.drag_id=""
 g.atlas.survey.down=false
 g.freight.console.dragging=false
func back(g):
 cancel(g)
 if g.deck.more and g.panel=="title":
  g.action("more")
  return
 if g.deck.stage:
  if g.live:g.action("go")
  else:g.action("home")
  return
 if g.live and g.panel in ["freight","net_spur","net_watch","net_inside"]:
  g.live=false
  g.queue_redraw()
  return
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=KEY_ESCAPE
 g.controls(e)
func unproject(g,pos):
 return g.get_global_transform_with_canvas().affine_inverse()*pos
func match_pad(g,pos):
 # Expand only unused space around small controls, never displace a direct hit.
 var point=unproject(g,pos)
 var best=15.
 var snap=pos
 for hit in g.hits:
  if hit[2]!=g.panel:continue
  var rect=hit[0]
  if rect.has_point(point):return pos
  if rect.size.y>=68 or rect.size.x>650:continue
  var near=point.clamp(rect.position,rect.end)
  var dist=point.distance_to(near)
  if dist<best:
   best=dist
   snap=g.get_global_transform_with_canvas()*rect.get_center()
 return snap
# Normal buttons commit on lift. Gear levers and map drags still need the
# full pointer stream. A second finger, changed panel or slide-off cancels.
func capture(g,pos):
 var point=unproject(g,match_pad(g,pos))
 for h in g.hits:
  if h[2]!=g.panel or not h[0].has_point(point):continue
  if g.panel in ["freight","net_spur"] and h[1].begins_with("gear"):return false
  if g.panel=="net_map" and g.atlas.survey.FIELD.has_point(point):return false
  origin=unproject(g,pos)
  pending=h
  g.queue_redraw()
  return true
 return false

func same_control(g,h,down):
 if h[2]!=g.panel or h[1]!=down[1] or h[2]!=down[2]:return false
 # World targets move slightly with the springs and the camera. Keep
 # the separate, fixed dashboard switch distinct from the carriage.
 if g.panel=="" and h[1] in ["0","1","2","3"]:
  return (h[0].position.y>510)==(down[0].position.y>510)
 return h==down
func lift(g,pos):
 var down=pending
 var held=detail!=""
 var direction=slide
 clear_press()
 g.queue_redraw()
 if held or down[2]!=g.panel:return
 var point=unproject(g,pos)
 if not down[0].grow(15).has_point(point):return
 if direction:
  if absf(point.y-origin.y)>33 or (point.x-origin.x)*direction<36:return
 elif point.distance_to(origin)>48:return
 for h in g.hits:
  if h[2]==g.panel and h[0].has_point(point) and h[1]!=down[1]:return
 for h in g.hits:
  if same_control(g,h,down):
   if direction:
    var active=[g.s.drive,g.s.heat,g.s.pump][int(h[1])]
    if active==(direction>0):return
   g.action(h[1])
   return
func highlight(g):
 if not pending or detail!="":return
 for h in g.hits:
  if same_control(g,h,pending):
   g.draw_rect(h[0].grow(-3),Color(g.GOLD,.18))
   g.draw_rect(h[0].grow(-3),g.GOLD,false,3)
   return

func route(g,e):
 if e is InputEventScreenTouch:
  g.pad_active=false
  g.nav.clear()
  if e.canceled:
   cancel(g)
   return
  if e.pressed:
   contacts[e.index]=e.position
   if contacts.size()>1:
    if pending:
     clear_press()
     first=-1
     g.queue_redraw()
    if contacts.size()==2 and (g.panel in ["net_inside","net_map"] or g.photo.available(g)):
     first=-1
     g.atlas.survey.down=false
     pinch_panel=g.panel
     pinch=contacts.values()[0].distance_to(contacts.values()[1])
    return
   first=e.index
   if capture(g,e.position):return
  else:
   contacts.erase(e.index)
   pinch=0.
   if first!=e.index:return
   first=-1
   if pending:
    lift(g,e.position)
    return
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=e.pressed
  click.position=match_pad(g,e.position) if e.pressed else e.position
  g.controls(click)
 elif e is InputEventScreenDrag and e.index in contacts:
  var last=contacts[e.index]
  contacts[e.index]=e.position
  if pending:
   var diff=unproject(g,e.position)-origin
   if device(g) and detail=="" and pending[0].position.y>510 and absf(diff.y)<33 and absf(diff.x)>=36:
    slide=1 if diff.x>0 else -1
    g.queue_redraw()
    return
   if diff.length()>48 or slide!=0:
    first=-1
    clear_press()
    g.queue_redraw()
   return
  if contacts.size()==2 and first<0 and g.panel==pinch_panel:
   var points=contacts.values()
   var length=points[0].distance_to(points[1])
   if pinch>8 and length>8:
    if g.photo.available(g):
     var center=unproject(g,(points[0]+points[1])*.5)
     var shift=(unproject(g,e.position)-unproject(g,last))*.5
     g.photo.magnify(g,center,length/pinch,shift.x)
    elif g.panel=="net_inside":g.manifest.view.adjust(g,length/pinch)
    elif g.panel=="net_map" and not g.atlas.locked:
     var map=g.atlas.survey
     var pos=unproject(g,(points[0]+points[1])*.5)
     if map.FIELD.has_point(pos):
      map.magnify(pos,length/pinch)
      g.queue_redraw()
   pinch=length
  elif first==e.index:
   var drag=InputEventMouseMotion.new()
   drag.position=e.position
   drag.relative=e.relative
   drag.button_mask=MOUSE_BUTTON_MASK_LEFT
   g.controls(drag)
