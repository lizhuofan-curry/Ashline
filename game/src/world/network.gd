extends "res://src/world/survival.gd"
# Reuse the original crew, health rules and rotating save writer with a
# separate itinerary schema. A day advances only on arrival or a depot shift.
const Frontier=preload("res://src/world/frontier.gd")
const Fleet=preload("res://src/train/freight.gd")
const Tech=preload("res://src/combat/research.gd")
const DAYS=9
const CITIES=["北港","冰湖镇","灰井","石脊城","雾岭","残桥镇","晨星港"]
const TRACKS=[[0,1,0],[0,2,1],[1,2,0],[1,3,1],[2,3,2],[1,4,0],[2,5,2],[3,4,0],[3,5,1],[4,5,1],[4,6,2],[5,6,0]]
const GOODS=["口粮","燃料","零件"]
const KEYS=["food","fuel","parts"]
const TARIFF=[[4,10,11],[3,15,14],[7,7,15],[6,12,7],[4,14,12],[8,8,8],[9,15,14]]
const TASK=["物资运输","救援专列","高危急送"]
const HAZARD=["黑旗列车","废弃站台","铁路封锁"]
var watch=preload("res://src/crew/watch.gd").new()
var target=-1
var choice=-1
var active=false
var trip={}
var path="user://network-11.dat"

func start_world(number):
 if not super.begin(number):return false
 a.version=11
 a.fatigue=[0,0,0,0,0]
 a.tech=Tech.initial()
 a.fleet=Fleet.Damage.empty_stock()
 a.cash=75
 a.city=0
 a.seen=[0]
 a.plans=Fleet.STOCK.duplicate()
 a.report="北港调度站已上线。九天内经过五座不同城市，最后抵达晨星港。"
 a.parts=3
 a.fuel=5
 a.food=7
 a.hp[2]=100
 a.embargo=-1
 a.supplied=-1
 select_first()
 return true
func closed():
 if a.embargo>=0:return a.embargo
 return posmod(a.id*7+a.step*5+7,TRACKS.size())
func link(city):
 for i in range(TRACKS.size()):
  var r=TRACKS[i]
  if (r[0]==a.city and r[1]==city) or (r[1]==a.city and r[0]==city):return i
 return -1
func neighbors():
 var list=[]
 for j in range(CITIES.size()):
  var id=link(j)
  if id>=0 and id!=closed():list.append(j)
 return list
func select_first():
 active=false
 trip={}
 choice=-1
 var list=neighbors()
 target=list[0]
 for j in list:
  if j not in a.seen:
   target=j
   break
func price(city,i):
 var rebate=2 if city==a.city and a.supplied==i else 0
 return maxi(1,TARIFF[city][i]+posmod(a.id+3*a.step+city*7+i*2,5)-2-rebate)
func offer(city):
 var i=link(city)
 if i<0 or i==closed():return {}
 var m=TRACKS[i][2]
 var job=posmod(a.id-1+i+a.step*2,3)
 var event=posmod(a.id+i*2+a.step+city,3)
 var grant=Frontier.subsidy(self,city)
 var payout=34+grant+8*m+[0,6,21][job]+posmod(city*7+a.id+a.step*3,9)
 return {"grant":grant,"edge":i,"dest":city,"map":m,"job":job,"event":event,"pay":payout,
 "fuel":2+int(m==2),"food":living()+(2 if job==1 else 0),
 "wind":Sim.ROUTES[m][4]+posmod(a.id+2*i+a.step+city*3,3)-1,
 "time":(4 if a.hp[1]>0 else 0)-(8 if job==2 else 0)}
func requirement(o):
 if o.is_empty():return "该段目前无法通行"
 if a.fuel<o.fuel:return "燃料不足，前往集市或在车站做工"
 if o.job==1 and a.food<2:return "救援需预留 2 份口粮"
 return ""
func trade(i,buy):
 if active or a.end or i<0 or i>2:return false
 var k=KEYS[i]
 var value=price(a.city,i)
 if buy:
  if a.cash<value or a[k]>=30:return false
  a.cash-=value
  a[k]+=1
 else:
  if a[k]<=0:return false
  a.cash+=maxi(1,value-2)
  a[k]-=1
 return true
func staff(id):
 if active or a.end:return false
 if id=="clinic":
  if a.parts<1 or not a.hp.any(func(h):return h>0 and h<100):return false
  a.parts-=1
  health(25)
  a.smoke=0
  return true
 if id in ["hire1","hire2","hire3","hire4"]:return act(id)
 return false
func shift():
 if active or a.end:return false
 a.fuel=mini(30,a.fuel+2)
 a.cash+=12
 var loss=health(-6)
 a.embargo=-1
 a.supplied=-1
 advance_day(CITIES[a.city]+" 做工    +12 币    +2 燃料    健康 −6"+loss)
 return true
func read_file(file):
 var data=super.read_file(file)
 if data and not data.has("fleet"):data.fleet=Fleet.Damage.empty_stock()
 if data and not data.has("tech"):data.tech=Tech.initial()
 return data
func rebuild_stock(k):
 if active or a.end or k<0 or k>5:return false
 var price_parts=Fleet.Damage.bill(a.fleet,k)
 if not price_parts or price_parts>a.parts:return false
 a.parts-=price_parts
 a.fleet[k]=[]
 return true
func depart(f):
 var o=offer(target)
 if active or a.end or requirement(o) or f.map!=o.map or f.blocked():return false
 f.load_stock(a.fleet,a.tech)
 if f.blocked():return false
 watch.begin(a,f)
 trip=o
 trip.design=f.code()
 trip.salvage=0
 trip.battle=[]
 trip.boss=0
 trip.trophy=0
 choice=-1
 active=true
 f.bonus_seconds=o.time
 f.train.wind=o.wind
 if a.hp[4]>0:
  f.damage.reserve+=1.5
  f.capacity+=1.5
  f.train.route[8]=f.capacity
 return true
func interrupt(f):
 return active and choice<0 and f.train.x>=f.train.route[5]*.28
func options(armored):
 # label, coins, food, fuel, parts, health, help
 match trip.event:
  0:return [["装甲护送" if armored else "强行突围",0,0,0,0,0 if armored else -23,0],["缴纳通行费",-15,0,0,0,0,0]]
  1:return [["搜索货库",0,3,0,1,-8,0],["接济滞留者",0,-2,0,0,0,1]]
  _:return [["修复道岔",0,0,0,-1,0,1],["徒手清障",0,0,0,0,-14,0]]
func possible(c):
 return a.cash+c[1]>=0 and a.food+c[2]>=(2 if trip.job==1 else 0) and a.parts+c[4]>=0
func decide(i,f):
 if not interrupt(f) or i not in [0,1] or not possible(options(f.shield)[i]):return false
 choice=i
 return true
func bounty(m):
 return 1 if m==0 else 2
func fight(f,challenge=false):
 if not interrupt(f) or trip.event!=0 or f.reason:return false
 trip.boss=bounty(trip.map) if challenge else 0
 choice=2
 return true
func complete(f):
 if not active or choice<0 or not f.success or f.map!=trip.map or f.draft()!=trip.design:return false
 if choice==2 and (trip.event!=0 or trip.battle.is_empty()):return false
 var c=trip.battle if choice==2 else options(f.shield)[choice]
 if not possible(c):return false
 var hungry=a.food+c[2]<trip.food
 var damage_value=10-(6 if a.hp[3]>0 else 0)+(35 if hungry else 0)+(6 if trip.job==2 else 0)-c[5]
 var money=trip.pay+c[1]+(f.payload-Fleet.TARGET[f.map])/10
 var workshop=f.kit.body==4
 var refine=workshop and f.kit.enhanced and f.train.remaining()>=4
 if refine:f.train.used+=4.0
 a.tech.points+=2
 a.cash+=money
 a.food=clampi(a.food+c[2]-trip.food,0,30)
 a.fuel=mini(30,a.fuel-trip.fuel+int(refine))
 watch.finish(a)
 a.parts=clampi(a.parts+int(watch.sorted_cargo)+c[4]+int(a.hp[2]>0)+trip.salvage+f.damage.spare_delta+int(workshop),0,30)
 f.damage.sync_stock(f,a.fleet,true)
 a.help+=c[6]+int(trip.job==1)
 var loss=health(-damage_value)
 # A temporary clearance lets this train through, but the line then closes.
 a.embargo=trip.edge if trip.event==2 and choice==1 else -1
 a.supplied=[2,0,1][trip.job]
 a.city=trip.dest
 if a.city not in a.seen:a.seen.append(a.city)
 a.plans[f.map]=f.code()
 var incident=("    脱钩 %d 节"%f.damage.removed.size() if f.damage.removed else "")+("    待修" if f.damage.damaged() else "")
 if watch.sorted_cargo:incident+="    分拣 +1 件"
 if trip.grant:incident+="    含同盟 +8 币"
 if workshop:incident+="    工坊 +1 件"+(" +1 油" if refine else "")
 if choice==2 and trip.boss and trip.trophy==trip.boss:
  var bits=a.tech.get("relics",0)
  if not (bits&trip.boss):
   a.tech.relics=bits|trip.boss
   incident+="    获得"+Tech.RELICS[trip.boss]
 advance_day("%s · %s    %s    +%d 币    健康 −%d"%[CITIES[a.city],TASK[trip.job],c[0],money,damage_value]+("    缺粮" if hungry else "")+loss+("    回收零件" if trip.salvage else "")+("    回程封锁" if a.embargo>=0 else "")+incident)
 return true
func advance_day(report):
 for i in range(5):
  if a.hp[i]==0 and a.get("smoke",0)&(1<<i):a.smoke&=~(1<<i)
 a.report=report
 a.journal.append(report)
 a.step+=1
 if not living():a.end="无人应答"
 elif a.city==6 and a.seen.size()>=5:a.end="北境同盟" if a.help>=3 else "晨星重燃"
 elif a.step>=DAYS:a.end="封冻之夜"
 select_first()
func valid(d):
 if typeof(d)!=TYPE_DICTIONARY or d.get("version")!=11:return false
 if d.has("fleet") and not Fleet.Damage.valid(d.fleet):return false
 for k in ["id","step","food","fuel","parts","cash","city","help"]:
  if typeof(d.get(k))!=TYPE_INT or d[k]<0 or d[k]>10000:return false
 if d.has("tech") and not Tech.valid(d.tech,d.step):return false
 if d.id<1 or d.id>12 or d.city>=7 or d.step>DAYS:return false
 if typeof(d.get("embargo"))!=TYPE_INT or d.embargo< -1 or d.embargo>=TRACKS.size():return false
 if typeof(d.get("supplied"))!=TYPE_INT or d.supplied< -1 or d.supplied>=3:return false
 for key in KEYS:
  if d[key]>30:return false
 for k in ["hp","seen","plans","journal","rooms"]:
  if typeof(d.get(k))!=TYPE_ARRAY:return false
 if d.get("pending")!=false or d.rooms.size() or d.hp.size()!=5 or d.plans.size()!=3:return false
 if typeof(d.get("report"))!=TYPE_STRING or d.journal.size()!=d.step:return false
 for msg in d.journal:
  if typeof(msg)!=TYPE_STRING:return false
 for hp in d.hp:
  if typeof(hp)!=TYPE_INT or hp< -1 or hp>100:return false
 if d.hp[0]<0 or d.hp.filter(func(h):return h>0).size()>3:return false
 if 0 not in d.seen or d.city not in d.seen or d.seen.size()>d.step+1:return false
 for city in d.seen:
  if typeof(city)!=TYPE_INT or city<0 or city>6 or d.seen.count(city)!=1:return false
 if not watch.valid(d) or not Frontier.valid(d):return false
 var f=Fleet.new()
 for i in range(3):
  if not f.decode(d.plans[i]) or f.map!=i or f.blocked():return false
 var ending=""
 if not d.hp.any(func(h):return h>0):ending="无人应答"
 elif d.city==6 and d.seen.size()>=5:ending="北境同盟" if d.help>=3 else "晨星重燃"
 elif d.step==DAYS:ending="封冻之夜"
 return d.get("end")==ending
