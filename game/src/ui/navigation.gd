extends RefCounted

# Index only the active panel after it finishes drawing. A car and its switch
# can issue the same command. Anchor focus to the last (labelled) target.
var selected=""
var screen=""
var boxes={}
var keyboard=false
const DIRECTIONS={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}
const DEFAULTS={
 "story_call":["story_pick0"],"story_ready":["story_drive"],"story_report":["story_next"],
 "story_end":["story_book"],"story_book":["story_back"],"story_fail":["retry"],
 "story_leave":["story_back"],"story_write":["story_save"],"story_damaged":["story_back"],
 "story_confirm":["story_back"],"story_abandon":["story_back"],
 "":["heat_lesson","breaker","go"],"result":["cab_start","retry"],
 "settings":["cab_back"],"pause":["cab_back"],"home_ask":["cab_back"],
 "quit_ask":["cab_back"],"cut":["back"],"radio":["repair_call"],
 "net_map":["dispatch"],"net_inside":["resume","leave"],"net_watch":["resume"],
 "freight":["go","restart"],"works":["test"],"net_spur":["go","back"],
 "photo":["frame_0","photo_clean"],"phone_tools":["manual"],"yard":["install"],"share":["copy"],"breaker":["reset_grid"]
}

func clear():
 selected=""
 keyboard=false

func sync(g):
 if screen!=g.panel:
  screen=g.panel
  selected=""
 boxes.clear()
 if screen=="title" or not (keyboard or g.pad_active):return
 for h in g.hits:
  if h[2]==screen and h[0].has_area():boxes[h[1]]=h[0]
 if boxes.is_empty():
  selected=""
  return
 if not boxes.has(selected):
  selected=boxes.keys()[0]
  var step_hint=g.Practice.cue(g)
  if step_hint and boxes.has(step_hint[0]):
   selected=step_hint[0]
   return
  for id in DEFAULTS.get(screen,[]):
   if boxes.has(id):
    selected=id
    break

func decorate(g):
 if not keyboard and not g.pad_active:return
 sync(g)
 if screen=="title" or not boxes.has(selected):return
 if screen=="photo" and g.photo.hidden:return
 var rect=boxes[selected].grow(4)
 for p in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]:
  var sign_=(rect.get_center()-p).sign()
  var pts=PackedVector2Array([p+Vector2(sign_.x*16,0),p,p+Vector2(0,sign_.y*14)])
  g.draw_polyline(pts,g.INK,9)
  g.draw_polyline(pts,g.GOLD,4)

func step(direction):
 var p=boxes[selected].get_center()
 var best=INF
 var next=""
 for id in boxes:
  var delta=boxes[id].get_center()-p
  var along=delta.dot(direction)
  if along<=1:continue
  var cross=absf(delta.cross(direction))
  var weight=along+cross*2.+cross*cross/maxf(30.,along)
  if weight<best:
   best=weight
   next=id
 if next:selected=next
 else:cycle(-1 if direction.x+direction.y<0 else 1)

func cycle(by):
 var ids=boxes.keys()
 selected=ids[posmod(ids.find(selected)+by,ids.size())]

func navigate(g,code,reverse=false):
 var was_active=g.pad_active or keyboard
 if not g.pad_active:keyboard=true
 g.mouse_focus=false
 sync(g)
 g.queue_redraw()
 if boxes.is_empty():return
 if code==KEY_TAB:
  if was_active:cycle(-1 if reverse else 1)
 elif code in DIRECTIONS:step(DIRECTIONS[code])
 elif code==KEY_ENTER:
  var chosen=selected
  g.action(chosen)
  if g.saved_yard!=null and (chosen.begins_with("crew") or chosen.begins_with("car")):
   selected=""
  if g.saved_yard!=null and chosen=="go" and g.freight.duel!=null and g.live:selected="fire"

func shortcut(g,button):
 if not g.pad_active:return false
 sync(g)
 var mappings={}
 if g.panel=="" and not g.deck.stage:
  if button==JOY_BUTTON_RIGHT_STICK:
   var slot=g.s.order.find([3,1,2,0][int(selected)]) if selected in ["0","1","2","3"] else g.s.order.find(1)
   g.photo.magnify(g,Vector2(196+350*slot,380),.5 if g.photo.target>1. else 1.5)
   return true
  mappings={JOY_BUTTON_X:"0",JOY_BUTTON_Y:"1",JOY_BUTTON_RIGHT_SHOULDER:"2",JOY_BUTTON_LEFT_SHOULDER:"tools",JOY_BUTTON_START:"go"}
 elif g.panel in ["freight","net_spur"]:
  mappings={JOY_BUTTON_X:"fire",JOY_BUTTON_Y:"cycle",JOY_BUTTON_RIGHT_SHOULDER:"guard",JOY_BUTTON_START:"go"}
  if button in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_BACK]:
   var n=g.freight.f.notch
   mappings[button]="gear"+str(posmod(n+(1 if button==JOY_BUTTON_LEFT_SHOULDER else -1),4))
 elif g.panel=="pause":mappings={JOY_BUTTON_START:"cab_back"}
 elif g.panel in ["net_watch","net_inside"]:mappings={JOY_BUTTON_START:"resume"}
 var id=mappings.get(button,"")
 if not boxes.has(id):return false
 selected=id
 g.action(id)
 return true
