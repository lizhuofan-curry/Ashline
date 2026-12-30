extends RefCounted
# One local signal per main-line station. Survey bits are optional in v11 saves.
const SITES=["白桦哨站","沉钟水厂","九号铸造厂","长夜信号所","风眼泵站","断桥机修厂","灯船码头"]
const NOTES=["冻湖下还埋着旧铁道。值班室的手摇电台一直在呼叫北港。","泵房的钟声来自管道里的水锤。运转间还藏着一批冬储粮。","铸锭模具冻在地板上。吊车最后一次转动是在撤离的前夜。","守台人留下了一本列车时刻表，末页的班次通向晨星港。","风轮转过一圈，油泵就响一声。山脊下面埋着巨大的储油罐。","红漆扳手仍挂在工位上。地沟里排着等待检修的转向架。","浓雾里传来雾笛。搁浅的灯船正等待最后一次补给。"]
const LINE=[0,1,2,0,1,2,0]
const LENGTH=[218,260,296,274,318,334,360]
const GRADES=[[3,8,0,4,1],[7,16,11,2,-3],[-6,6,15,0,3],[12,0,-7,8,2],[15,23,2,6,-4],[-7,1,12,9,2],[0,2,0,-2,0]]
const CARGO=[1,0,2,0,1,2,0]
const COUNT=[3,5,3,5,3,4,6]
const FACTIONS=["铁路同盟","拾荒帮","黑旗军"]
const COLORS=[Color("65edcc"),Color("fbc071"),Color("ff7662")]
const KIND=["隐蔽车站","废弃工业区","废弃工业区","隐蔽车站","废弃工业区","废弃工业区","隐蔽车站"]
static func valid(a):
 var known=0
 for i in a.seen:known|=1<<i
 var superset=known
 for key in ["scanned","cleared","beacons"]:
  var bits=a.get(key,0)
  if typeof(bits)!=TYPE_INT or bits<0 or (bits&superset)!=bits:return false
  superset=bits
 return true
static func has(a,key,i):
 return bool(a.get(key,0)&(1<<i))
static func known(n):
 var ids=n.a.seen.duplicate()
 for r in n.TRACKS:
  if r[0] in n.a.seen or r[1] in n.a.seen:
   for i in [r[0],r[1]]:
    if i not in ids:ids.append(i)
 return ids
static func faction(n,i):
 if has(n.a,"beacons",i):return 0
 var base=posmod(n.a.id*5+i*7+n.a.step*(1+i%2),3)
 for edge in n.TRACKS:
  if i in [edge[0],edge[1]] and has(n.a,"beacons",edge[0]+edge[1]-i):return maxi(0,base-1)
 return base
static func subsidy(n,i):
 return 8 if n.a.get("beacons",0) and faction(n,i)==0 else 0
static func scan(n):
 var i=n.a.city
 if n.active or n.a.end or has(n.a,"scanned",i):return false
 n.a.scanned=n.a.get("scanned",0)|(1<<i)
 return true
static func supply(n):
 var i=n.a.city
 return COUNT[i]+int(faction(n,i)==1)
static func money(n):
 return [12,12,26][faction(n,n.a.city)]
static func seconds(n):
 var i=n.a.city
 return [44,55,62,49,62,69,54][i]+[6,0,-4][faction(n,i)]
static func configure(n,f):
 var i=n.a.city
 f.decode(["FT1-01-0042","FT1-11-1042","FT1-21-0042"][LINE[i]])
 f.train.route[5]=float(LENGTH[i])
 f.train.grade=GRADES[i].duplicate()
 f.crossing=roundf(LENGTH[i]*.46)
 f.bonus_seconds=seconds(n)-f.LIMIT[f.map]
static func settle(n,f,site,relay):
 var a=n.a
 if n.active or a.end or site!=a.city or not f.success or not has(a,"scanned",site) or has(a,"cleared",site):return ""
 var key=n.KEYS[CARGO[site]]
 var amount=mini(supply(n),30-a[key])
 var coins=money(n)
 a.cleared=a.get("cleared",0)|(1<<site)
 if relay:
  a.beacons=a.get("beacons",0)|(1<<site)
  return SITES[site]+"已接入同盟    /    运往同盟车站的委托加付 8 币"
 a[key]+=amount
 a.cash+=coins
 return SITES[site]+"已回收    /    "+n.GOODS[CARGO[site]]+" +%d    铁路币 +%d"%[amount,coins]
