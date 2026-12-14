extends SceneTree

func _initialize():
 var link=preload("res://arena/transport.gd").new()
 link.key="1234567890abcdef".repeat(2)
 var data="0123456789".repeat(6399).to_utf8_buffer()
 var packets=[]
 for i in 8:
  var p=("F"+link.key).to_ascii_buffer()
  p.append_array(PackedByteArray([14,i,8]))
  p.append_array(data.slice(i*8000,(i+1)*8000))
  packets.append(p)
 var stale=packets[0].duplicate()
 stale[33]=13
 assert(link.fragment(stale).is_empty())
 for i in [3,1,1,7,6,2,4,0]:assert(link.fragment(packets[i]).is_empty())
 var other=packets[5].duplicate()
 other[1]=0
 assert(link.fragment(other).is_empty())
 assert(link.fragment(packets[5])==data)
 print("Loopback snapshot reassembly OK")
 var peer=PacketPeerUDP.new()
 assert(peer.bind(0,"127.0.0.1")==OK)
 assert(link.udp.bind(0,"127.0.0.1")==OK)
 link.port=peer.get_local_port()
 var deaths=[]
 link.death_notice.connect(func(k,v,hs,cause):deaths.append([k.name,v.name,hs,cause]))
 peer.set_dest_address("127.0.0.1",link.udp.get_local_port())
 var notice=("K"+link.key).to_ascii_buffer()
 notice.append_array(PackedByteArray([1,1,1,65,2,2,1,66,1]))
 notice.append_array("deagle".to_ascii_buffer())
 var wrong_key=notice.duplicate()
 wrong_key[1]=0
 for packet in [wrong_key,notice,notice]:
  assert(peer.put_packet(packet)==OK)
 for i in 100:
  link.poll(0.)
  if deaths.size()>=2:break
  OS.delay_msec(1)
 assert(deaths==[["A","B",true,"deagle"],["A","B",true,"deagle"]])
 print("Authenticated death notices between snapshots OK")
 link.actions.assign(["23 70",[11,2,3,4],10])
 link.send_input(0,0,0)
 assert(link.actions.size()==3)
 link.latest={"look_id":5}
 for i in 3:link.send_input(0,0,0)
 assert(link.actions.is_empty())
 link.latest={}
 link.actions.append("22 ls2cmd open")
 link.stop()
 for suffix in ["0 0","5 23 70","5 11 2 3 4","5 10","0 9"]:
  for i in 100:
   if peer.get_available_packet_count():break
   OS.delay_msec(1)
  assert(peer.get_available_packet_count()>0)
  assert(peer.get_packet().get_string_from_utf8()==link.key+" 0 0.00000 0.00000 "+suffix)
 peer.close()
 print("Pre-connect heartbeat, mixed action queue and early disconnect OK")
 quit()
