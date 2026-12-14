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
 quit()
