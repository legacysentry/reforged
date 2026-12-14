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
signal chat_chunk(kind,seq,bytes)
signal damage_hit(flags:int,target:int,amount:int)
signal death_notice(killer:Dictionary,victim:Dictionary,headshot:bool,cause:String)
signal session_stopped
var names=[]
var roster=[]

func read_roster(packet:PackedByteArray):
 var pos=33
 var next=[]
 var next_names=[]
 var previous_id=0
 while pos<packet.size():
  if pos+9>packet.size():return
  var id=packet[pos]
  var team=packet[pos+1]
  var n=packet[pos+8]
  if id<=previous_id or id>32 or team>2 or not n or pos+9+n>packet.size():return
  previous_id=id
  var nickname=packet.slice(pos+9,pos+9+n).get_string_from_utf8().strip_edges()
  if nickname:next_names.append(nickname)
  next.append({"id":id,"team":team,"name":nickname if nickname else "#%d"%id,
   "score":packet.decode_s16(pos+2),"deaths":packet.decode_s16(pos+4),"ping":packet.decode_u16(pos+6)})
  pos+=9+n
 names=next_names
 roster=next

func read_death(packet:PackedByteArray):
 var pos=33
 var players=[]
 for i in 2:
  if pos+3>packet.size():return
  var id=packet[pos]
  var team=packet[pos+1]
  var length=packet[pos+2]
  pos+=3
  if id>32 or (i==1 and id==0) or team>2 or pos+length>=packet.size():return
  var nickname=packet.slice(pos,pos+length).get_string_from_utf8().strip_edges()
  players.append({"id":id,"team":team,"name":nickname if nickname else "#%d"%id})
  pos+=length
 var cause=packet.slice(pos+1).get_string_from_utf8().strip_edges()
 death_notice.emit(players[0],players[1],packet[pos]!=0,cause)

func send_line(line:String):
 if line.to_utf8_buffer().size()>127 or "\r" in line or "\n" in line:return
 for prefix in ["ls2cmd ","ls2say all ","ls2say team ","ls2input "]:
  if line.begins_with(prefix):
   actions.append("22 "+line)
   return

var ui=preload("res://arena/server_menu.gd").new()
var latest={}
var buffs={}
var failed=""
var idle=0.
var fragment_id=-1
var parts=[]

func fragment(bytes:PackedByteArray)->PackedByteArray:
 if bytes.size()<=36 or bytes.size()>8036 or bytes.slice(1,33)!=key.to_ascii_buffer():return PackedByteArray()
 var serial=bytes[33]
 var index=bytes[34]
 var count=bytes[35]
 if count<2 or count>8 or index>=count:return PackedByteArray()
 if fragment_id!=serial:
  fragment_id=serial
  parts.clear()
  parts.resize(count)
 if parts.size()!=count:return PackedByteArray()
 parts[index]=bytes.slice(36)
 if parts.has(null):return PackedByteArray()
 var data=PackedByteArray()
 for part in parts:data.append_array(part)
 parts.clear()
 return data

static func game_dir() -> String:
 if OS.get_name()=="Windows" and not OS.has_feature("editor"):
  return OS.get_executable_path().get_base_dir().path_join("runtime")
 var root=OS.get_environment("LS2_ROOT")
 if root.is_empty():root=OS.get_environment("HOME")+"/code/legacysentry2"
 return root.path_join("client/game")

func start(offline:=false) -> String:
 stop()
 var windows=OS.get_name()=="Windows"
 var engine=game_dir().path_join("LegacySentry.exe")
 if windows:
  if OS.has_feature("editor") or not FileAccess.file_exists(engine):
   return "Распакуй папку runtime рядом с Reforged.exe и запусти игру из архива."
 elif not FileAccess.file_exists(NATIVE+".cache/game/xash3d"):
  return "Запусти Play.command для сборки адаптера LegacySentry."
 if udp.bind(37961,"127.0.0.1",1048576)!=OK:
  return "Сетевой матч уже открыт или локальный порт 37961 занят."
 key=Crypto.new().generate_random_bytes(16).hex_encode()
 if windows:
  var args=PackedStringArray(["-game","cstrike","-windowed","-width","640","-height","480",
   "-noenginemouse","-nojoy","-nointro","+fps_max","100","+gl_vsync","0","+cl_timeout","15",
   "+name","Arena","+cl_hide_motd","1","+hud_fastswitch","1"])
  if offline:args.append("-nosound")
  else:args.append_array(PackedStringArray(["+connect",PROD,"gs"]))
  var env={"ARENA_PORT":str(udp.get_local_port()),"ARENA_KEY":key,
   "XASH3D_BASEDIR":game_dir(),"XASH3D_RODIR":""}
  var previous={}
  for name in env:
   if OS.has_environment(name):previous[name]=OS.get_environment(name)
   OS.set_environment(name,env[name])
  pid=OS.create_process(engine,args)
  for name in env:
   if previous.has(name):OS.set_environment(name,previous[name])
   else:OS.unset_environment(name)
 else:
  pid=OS.create_process("/bin/bash",[ProjectSettings.globalize_path(NATIVE+"run.sh"),str(udp.get_local_port()),key,"offline" if offline else PROD])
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
  if bytes.size()>=33 and bytes[0] in [75,78]:
   if bytes.slice(1,33)!=key.to_ascii_buffer():continue
   if bytes[0]==75:read_death(bytes)
   else:read_roster(bytes)
   continue
  if bytes.size()>0 and bytes[0]==70:
   bytes=fragment(bytes)
   if bytes.is_empty():continue
  elif bytes.size()>0 and bytes[0]==123:parts.clear()
  if bytes.size()>34 and bytes[0] in [66,67,68,77,80,84]:
   read_event(bytes)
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

func read_event(bytes:PackedByteArray):
 if bytes.size()<=34 or bytes.slice(1,33)!=key.to_ascii_buffer():return
 match bytes[0]:
  66:read_buffs(bytes.slice(34))
  67,80:chat_chunk.emit(bytes[0],bytes[33],bytes.slice(34))
  68:
   if bytes.size()==39:damage_hit.emit(bytes[34],bytes.decode_u16(35),bytes.decode_u16(37))
  77,84:ui.chunk(bytes[0],bytes[33],bytes.slice(34))

func send_input(buttons,pitch,yaw):
 if port==0:return
 # Keep the adapter alive while the first snapshot is pending. Queued
 # settings, menu selections and chat lines must wait for an active session.
 var action=actions.pop_front() if not latest.is_empty() and not actions.is_empty() else 0
 var code="%d %d %d %d"%action if action is Array else str(action)
 send_packet(buttons,pitch,yaw,code)

func send_packet(buttons,pitch,yaw,code:String):
 udp.set_dest_address("127.0.0.1",port)
 udp.put_packet(("%s %d %.5f %.5f %d %s"%[key,buttons,pitch,yaw,int(latest.get("look_id",0)),code]).to_utf8_buffer())

func stop():
 if port and udp.is_bound():
  send_packet(0,0,0,"9")
 udp.close()
 parts.clear()
 fragment_id=-1
 names=[]
 roster=[]
 ui.reset()
 buffs.clear()
 actions.clear()
 pid=-1
 port=0
 age=0.
 failed=""
 idle=0.
 latest={}
 session_stopped.emit()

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
