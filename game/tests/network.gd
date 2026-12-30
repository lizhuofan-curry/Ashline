extends SceneTree
const Net=preload("res://src/world/network.gd")
const Fleet=preload("res://src/train/freight.gd")
var checks=0
var errors=0
func test(ok,why):
 checks+=1
 if not ok:
  errors+=1
  push_error(why)
func drive(n,f):
 while not f.reason:
  if not f.shield and not f.passed and f.train.v>f.SAFE[f.map]-.2:f.notch=1
  if f.left()+9<=f.stopping():f.notch=2
  f.step()
  if n.interrupt(f):
   test(n.decide(1 if n.possible(n.options(f.shield)[1]) else 0,f),"event")
   test(not n.decide(0,f),"single decision")
func reachable(n):
 var visited=[0]
 var todo=[0]
 while todo:
  n.a.city=todo.pop_front()
  for j in n.neighbors():
   if j in visited:continue
   visited.append(j)
   todo.append(j)
 return visited.size()
func _initialize():
 var n=Net.new()
 var f=Fleet.new()
 var climates={}
 var hazards={}
 for id in range(1,13):
  n.start_world(id)
  for day in range(n.DAYS):
   n.a.step=day
   test(reachable(n)==7,"full graph")
   for c in range(7):
    n.a.city=c
    var options=n.neighbors()
    test(options.size()>0 and options.size()<=4,"edges")
    for city in options:
     var o=n.offer(city)
     test(o==n.offer(city) and o.edge!=n.closed(),"stable offer")
     hazards[o.event]=true
     climates[[o.map,o.wind,o.time]]=city
    for i in range(3):test(n.price(c,i)>=1,"price")
 test(hazards.size()==3 and climates.size()==18,"variety")
 for profile in climates.keys():
  climates[[profile[0],profile[1],profile[2]+4]]=true
 for profile in climates:
  f.decode(f.STOCK[profile[0]])
  f.bonus_seconds=profile[2]
  f.train.wind=profile[1]
  drive(n,f)
  if not f.success:print("unsolved ",profile," ",f.reason," ",f.left())
  test(f.success,"stock")
 print("Checked weather/deadline profiles ",climates.size())
 n.start_world(1)
 test(n.valid(n.a),"initial")
 var p=n.a.cash
 test(n.trade(0,true) and n.trade(0,false) and n.a.cash<p,"spread")
 n.a.cash=0
 test(not n.trade(2,true),"no credit")
 n.a.fuel=0
 test(n.requirement(n.offer(1))!="" and n.shift() and n.a.fuel==2,"emergency labor")
 test(n.staff("hire3") and n.living()==3 and not n.staff("hire4"),"beds")
 test(n.staff("clinic") and n.a.hp[0]==100,"clinic")
 n.a.hp[0]=5
 n.shift()
 test(n.a.hp[0]==0 and n.living()==2,"death")
 for k in range(7):n.shift()
 test(n.a.end=="封冻之夜" and n.valid(n.a),"deadline")
 n.start_world(1)
 n.a.hp=[3,-1,1,-1,-1]
 n.shift()
 test(n.a.end=="无人应答" and n.valid(n.a),"dead")
 n.start_world(1)
 n.target=1
 f.decode(f.STOCK[1])
 test(not n.depart(f),"map lock")
 f.decode(f.STOCK[0])
 test(n.depart(f) and not n.complete(f) and not n.trade(0,true) and not n.shift(),"no premature settlement")
 n.start_world(1)
 for j in [1,3,4,6]:
  n.target=j
  var o=n.offer(j)
  if o.is_empty():push_error("closed");quit(1);return
  while n.a.fuel<o.fuel and n.trade(1,true):pass
  while n.a.food<o.food+2 and n.trade(0,true):pass
  f.decode(f.STOCK[o.map])
  test(n.depart(f),"start")
  drive(n,f)
  test(n.complete(f) and not n.complete(f),"atomic delivery")
  test(n.valid(n.a),"valid after trip")
  if j==1:test(n.a.embargo==0 and 0 not in n.neighbors(),"return closed")
  print(n.a.report)
 test(n.a.city==6 and n.a.end in ["北境同盟","晨星重燃"],"destination")
 var folder=OS.get_environment("ASHLINE_TEST_DIR")
 var path=(folder if folder else "user://").path_join("atlas-%d.dat"%Time.get_ticks_usec())
 test(n.save(path),"save")
 var old=n.a.duplicate(true)
 n.start_world(4)
 test(n.save(path),"replace")
 n.a={}
 test(n.restore(path) and n.a.id==4,"resume")
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_8(1)
 file.close()
 test(n.restore(path) and n.a==old,"recover")
 for suffix in ["",".bak"]:
  DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
 campaigns()
 print("Network tests ",checks," failures=",errors)
 quit(int(errors>0))

func campaigns():
 var victories=0
 var legs=0
 var outcomes={}
 var n=Net.new()
 var f=Fleet.new()
 for id in range(1,13):
  n.start_world(id)
  n.staff("hire3")
  var itinerary=[]
  for route in [[1,3,4,6],[2,3,5,6],[1,3,5,6],[2,3,4,6],[1,2,5,6],[2,1,4,6]]:
   var city=0
   var clear=true
   for i in range(4):
    n.a.city=city
    n.a.step=i
    if route[i] not in n.neighbors():clear=false
    city=route[i]
   if clear:
    itinerary=route
    break
  n.start_world(id)
  n.staff("hire3")
  test(itinerary.size()==4,"itinerary")
  for dest in itinerary:
   n.target=dest
   var o=n.offer(dest)
   if o.is_empty():break
   for i in [1,0]:
    var need=o.fuel if i==1 else o.food
    while n.a[n.KEYS[i]]<need and n.trade(i,true):pass
   f.decode(f.STOCK[o.map])
   if not n.depart(f):break
   for tick in range(3400):
    if f.reason:break
    if not f.shield and not f.passed and f.train.v>f.SAFE[f.map]-.2:f.notch=1
    if f.left()+9<=f.stopping():f.notch=2
    f.step()
    if n.interrupt(f):
     var option=1 if o.event==0 and not f.shield else 0
     if not n.decide(option,f):n.decide(1-option,f)
   if not n.complete(f):break
   legs+=1
  if n.a.end in ["北境同盟","晨星重燃"]:victories+=1
  outcomes[n.a.end]=outcomes.get(n.a.end,0)+1
  test(n.valid(n.a),"campaign state")
 print("Routes ",victories,"/12   legs ",legs,"   ",outcomes)
 test(victories==12,"complete all worlds")
