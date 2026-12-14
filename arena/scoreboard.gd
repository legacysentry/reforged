extends RefCounted

const TEAMS=["Вне команды","Багрянец   /   T","Лазурь   /   CT"]

static func ranked(a,b):
 if a.score!=b.score:return a.score>b.score
 if a.deaths!=b.deaths:return a.deaths<b.deaths
 return a.id<b.id

static func draw(hud,roster,local_id):
 var groups=[[],[],[]]
 for player in roster:groups[player.team].append(player)
 var headings=0
 for group in groups:
  if group:
   group.sort_custom(ranked)
   headings+=1
 # Keep all 32 slots visible even when teams are unbalanced.
 var step=mini(32,floori((740.-headings*30)/maxi(1,roster.size())))
 var height=98+step*roster.size()+headings*30
 var y=floori((900-height)*.5)
 hud.draw_rect(Rect2(404,y,792,height),hud.INK)
 hud.draw_line(Vector2(404,y),Vector2(1196,y),hud.GOLD,2)
 hud.text_at(429,y+36,"СТАТИСТИКА РАУНДА",22,hud.GOLD)
 hud.fitted(828,y+36,"de_dust2_2x2    ·    %d / 32"%roster.size(),342,18,hud.WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
 hud.text_at(429,y+68,"Игрок",17,hud.WHITE)
 for i in 3:
  hud.fitted(845+i*110,y+68,["Счёт","Смерти","Пинг, мс"][i],104,17,hud.WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
 y+=80
 for team in [1,2,0]:
  if not groups[team]:continue
  var tint=hud.TEAM_COLORS[team]
  hud.draw_rect(Rect2(420,y,760,28),Color(tint,.13))
  hud.text_at(429,y+20,"%s    ·    %d"%[TEAMS[team],groups[team].size()],17,tint)
  y+=30
  for player in groups[team]:
   var local=player.id==local_id
   if local:
    hud.draw_rect(Rect2(420,y,760,step),Color(hud.GOLD,.14))
    hud.draw_rect(Rect2(420,y,3,step),hud.GOLD)
   var baseline=y+floori(step*.5)+6
   var ink=hud.GOLD if local else hud.WHITE
   var px=mini(step-3,20)
   hud.fitted(430,baseline,player.name,400,px,ink)
   var stats=[str(player.score),str(player.deaths),str(player.ping) if player.ping else "—"]
   for i in 3:
    hud.fitted(845+i*110,baseline,stats[i],104,px,ink,HORIZONTAL_ALIGNMENT_RIGHT)
   y+=step
