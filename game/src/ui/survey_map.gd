extends RefCounted
const Relief=preload("res://art/north_relief.png")
const F=preload("res://src/world/frontier.gd")
const FIELD=Rect2(43,128,913,491)
const HUB=[Vector2(122,376),Vector2(309,267),Vector2(313,487),Vector2(503,369),Vector2(687,254),Vector2(694,490),Vector2(866,375)]
const SPUR=[Vector2(138,230),Vector2(431,196),Vector2(171,519),Vector2(527,516),Vector2(829,217),Vector2(843,524),Vector2(918,278)]
const INK=Color("08151e")
const DIM=Color("a3bac1")
var zoom=1.0
var pan=Vector2.ZERO
var down=false
var moved=false
var origin=Vector2.ZERO
var start=Vector2.ZERO
var pending=""
var overlay
var cache=[]
func reset():
 zoom=1.0
 pan=Vector2.ZERO
 down=false
func project(p):
 return FIELD.get_center()+(p-FIELD.get_center())*zoom+pan
func bound():
 var limit=FIELD.size*.5*(zoom-1.0)+Vector2(65,59)*zoom
 pan=pan.clamp(-limit,limit)
func magnify(p,factor):
 var z=clampf(zoom*factor,1.0,2.7)
 pan=(p-FIELD.get_center())-(p-FIELD.get_center()-pan)*(z/zoom)
 zoom=z
 bound()
func center(i):
 pan=(FIELD.get_center()-HUB[i])*zoom
 bound()
func pointer(g,e):
 if not (e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventMagnifyGesture or e is InputEventPanGesture):return false
 var p=g.get_global_transform_with_canvas().affine_inverse()*e.position
 if e is InputEventMouseMotion and down:
  if not (e.button_mask&MOUSE_BUTTON_MASK_LEFT):down=false
  elif moved or p.distance_to(origin)>6:
   moved=true
   pan=start+p-origin
   bound()
   g.queue_redraw()
  return true
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and down:
  down=false
  if not moved and pending and origin.distance_to(p)<=6:g.action(pending)
  return true
 if not FIELD.has_point(p):return false
 if e is InputEventMagnifyGesture:
  magnify(p,e.factor)
 elif e is InputEventPanGesture:
  pan-=e.delta*13
  bound()
 elif e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_LEFT:
   down=true
   origin=p
   start=pan
   moved=false
   pending=""
   for hit in g.hits:
    if hit[2]==g.panel and hit[0].has_point(p):
     pending=hit[1]
     break
  elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   magnify(p,1.22 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.22)
  else:return false
 else:return false
 g.queue_redraw()
 return true
func action(g,id):
 var n=g.atlas.n
 match id:
  "magnify":magnify(FIELD.get_center(),1.22)
  "shrink":magnify(FIELD.get_center(),1/1.22)
  "reset_map":reset()
  "focus":center(n.a.city)
  "west":pan.x+=72
  "east":pan.x-=72
  "north":pan.y+=72
  "south":pan.y-=72
  _:return false
 bound()
 return true
func veil(n,known):
 var key=[n.a.id,n.a.step,n.a.get("beacons",0),known.duplicate()]
 if key==cache:return
 cache=key
 var im=Image.create(222,130,false,Image.FORMAT_RGBA8)
 var factions=[]
 for i in range(7):factions.append(F.faction(n,i))
 for y in range(130):
  for x in range(222):
   var p=Vector2(x*5-57,y*5+48)
   var closest=INF
   var other=INF
   var owner=-1
   var dist=INF
   for id in range(7):
    var r=HUB[id].distance_to(p)
    if id in known:dist=minf(dist,r)
    if r<closest:
     other=closest
     closest=r
     owner=id
    else:other=minf(other,r)
   var fog=smoothstep(111,225,dist+sin(y*.7)*10+sin(x*.51)*9)
   var tint=Color(F.COLORS[factions[owner]],.17 if other-closest>4 else .44)
   if owner not in known:tint=Color(INK,.26)
   im.set_pixel(x,y,tint.lerp(Color("071421",.9),fog))
 overlay=ImageTexture.create_from_image(im)
func draw(g,ui,view):
 var n=ui.n
 var a=n.a
 var known=F.known(n)
 veil(n,known)
 var start_at=project(FIELD.position-Vector2(100,80))
 var dest=Rect2(start_at,Vector2(1113,651)*zoom)
 g.draw_texture_rect(Relief,dest,false)
 g.draw_texture_rect(overlay,dest,false)
 for i in range(23):g.box(start_at.x+50*i*zoom,start_at.y,1,dest.size.y,Color(DIM,.115))
 for j in range(14):g.box(start_at.x,start_at.y+50*j*zoom,dest.size.x,1,Color(DIM,.115))
 for i in range(n.TRACKS.size()):
  var r=n.TRACKS[i]
  if r[0] not in known or r[1] not in known:continue
  var lit=i==n.link(n.target)
  var cut=i==n.closed()
  var c=g.GOLD if lit else (g.RED if cut else (g.ICE if a.city in [r[0],r[1]] else Color("8c9d9a")))
  var first=r[1] if r[1]==a.city else r[0]
  view.railway(g,project(HUB[first]),project(HUB[r[0]+r[1]-first]),c,cut,lit)
 for i in a.seen:
  if i!=a.city and not F.has(a,"scanned",i):continue
  var p=project(SPUR[i])
  var origin_point=project(HUB[i])
  var color=g.ICE if F.has(a,"cleared",i) else g.GOLD
  for j in range(0,20,2):g.draw_line(origin_point.lerp(p,j*.05),origin_point.lerp(p,(j+1)*.05),color,2,true)
  g.draw_circle(p,19,INK)
  g.draw_arc(p,17,0,TAU,28,color,2,true)
  g.mid(p.x,p.y+6,"✓" if F.has(a,"cleared",i) else ("E" if F.has(a,"scanned",i) else "?"),18,color)
  var label=F.SITES[i] if F.has(a,"scanned",i) else "未知信号"
  g.box(p.x-51,p.y+21,102,26,INK)
  g.mid(p.x,p.y+40,label,15,color)
  if i==a.city:hit(g,p,Rect2(p.x-52,p.y-20,104,68),"signal")
 for i in range(7):
  var p=project(HUB[i])
  if i not in known:
   if i==6:
    g.draw_arc(p,20,0,TAU,28,DIM,2)
    g.mid(p.x,p.y+6,"终",17,DIM)
    g.mid(p.x,p.y+44,"晨星港",16,DIM)
   else:
    for j in range(0,12,2):g.draw_arc(p,16,j*PI/6,(j+1)*PI/6,5,Color(DIM,.51),2)
    g.mid(p.x,p.y+6,"?",15,DIM)
   continue
  var active=i in [a.city,n.target]
  var tint=F.COLORS[F.faction(n,i)]
  var color=g.ICE if i==a.city else (g.GOLD if n.target==i else Color("ebede1"))
  g.world.glow(g,p.x,p.y,63,63,Color(tint,.43))
  if active:g.draw_arc(p,30,0,TAU,40,color,2.5,true)
  view.icon(g,p,color,i)
  g.box(p.x-49,p.y+32,98,29,INK)
  g.box(p.x-49,p.y+32,4,29,tint)
  g.mid(p.x,p.y+53,n.CITIES[i]+(" ✓" if i in a.seen else ""),16,color)
  if i==a.city or i==6 or zoom>=1.35:
   var title="当前" if i==a.city else ("终点" if i==6 else F.FACTIONS[F.faction(n,i)])
   g.box(p.x-34,p.y-60,68,23,tint)
   g.mid(p.x,p.y-43,title,15,INK)
  hit(g,p,Rect2(p.x-48,p.y-30,96,91),"city"+str(i))
 # Mask the overscan before drawing the map controls and surrounding console.
 for rect in [Rect2(0,0,1440,128),Rect2(0,619,1440,191),Rect2(0,128,43,491),Rect2(956,128,484,491)]:g.draw_rect(rect,INK)
 g.draw_rect(FIELD,Color("577989"),false,2)
 view.frame(g,n)
 g.box(53,138,208,32,INK)
 g.text(65,161,"N  ↑    北境    /    %d%%"%roundi(zoom*100),16,g.PALE)
 g.box(56,573,344,35,INK)
 for i in range(3):
  g.draw_circle(Vector2(74+111*i,591),5,F.COLORS[i])
  g.text(87+111*i,597,F.FACTIONS[i],16,g.PALE)
 for i in range(4):
  var x=681+[0,51,102,181][i]
  var id=["shrink","magnify","focus","reset_map"][i]
  g.pad(x,140,46 if i<2 else 74,36,["−","+","定位","复位"][i],id)
  g.hits.push_front(g.hits.pop_back())
func hit(g,p,r,id):
 if not FIELD.has_point(p):return
 var box=FIELD.intersection(r)
 if box.size.x>12 and box.size.y>12:g.hits.append([box,id,g.panel])
