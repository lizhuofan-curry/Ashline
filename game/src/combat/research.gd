extends RefCounted
# Branch ids 1..4, 0 = factory configuration. Station-only changes.
const TYPES=["标准","重装防御","高速突围","火力压制","资源生产"]
const GUNS=["制式炮","震荡炮","速射炮","重型炮","磁轨回收炮"]
const NODES=[["复合衬板","震荡炮","应急隔舱"],["增压电机","速射炮","变速规避"],["液冷回路","重型炮","余热排放"],["随车工坊","磁轨回收炮","余电制油"]]
const DETAILS=[
 [["拦截持续 1.6 秒，复位只需 4 秒。","每节车增重 1 吨，注意轴重。"],["命中炮塔时造成 2 点基础伤害。","装填较慢，优先压制敌方齐射。"],["每次交火自动抵消首次漏防。","无需按键，之后仍需主动拦截。"]],
 [["机车额定功率提高 18%。","电池容量减少 2 kWh，注意车钩。"],["每 0.55 秒可发射一次。","单发更省电，连续开火仍会过热。"],["变速规避门槛降至 0.6 m/s。","锁定期间调整挡位，留意限速。"]],
 [["炮管散热速度提高 50%。","冷却系统占用 1.5 kWh 容量。"],["每发造成 2 点基础伤害。","热量与耗电更高，装填更久。"],["击毁炮塔或电源后散热 45%。","同时解除过热锁定。"]],
 [["每次交付额外生产 1 个零件。","工坊占用 2.5 kWh 容量。"],["击毁敌方炮塔或电源可回收零件。","每场限 1 个，成功交付后入库。"],["进站余电至少 4 kWh 时制取燃料。","消耗 4 kWh，额外获得 1 燃料。"]]]
const COLOR=[Color("d8d8cc"),Color("78cde0"),Color("9ed59e"),Color("ff9769"),Color("f3c677")]
const COST=[2,2,3]
const ENERGY=[.12,.17,.09,.31,.15]
const HEAT=[34,31,25,56,29]
const LOAD=[17,24,11,32,21]
static func initial():
 return {"points":4,"levels":[0,0,0,0],"body":0,"gun":0}
static func valid(t,days):
 if typeof(t)!=TYPE_DICTIONARY or typeof(t.get("levels"))!=TYPE_ARRAY or t.levels.size()!=4:return false
 for k in ["points","body","gun"]:
  if typeof(t.get(k))!=TYPE_INT or t[k]<0 or t[k]>22:return false
 var bits=t.get("relics",0)
 if typeof(bits)!=TYPE_INT or bits<0 or bits>3 or int(bits&1)+int((bits&2)>0)>days:return false
 var total=t.points
 for lv in t.levels:
  if typeof(lv)!=TYPE_INT or lv<0 or lv>3:return false
  total+=[0,2,4,7][lv]
 if total>4+2*days:return false
 return t.body<=4 and t.gun<=4 and (not t.body or t.levels[t.body-1]>=1) and (not t.gun or t.levels[t.gun-1]>=2)
static func use_node(t,row,col):
 if row not in range(4) or col not in range(3):return "无效节点"
 var level=t.levels[row]
 if col>level:return "请先研发左侧的前置技术"
 if col==level:
  if t.points<COST[col]:return "研发点不足，完成一次交付可获得 2 点"
  t.points-=COST[col]
  t.levels[row]+=1
 if col==1:t.gun=row+1
 else:t.body=row+1
 return ""
static func label(t):
 return TYPES[t.body]+"  /  "+GUNS[t.gun]
const RELICS=["","双联继电器","相变散热片"]
const REWARDS=["","拦截延长 0.25 秒","炮管散热提升 20%"]
const BOSSES=["","铁棺号","灯塔号"]
var relics=0
var body=0
var gun=0
var enhanced=false
func configure(t):
 relics=t.get("relics",0)
 body=t.body
 gun=t.gun
 enhanced=body>0 and t.levels[body-1]==3
func capacity_cost():
 return [0.0,0.0,2.0,1.5,2.5][body]
func duration():
 return (32 if body==1 else 22)+(5 if relics&1 else 0)
func cooling():
 return (1.5 if body==3 else 1.0)*(1.2 if relics&2 else 1.0)
func recharge():
 return 80 if body==1 else 104
func dodge():
 return .6 if body==2 and enhanced else 1.1
func firepower(target):
 return 2 if gun==3 or (gun==1 and target==1) else 1
