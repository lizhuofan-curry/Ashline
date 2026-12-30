extends "res://tests/combat.gd"
const F=preload("res://src/world/frontier.gd")
func pointer(p,mode):
 var e=InputEventMouseMotion.new() if mode==1 else InputEventMouseButton.new()
 e.position=p
 e.button_mask=MOUSE_BUTTON_MASK_LEFT if mode in [0,1] else 0
 if mode!=1:
  e.button_index=MOUSE_BUTTON_WHEEL_UP if mode==3 else MOUSE_BUTTON_LEFT
  e.pressed=mode!=2
 root.push_input(e,true)
func drive(f):
 if not f.passed and f.train.v>=f.SAFE[f.map]-.45 and f.notch==0:press(KEY_2)
 if f.left()+10<=f.stopping() and f.notch!=2:press(KEY_3)
func exercise():
 var n=g.atlas.Network.new()
 var f=n.Fleet.new()
 for seed_id in range(1,4):
  for i in range(7):
   n.start_world(seed_id)
   n.a.city=i
   if i!=0:
    n.a.seen.append(i)
    n.a.step=1
    n.a.journal=["抵达"]
   verify(F.scan(n) and not F.scan(n),"single discovery")
   F.configure(n,f)
   for k in range(1700):
    if f.reason:break
    if not f.passed and f.train.v>=f.SAFE[f.map]-.45:f.notch=1
    if f.left()+10<=f.stopping():f.notch=2
    f.step()
   var fac=F.faction(n,i)
   print("SPUR|",F.SITES[i],"|",F.FACTIONS[fac],"|",F.LENGTH[i],"|",F.seconds(n),"|%.2f|%.2f|"%[f.train.t*.05,-f.left()],f.reason)
   verify(f.success and f.passed and f.left()>=-24 and f.left()<=0,"reachable")
   var key=n.KEYS[F.CARGO[i]]
   var amount=n.a[key]+F.supply(n)
   var cash=n.a.cash+F.money(n)
   verify(not F.settle(n,f,i,false).is_empty() and n.a[key]==amount and n.a.cash==cash,"loot by faction")
   verify(F.settle(n,f,i,true)=="" and n.valid(n.a),"only once")
 for id in range(1,13):
  n.start_world(id)
  for j in range(9):
   var known=F.known(n)
   verify(n.neighbors().all(func(i):return i in known),"no softlock")
   var old=F.faction(n,2)
   n.a.step+=1
   verify(F.faction(n,2)!=old,"day influence")
func run():
 folder=OS.get_environment("ASHLINE_TEST_DIR")
 render=DisplayServer.get_name()!="headless" and folder!=""
 path=(folder if folder else "user://").path_join("survey-%d.dat"%Time.get_ticks_usec())
 spawn()
 exercise()
 var ui=g.atlas
 var n=ui.n
 var map=ui.survey
 press(KEY_N)
 press(KEY_ENTER)
 await snap("frontier")
 if render:
  var screen=root.get_texture().get_image()
  var colors={}
  for x in range(45,520,9):
   for y in range(155,440,9):colors[screen.get_pixel(x,y).to_rgba32()]=true
  if colors.size()<100:push_error("Map hidden");quit(1);return
  print("Relief color samples ",colors.size())
 verify(F.known(n)==[0,1,2],"initial fog")
 var anchor=map.HUB[2]
 pointer(anchor,3)
 verify(map.zoom>1 and map.project(anchor).distance_to(anchor)<.1,"wheel focus")
 var old=n.target
 pointer(anchor,0)
 pointer(anchor+Vector2(85,30),1)
 pointer(anchor+Vector2(85,30),2)
 verify(n.target==old and map.project(anchor).distance_to(anchor)>40,"pan suppresses click")
 await process_frame
 await process_frame
 await snap("zoom")
 pointer(map.project(anchor),0)
 pointer(map.project(anchor),2)
 verify(n.target==2,"zoomed destination")
 pointer(anchor,0)
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 verify(not map.down,"cancel drag")
 press(KEY_0)
 verify(map.zoom==1 and map.pan==Vector2.ZERO,"reset")
 for j in range(10):press(KEY_EQUAL)
 verify(map.zoom==2.7,"zoom cap")
 await click("reset_map")
 verify(map.zoom==1,"reset click")
 var yard=g.freight
 var train=g.s
 var before=n.a.duplicate(true)
 await click("signal")
 verify(g.panel=="net_signal" and n.a.scanned==1 and n.read_file(path)==n.a,"signal save")
 await snap("signal18")
 press(KEY_ENTER)
 press(KEY_SPACE)
 ticks(50)
 press(KEY_SPACE)
 var position=g.s.x
 ticks(8)
 verify(position==g.s.x,"pause")
 press(KEY_ESCAPE)
 verify(g.freight==yard and g.s==train and not n.a.has("cleared"),"abandon")
 press(KEY_E)
 await click("explore")
 var f=g.freight.f
 press(KEY_SPACE)
 for i in range(1200):
  if not g.live:break
  ticks(1)
 verify(not f.success and f.reason!="" and not n.a.has("cleared"),"failure")
 press(KEY_R)
 verify(not g.live and g.s.t==0,"retry")
 f=g.freight.f
 press(KEY_SPACE)
 for i in range(1300):
  if not g.live:break
  drive(f)
  ticks(1)
  if i==240:await snap("spur18")
 verify(f.success and not n.a.has("cleared"),"pending reward")
 await snap("claim18")
 var was=n.offer(1).pay
 await click("relay")
 verify(n.a.beacons==1 and n.a.cleared==1 and n.a.step==before.step and n.a.cash==before.cash,"relay")
 verify(n.offer(1).pay==was+8 and n.offer(1).grant==8 and F.faction(n,0)==0,"alliance premium")
 verify(F.faction(n,2)==0 and n.read_file(path)==n.a,"neighbor relief")
 await snap("alliance")
 press(KEY_ESCAPE)
 press(KEY_N)
 press(KEY_E)
 press(KEY_ENTER)
 verify(g.panel=="net_signal" and n.a.beacons==1,"reentry blocked")
 press(KEY_ESCAPE)
 var invalid=n.a.duplicate(true)
 invalid.scanned=0
 verify(not n.valid(invalid),"missing scan")
 invalid.scanned=8
 verify(not n.valid(invalid),"unseen")
 invalid.scanned=1
 invalid.cleared="1"
 verify(not n.valid(invalid),"type check")
 # Real main-line delivery, new area visibility and industrial siding.
 g.action("city1")
 press(KEY_ENTER)
 press(KEY_ENTER)
 f=g.freight.f
 press(KEY_SPACE)
 for i in range(3000):
  if g.panel=="net_event":
   press(KEY_1)
   press(KEY_SPACE)
  if not g.live:break
  drive(f)
  ticks(1)
 if g.panel=="net_dock":press(KEY_ENTER)
 verify(f.success and n.a.city==1 and n.a.cash==before.cash+was+8 and n.a.report.contains("同盟"),"subsidy")
 press(KEY_ENTER)
 verify(3 in F.known(n) and 4 in F.known(n) and 6 not in F.known(n),"fog expands")
 await snap("opened")
 press(KEY_E)
 await snap("works18")
 press(KEY_ENTER)
 f=g.freight.f
 press(KEY_SPACE)
 for i in range(1500):
  if not g.live:break
  drive(f)
  ticks(1)
  if i==505:await snap("industry")
 var food=n.a.food+F.supply(n)
 var cash=n.a.cash+F.money(n)
 press(KEY_1)
 verify(f.success and n.a.food==food and n.a.cash==cash and n.a.cleared==3 and n.a.beacons==1,"salvage")
 verify(n.read_file(path)==n.a and n.a.step==1 and n.a.seen==[0,1],"persistent")
 await snap("two")
 g.release_audio()
 g.free()
 for suffix in ["",".bak",".pending"]:
  if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 print("Survey checks ",checks," failures=",errors)
 quit(int(errors>0))
