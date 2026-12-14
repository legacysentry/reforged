extends RefCounted

# A single local peer per launch. The native client owns all GoldSrc traffic.
const PROD="176.213.142.142:27015"
const NATIVE="res://arena/native/"
var udp=PacketPeerUDP.new()
var pid=-1
var key=""
var port=0
var age=0.
var actions=[]
var ui=preload("res://arena/server_menu.gd").new()
var latest={}
var buffs={}
var failed=""
var idle=0.

func start() -> String:
 stop()
 if not FileAccess.file_exists(NATIVE+".cache/game/xash3d"):
  return "Запусти Play.command для сборки адаптера LegacySentry."
 if udp.bind(37961,"127.0.0.1",1048576)!=OK:
  return "Сетевой матч уже открыт или локальный порт 37961 занят."
 key=Crypto.new().generate_random_bytes(16).hex_encode()
 pid=OS.create_process("/bin/bash",[ProjectSettings.globalize_path(NATIVE+"run.sh"),str(udp.get_local_port()),key,PROD])
 if pid<=0:
  stop()
  return "Ошибка запуска LegacySentry."
 return ""

func poll(dt):
 age+=dt
 idle+=dt
 var result=[]
 while udp.get_available_packet_count()>0:
  var bytes=udp.get_packet()
  var sender=udp.get_packet_port()
  if port!=0 and sender!=port:continue
  if bytes.size()>34 and bytes[0] in [66,77,84]:
   if bytes.slice(1,33)!=key.to_ascii_buffer():continue
   if bytes[0]==66:read_buffs(bytes.slice(34))
   else:ui.chunk(bytes[0],bytes[33],bytes.slice(34))
   continue
  var state=JSON.parse_string(bytes.get_string_from_utf8())
  if not state is Dictionary or state.get("key")!=key:continue
  port=sender
  age=0.
  var map=state.get("map","").get_file().get_basename().to_lower()
  if map!="" and map!="de_dust2_2x2":
   failed="На сервере сейчас %s. Клиент поддерживает только de_dust2_2x2."%map
   break
  if map=="" or not state.get("active",false):continue
  idle=0.
  latest=state
  result.append(state)
 if idle>45. or (not latest.is_empty() and idle>5.):failed="Сервер не отвечает или завершил соединение."
 if age>12. and port!=0:failed="Связь с клиентом прервана."
 if age>45. or (age>1. and pid>0 and not OS.is_process_running(pid)):
  failed="Нет связи с LegacySentry. Проверь сборку адаптера и подключение."
 return result

func send_input(buttons,pitch,yaw):
 if port==0:return
 udp.set_dest_address("127.0.0.1",port)
 var action=actions.pop_front() if actions.size() else 0
 var code="%d %d %d %d"%action if action is Array else str(action)
 udp.put_packet(("%s %d %.5f %.5f %s"%[key,buttons,pitch,yaw,code]).to_utf8_buffer())

func stop():
 if port and udp.is_bound():
  actions.assign([9])
  send_input(0,0,0)
 udp.close()
 ui.reset()
 buffs.clear()
 actions.clear()
 pid=-1
 port=0
 age=0.
 failed=""
 idle=0.
 latest={}

func read_buffs(data:PackedByteArray):
 if data.size()<2 or data[0]!=1 or data[1]>6 or data.size()!=2+9*data[1]:return
 var next={}
 var now=Time.get_ticks_msec()
 for i in data[1]:
  var pos=2+9*i
  var kind=data[pos]
  var left=data.decode_u32(pos+1)
  var span=data.decode_u32(pos+5)
  if kind<1 or kind>6 or next.has(kind) or not left or left>span:return
  next[kind]=[now+left,span]
 buffs=next
