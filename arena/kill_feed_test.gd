extends SceneTree

func _initialize():call_deferred("run")

func notice(killer,victim,headshot,cause):
 var packet=("K"+"0".repeat(32)).to_ascii_buffer()
 for player in [killer,victim]:
  var nickname=player[2].to_utf8_buffer()
  packet.append_array(PackedByteArray([player[0],player[1],nickname.size()]))
  packet.append_array(nickname)
 packet.append(headshot)
 packet.append_array(cause.to_utf8_buffer())
 return packet

func run():
 var g=preload("res://arena/arena.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.mode=g.ONLINE
 g.menu=false
 g.front.hide()
 g.last_frame={"id":1}
 g.team=2
 g.hud.fps_label.show()
 var feed=g.hud.kill_feed
 var a=[1,2,"Страж"]
 var b=[32,1,"Raven"]
 var packet=notice(a,b,1,"m4a1")
 g.link.read_death(packet.slice(0,40))
 g.link.read_death(packet.slice(0,packet.size()-5))
 assert(feed.is_empty())
 g.link.read_death(packet)
 assert(feed.size()==1 and feed[0].parts[0].text=="Страж" and feed[0].parts[2].color==g.hud.TEAM_COLORS[1])
 assert(feed[0].parts[1].text=="M4A1  HS")
 g.link.read_death(notice([0,0,""],a,0,"worldspawn"))
 g.link.read_death(notice(b,b,0,"worldspawn"))
 assert(feed[1].parts.size()==2 and feed[2].parts.size()==2 and feed[1].parts[0].text!=feed[2].parts[0].text)
 g.link.read_death(notice([4,1,"ОченьДлинныйНикИгрока"],[5,2,"AnotherVeryLongNickname"],1,"weapon_deagle"))
 g.link.read_death(packet)
 assert(feed.size()==4 and feed[0].parts[-1].text=="Страж" and feed[-1].parts[-1].text=="Raven")
 assert(feed[2].width<=456 and feed[2].parts[0].text.ends_with("…"))
 await process_frame
 await process_frame
 g.hud.expire_feed(feed[-1].expires)
 assert(feed.is_empty())
 g.link.read_death(packet)
 g.link.stop()
 assert(feed.is_empty())
 print("Death notice decoding, order, expiration and disconnect OK")
 g.close_game()
