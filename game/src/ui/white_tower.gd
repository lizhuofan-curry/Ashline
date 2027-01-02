extends "res://src/ui/signals.gd"
# The three chapter orders share the same cab as independent delivery but
# never enter the leaderboard or encode a challenge with different physics.
static func view(g):
 g.held=false
 g.show_panel(g.story.screen())
static func depart(g):
 var train=g.story.train()
 if not train:return
 g.restart(train.m)
 g.s=train
 g.ride.reset(train)
 g.clean=false
 g.story.message=""
static func arrive(g):
 if not g.s.medal():
  g.show_panel("story_fail")
 elif g.story.commit("arrive",g.s):view(g)
 else:g.show_panel("story_write")
static func act(g,id):
 var b=g.story
 if id=="story" and g.panel=="title":
  b.open(g.record_path+".tower")
  view(g)
  g.sound(5)
  return true
 if not b.active:return false
 if id=="retry" and g.panel in ["story_fail","","pause"]:
  depart(g)
  return true
 if id=="story_book" and g.panel in ["","story_ready","story_call","story_end","story_report","story_fail"]:
  b.journal_origin=g.panel
  g.show_panel("story_book")
  g.sound(0)
  return true
 if not g.panel.begins_with("story_"):
  if id in ["tour","leave_ask","yard","maps","risk","share"]:
   g.show_panel("story_leave")
   return true
  return id in ["3","yes","new","next","load"]
 if id=="screen":return false
 if id=="story_back":
  match g.panel:
   "story_leave":g.dismiss()
   "story_book":
    if b.journal_origin=="":g.dismiss()
    else:g.show_panel(b.journal_origin)
   "story_confirm","story_fail":view(g)
   "story_write":g.show_panel("story_abandon")
   "story_abandon":g.show_panel("story_write")
   _:g.go_title()
 elif id=="story_home" and g.panel!="story_write":g.go_title()
 elif id=="story_save" and g.panel=="story_write":arrive(g)
 elif id=="story_abandon" and g.panel=="story_abandon":g.go_title()
 elif id=="story_drive" and g.panel=="story_ready":depart(g)
 elif id=="story_return" and g.panel in ["story_fail","story_leave"]:view(g)
 elif id=="story_again" and g.panel=="story_end":g.show_panel("story_confirm")
 elif id=="story_copy" and g.panel in ["story_report","story_end"]:
  DisplayServer.clipboard_set(b.summary())
  b.message="已复制本趟手记"
 elif id=="story_start" and g.panel=="story_confirm":
  if b.commit("again"):view(g)
 elif id in ["story_new","story_pick0","story_pick1","story_pick2","story_next","story_rig","story_revise"] and g.panel==b.screen():
  if b.commit(id.trim_prefix("story_")):view(g)
 else:return true
 g.sound(0)
 return true

# Bespoke dispatch artwork on the existing 1440 × 810 logical canvas.
const IRON=Color("101c2b")
const EDGE=Color("3a5060")
const BIOS=[
 ["苏禾","随车医生","她把冰湖候车室改成了诊所。","最后一张病床，是用车门拼的。","峰温低于 95°C，每次为后续争取 3 秒"],
 ["沈桐","机械师","他在石脊轧过十年钢。","白塔的最后一副开关出自他手。","多交 2 块，每次为后续补充 0.8 kWh"]]
const FACES=[
 ["....dddddd....","...dwwwwwwd...","..dwwwrwwwwd..","..dwwrrrwwwd..",".ddwwwrwwwwdd.",".dhhhhhhhhhhhd",".dhhssssssshhd",".dhssdswsdsshd",".dhssdswsdsshd",".dhsssssassshd",".dhhassssashhd",".ddhhhaaaahhdd","..dwwwrrrrwwd.",".dwwwwdrrdwwwd","dwwwwwdwwdwwww","dwwwrwwddwwwww"],
 [".....dddd.....","...dyyyyyyd...","..dyywwyyyyd..","..dyywwyyyyd..",".ddyyyyyyyydd.","dyyyyyyyyyyyyd",".dddddddddddd.",".dhaawwaaawahd",".dhddbdddbddhd",".dhasasssashhd","..dhsssaasshd.","..dhhaaaahhhd.","...dhhhhhhd...","..dyydwwdyyd..",".dyhydwwdyhyd.","dyyhyhddhyhyyd"]]
static func portrait(g,x,y,i):
 var pal={"d":DARK,"w":PAPER,"r":Color("e55a38"),"h":Color("43333a"),"s":Color("ffc08b"),"a":Color("b16646"),"y":GOLD,"b":MINT}
 var face=FACES[i]
 for j in range(face.size()):
  for k in range(face[j].length()):
   var c=face[j][k]
   if pal.has(c):g.box(x+6*k,y+6*j,6,6,pal[c])
static func station(g,index):
 var b=g.story
 var color=[Color("ecf4ff"),Color("97b7d2"),Color("ffc888")][index]
 g.draw_texture_rect(g.SCENERY[index],Rect2(0,-96,1440,725),false,color)
 g.box(0,0,1440,436,Color(.025,.07,.115,.19))
 # Semaphore tower, insulators and a train waiting by the relay box.
 for px in [873,1288]:
  for i in [-1,1]:
   g.line(px+12*i,106,px+35*i,356,IRON,7)
   for j in range(4):
    g.line(px+(12+5*j)*i,110+55*j,px-(17+5*j)*i,165+55*j,IRON,3)
  g.box(px-45,137,90,6,IRON)
  g.box(px-6,86,12,36,IRON)
  g.box(px-4,79,8,12,GOLD)
  g.world.glow(g,px,85,33,36,Color(1,.48,.11,.85))
  for dx in [-41,-30,27,38]:g.box(px+dx,128,5,12,IRON)
 for h in [127,141]:
  for n in range(32):
   var u=n/32.
   var v=(n+1)/32.
   g.line(904+355*u,h+143*u*(1-u),904+355*v,h+143*v*(1-v),IRON,2)
 if g.panel=="story_end":lights(g,b.a.log[2].pick)
 g.draw_set_transform(Vector2(54,-13),0,Vector2(.92,.92))
 g.box(935,426,88,9,IRON)
 for j in [0,1]:
  var x=669+j*356
  g.wheels(x,0)
  var i=3 if j else 2
  g.draw_texture_rect_region(g.CARS,Rect2(x,296,317,154),g.ATLAS[i],color)
  if j:g.world.headlight(g,x)
 g.draw_set_transform(Vector2.ZERO)
 g.box(0,444,1440,366,DARK)
 g.box(0,442,1440,5,EDGE)
 for i in range(22):
  var x=i*66
  var left=Color(DARK,.99*(1.-smoothstep(485,1070,x)))
  var right=Color(DARK,.99*(1.-smoothstep(485,1070,x+66)))
  g.draw_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+66,0),Vector2(x+66,447),Vector2(x,447)]),PackedColorArray([left,right,right,left]))
 for k in range(20):
  g.box(0,k*8,1440,8,Color(DARK,.72*(1.-k/20.)))
  g.box(0,437-k*6,1440,6,Color(DARK,.32*(1.-k/20.)))
 var lap=1 if b.a.is_empty() else b.a.lap
 icon(g,107,90,"junction",GOLD,1.36)
 g.text(144,100,"白塔来电    /    第 %d 周目"%lap,25,GOLD)
 if g.panel not in ["story_write","story_abandon","story_damaged","story_confirm","story_leave","story_book"]:
  button(g,954,53,188,86,"手记","story_book",false,"book",23)
  button(g,1163,53,192,86,"主页","story_home",false,"back",23)
 if b.message!="" and g.panel!="story_damaged":
  cut(g,777,169,580,61,DARK,7,EDGE)
  g.mid(1067,208,b.message,21,GOLD)
static func lights(g,pick):
 # The two districts in the closing night panorama are powered separately.
 for k in range(26):
  g.box(0,124+12*k,1440,12,Color(.04,.09,.2,minf(.5,k*.07)))
 for side in range(2):
  var x=843+side*343
  var lit=pick==side or pick==2
  var tint=MINT if side==0 else GOLD
  for n in range(7):
   var h=83+posmod(n*n*53+side*28,83)
   g.box(x-106+n*47,402-h,48,h,Color("172232"))
  g.box(x-64,214,193,198,IRON)
  for n in range(7):g.box(x-63,216+26*n,190,3,Color("253349"))
  g.box(x-71,206,208,9,EDGE)
  if side==0:
   g.box(x,167,38,40,IRON)
   var cross=tint if lit else EDGE
   g.box(x+14,172,10,29,cross)
   g.box(x+5,181,28,10,cross)
  else:
   for j in range(2):
    g.box(x+41*j,148+j*19,24,59-j*19,IRON)
    g.box(x+41*j-4,148+j*19,32,6,tint if lit else EDGE)
  for j in range(8):
   var pane=tint if lit and (j+side*3)%5!=0 else EDGE
   g.box(x-51+j*21,225,14,22,pane)
   g.box(x-51+j*21,232,14,2,IRON)
   g.box(x-52+j*21,247,16,3,EDGE)
  for j in range(2):
   g.box(x-57+j*172,211,6,115,EDGE)
   g.box(x-57+j*172,215,6,4,DIM)
  if lit:g.world.glow(g,x+22,216,172,88,Color(tint,.38))
static func heading(g,title,subtitle):
 g.text(87,185,title,49,PAPER)
 g.text(91,238,subtitle,25,MINT)
static func voice(g,i,line,reply):
 portrait(g,94,289,i)
 g.text(207,300,BIOS[i][0]+"    /    "+BIOS[i][1],22,GOLD)
 for j in range(2):
  var label=[line,reply][j]
  var size=26
  while size>20 and g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>444.:size-=1
  g.text(207,345+41*j,label,size,PAPER)
static func options(g):
 var b=g.story
 var i=b.step()
 heading(g,b.CHAPTERS[i],"第 %d 章    %s   —   %s    /    %s"%[i+1,b.STOPS[i],b.STOPS[i+1],b.Sim.ROUTES[i][0]])
 match i:
  0:voice(g,0,"旧站还有六个人，雪已经封了门。","发电机和人，尾厢只能装下一样。")
  1:
   var previous="矿工们把病人抬到了月台。" if b.a.log[0].pick==0 else "工区的抢修车终于开动了。"
   voice(g,1,previous,"现在，伤员和抢修队都在等车。")
  2:
   if b.shared(b.a):voice(g,1,"两边都肯出人，能再架一条线。","多带四块钢板，就可以同时合闸。")
   else:voice(g,0,"只剩一条供电线。","诊所和工厂，哪边先等到天亮？")
 var tip="选一项委托，到站后生效。多交 2 块钢板，另一方也会支持你。"
 if i==2:tip="两地都支持你，可以同时为两地供电。" if b.shared(b.a) else "双线未开通。下次分别援助两地，或在前两章任一章多交 2 块。"
 g.text(87,510,tip,25,GOLD)
 var width=(1260-28*(b.count()-1))/b.count()
 for k in range(b.count()):
  var opt=b.OPTIONS[i][k]
  var x=90+(width+28)*k
  var id="story_pick"+str(k)
  var over=hit(g,x,551,width,183,id) or g.nav.selected==id
  var tint=[MINT,GOLD,PAPER][k]
  cut(g,x,551,width,183,Color("244153") if over else Color("142837"),13,tint if over else EDGE)
  g.box(x+14,574,6,136,tint)
  g.text(x+46,598,["冰湖诊所","石脊工区","联合线路"][k],23,tint)
  g.text(x+46,654,opt[0],32,PAPER)
  g.text(x+46,701,"交付 %d 块    /    载重 %.2f 吨"%[b.target(i,k,b.a.lap),opt[1]*.001],23,DIM)
  icon(g,x+width-44,635,"arrow",tint,1.4)
static func ready(g):
 var b=g.story
 var i=b.step()
 var s=b.train()
 heading(g,b.current()[0],"%s    /    %d 秒内交付 %d 块钢板"%[s.route[0],s.route[6],s.route[7]])
 var guides=["先提速，再开炉。够数后就关炉。","344 米处验货 6 块，提前开炉。","热风会拖慢散热，发车前先开泵。"]
 voice(g,i%2,guides[i],"保住尾厢，才能把委托送到。")
 var rig=b.a.rig
 g.text(90,509,b.RIGS[rig]+"    /    "+b.RIG_NOTES[rig],27,PAPER)
 g.text(90,565,"车重 %.2f 吨    ·    可用电量 %.1f kWh    ·    时限 %d 秒"%[s.mass()*.001,s.remaining(),s.route[6]],24,MINT)
 g.text(90,610,"峰温低于 95°C 可赢得苏禾信任，多交 2 块可赢得沈桐信任。",22,DIM)
 button(g,90,650,288,94,"重选委托","story_revise",false,"back",25)
 if b.slots(b.a)>1:button(g,401,650,361,94,"切换改装","story_rig",false,"settings",25)
 else:g.text(426,707,"到达冰湖解锁蓄电组",23,DIM)
 button(g,942,650,408,94,"进入驾驶台","story_drive",true,"train",27)
static func report(g):
 var b=g.story
 var i=b.step()-1
 var row=b.a.log[i]
 var final=i==2
 var extra=row.plates-b.target(i,row.pick,b.a.lap)
 if final:
  heading(g,b.TITLES[row.pick],"结局收集    %d / 3     ·     沿途接走 %d 人"%[b.a.seen.size(),b.passengers()])
  voice(g,0 if row.pick!=1 else 1,b.EPILOGUES[row.pick][0],b.EPILOGUES[row.pick][1])
 else:
  heading(g,"抵达"+b.STOPS[i+1],b.OPTIONS[i][row.pick][0]+"    /    委托完成")
  var outcome=[["六个人都上了来接站的雪橇。","发电机一响，工区又能开工了。"],["四名伤员已送到山下的医院。","新轨一路铺向了白塔。"]]
  voice(g,row.pick,outcome[i][row.pick],"多出的钢板换来了另一边的支持。" if extra>=2 else "趁天还没亮，赶往下一站吧。")
 g.text(90,512,"已交付 %d 块    ·    用时 %.2f 秒    ·    峰温 %.1f°C"%[row.plates,row.ticks*.05,row.peak*.01],26,PAPER)
 if final:
  g.text(90,568,"再次启程保留所有改装与结局，每章多交 2 块钢板。",24,GOLD)
  button(g,90,647,332,94,"复制手记","story_copy",false,"book",25)
  button(g,926,647,424,94,"开启下一周目","story_again",true,"train",26)
 else:
  var rep=b.reputation(b.a)
  var bonds=b.trust(b.a)
  g.text(90,563,"诊所声望 %d    /    工区声望 %d      ·      苏禾争取 %d 秒    ·    沈桐补电 %.1f kWh"%[rep[0],rep[1],bonds[0]*3,bonds[1]*.8],24,MINT)
  g.text(90,610,("永久解锁    "+b.RIGS[i+1]) if b.a.lap==1 else "所有改装已解锁",23,GOLD)
  button(g,90,647,350,94,"复制手记","story_copy",false,"book",25)
  button(g,926,647,424,94,"接听下一封急电","story_next",true,"arrow",26)
static func book(g):
 var b=g.story
 var rep=b.reputation(b.a)
 var bonds=b.trust(b.a)
 g.box(0,0,1440,810,DARK)
 icon(g,116,95,"book",GOLD,1.4)
 g.text(155,107,"同行手记    /    第 %d 周目"%b.a.lap,30,PAPER)
 button(g,1130,53,220,88,"返回","story_back",true,"back",24)
 for i in range(2):
  var x=89+i*644
  cut(g,x,176,619,253,Color("142736"),12,EDGE)
  portrait(g,x+36,211,i)
  g.text(x+146,233,BIOS[i][0]+"   /   "+BIOS[i][1]+"     ·     信任 %d"%bonds[i],26,GOLD)
  g.text(x+146,282,BIOS[i][2],23,PAPER)
  g.text(x+146,319,BIOS[i][3],23,PAPER)
  g.text(x+38,388,BIOS[i][4],23,MINT)
 g.text(90,491,"诊所声望 %d    /    工区声望 %d    ·    各有 1 点即可在终章同时供电"%[rep[0],rep[1]],25,GOLD)
 for i in range(3):
  var done=i<b.step()
  var y=549+i*53
  var row=b.a.log[i] if done else {}
  var label=b.OPTIONS[i][row.pick][0]+"    ·    %d 块    /    %.2f 秒"%[row.plates,row.ticks*.05] if done else ("待发车" if i==b.step() else "尚未抵达")
  g.text(91,y,"0%d     %s"%[i+1,b.STOPS[i+1]],23,DIM)
  g.text(366,y,label,23,PAPER if done else DIM)
  g.text(1050,y,b.RIGS[row.rig] if done else "—",22,MINT if done else DIM)
 g.box(90,689,1260,3,EDGE)
 var names=[]
 for i in range(3):names.append(b.TITLES[i] if i in b.a.seen else "未解锁")
 g.text(90,744,"结局    %d / 3       "%b.a.seen.size()+"     ·     ".join(names),24,GOLD)
static func render(g):
 var b=g.story
 if g.panel=="story_book":
  book(g)
  return
 var i=0 if b.a.is_empty() else clampi(b.step()-int(b.a.report),0,2)
 station(g,i)
 match g.panel:
  "story_call":options(g)
  "story_ready":ready(g)
  "story_report","story_end":report(g)
  "story_fail":
   heading(g,g.s.reason,"委托未完成    /    "+b.current()[0])
   g.text(93,332,"已制 %d / %d 块    ·    峰温 %.1f°C"%[g.s.plates(),g.s.route[7],g.s.peak],25,PAPER)
   g.text(90,517,g.next_tip(),25,GOLD)
   g.text(90,575,"本章选择和改装已保留。之前的交付与信任不受影响。",23,DIM)
   button(g,90,647,340,94,"重新整备","story_return",false,"settings",25)
   button(g,936,647,414,94,"重试本章","retry",true,"train",26)
  "story_write":
   heading(g,"已送达，尚未保存","本次交付仍在内存中")
   g.text(89,533,"检查磁盘空间后重试保存。退出应用会丢失这次交付。",24,GOLD)
   button(g,90,647,290,94,"退出选项","story_back",false,"back",24)
   button(g,925,647,425,94,"重试保存","story_save",true,"book",25)
  "story_abandon":
   heading(g,"放弃本次交付？","下次从上一次成功保存的位置继续")
   g.text(90,520,"已到站的这一趟将不会计入战役进度。",25,GOLD)
   button(g,90,647,340,94,"返回保存","story_back",true,"back",25)
   button(g,930,647,420,94,"放弃交付并退出","story_abandon",false,"",25)
  "story_leave","story_confirm","story_damaged":
   var damaged=g.panel=="story_damaged"
   var again=g.panel=="story_confirm"
   var title="存档异常" if damaged else ("开启下一周目？" if again else "返回战役整备？")
   heading(g,title,"白塔来电    /    剧情战役")
   var text_="将重新开始本趟战役，旧战役进度无法找回。" if damaged else ("本趟手记将清空。保留全部改装和结局，交付目标每章增加 2 块。" if again else "本段从起点重新出发。保留已完成的章节、委托选择和改装。")
   g.text(90,520,text_,24,GOLD)
   if damaged:g.text(90,574,b.message,22,DIM)
   button(g,90,647,345,94,"返回主页" if damaged else "取消","story_back",false,"back",25)
   button(g,930,647,420,94,"覆盖并新建" if damaged else ("确认启程" if again else "回到整备"),"story_new" if damaged else ("story_start" if again else "story_return"),true,"train",25)
