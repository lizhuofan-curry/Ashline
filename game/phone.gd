extends RefCounted
# Reuse the game's logical hit boxes. The OS may also emit a mouse event for
# the first finger, so native touch is routed only once.
var contacts={}
var first=-1
var pinch=0.
var pinch_panel=""
func cancel(g):
 first=-1
 contacts.clear()
 pinch=0.
 pinch_panel=""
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
func route(g,e):
 if e is InputEventScreenTouch:
  if e.canceled:
   cancel(g)
   return
  if e.pressed:
   contacts[e.index]=e.position
   if contacts.size()>1:
    if contacts.size()==2 and g.panel in ["net_inside","net_map"]:
     first=-1
     g.atlas.survey.down=false
     pinch_panel=g.panel
     pinch=contacts.values()[0].distance_to(contacts.values()[1])
    return
   first=e.index
  else:
   contacts.erase(e.index)
   pinch=0.
   if first!=e.index:return
   first=-1
  var click=InputEventMouseButton.new()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=e.pressed
  click.position=match_pad(g,e.position) if e.pressed else e.position
  g.controls(click)
 elif e is InputEventScreenDrag and e.index in contacts:
  contacts[e.index]=e.position
  if contacts.size()==2 and first<0 and g.panel==pinch_panel:
   var points=contacts.values()
   var length=points[0].distance_to(points[1])
   if pinch>8 and length>8:
    if g.panel=="net_inside":g.manifest.view.adjust(g,length/pinch)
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
