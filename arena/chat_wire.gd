extends RefCounted
## LsPal and LsChat share the menu's little-endian wire reader and chunk header.
const Reader=preload("res://arena/server_menu.gd").Reader
var channels={}
var commands={}
var lines=[]
var serial={}
var partial={}
var registered=false
var connected_chat=false
var tags=RegEx.create_from_string("\\{[^{}]*\\}")
signal options(id:int, choices:Array)
signal prompt(token:String, title:String, initial:String, limit:int)
signal cancel(token:String)
signal added
signal ready

func clean(s:String):
 return tags.sub(s.replace("{{","\u0001").replace("}}","\u0002"),"",true).replace("\u0001","{").replace("\u0002","}").replace("\n"," ").replace("\r"," ")

func reset():
 lines.clear()
 commands.clear()
 channels.clear()
 serial.clear()
 partial.clear()
 registered=false
 connected_chat=false

func chunk(kind,seq,bytes):
 if bytes.is_empty() or kind not in [67,80]:return
 if seq!=((serial.get(kind,seq-1)+1)&255):partial.erase(kind)
 serial[kind]=seq
 if bytes[0]&1:partial[kind]=PackedByteArray()
 if not partial.has(kind):return
 if partial[kind].size()+bytes.size()>262145:
  partial.erase(kind)
  return
 partial[kind].append_array(bytes.slice(1))
 if not bytes[0]&2:return
 var r=Reader.new(partial[kind])
 partial.erase(kind)
 if kind==67:feed(r)
 else:palette(r)

func feed(r):
 while r.ok and r.pos<r.data.size():
  var item={"kind":0,"flags":0,"key":"","badge":"","color":Color.WHITE,"name":"","count":1}
  match r.byte():
   1:
    connected_chat=true
    continue
   2:
    item.flags=r.byte()
    item.key=r.string()
    item.badge=clean(r.string())
    item.color=Color8(r.byte(),r.byte(),r.byte())
    item.name=clean(r.string())
    item.text=clean(r.string())
   3:
    item.kind=r.byte()+1
    item.text=clean(r.string())
    r.string() # Sound playback is handled by LegacySentry.
   _:return
  if not r.ok:return
  item.until=Time.get_ticks_msec()+(15000 if item.flags&1 else clampi(8000+(item.text.length()-60)*50,8000,14000))
  if item.key and lines and lines[-1].key==item.key and lines[-1].text==item.text and lines[-1].kind==item.kind:
   lines[-1].count+=1
   lines[-1].until=item.until
  else:
   lines.append(item)
   if lines.size()>100:lines.pop_front()
   added.emit()

func read_command(r):
 var c={"name":r.string(),"desc":clean(r.string()),"tag":clean(r.string()),"extra":clean(r.string()),"disabled":bool(r.byte()&1),"reason":clean(r.string()),"aliases":[],"args":[]}
 for i in r.byte():c.aliases.append(r.string())
 for i in r.byte():
  var arg={"name":clean(r.string()),"kind":r.byte()}
  var flags=r.byte()
  arg.optional=bool(flags&1)
  arg.suggest=arg.kind==2 or bool(flags&2)
  c.args.append(arg)
 return c

func palette(r):
 while r.ok and r.pos<r.data.size():
  match r.byte():
   1:
    var list={}
    for i in r.byte():
     var cmd=r.string()
     var label=clean(r.string())
     var color=Color8(r.byte(),r.byte(),r.byte())
     if cmd in ["say","say_team"]:list[cmd]=[label,color]
    if r.ok:channels=list
   2:
    var list={}
    for i in r.word():
     var c=read_command(r)
     if not r.ok:return
     list[c.name]=c
    commands=list
    registered=true
    ready.emit()
   3:
    var c=read_command(r)
    if r.ok:commands[c.name]=c
   4:
    var name=r.string()
    if r.ok:commands.erase(name)
   5:
    var id=r.word()
    var list=[]
    for i in r.word():
     var value=r.string()
     var label=clean(r.string())
     var right=clean(r.string())
     if not r.ok:return
     list.append({"name":value,"label":label if label else value,"tag":right,"disabled":false})
    if r.ok:options.emit(id,list)
   6,7:
    var opening=r.data[r.pos-1]==6
    var token=""
    for i in 8:token=("%02x"%r.byte())+token
    while token.begins_with("0"):token=token.substr(1)
    if not token or not r.ok:return
    if opening:
     var title=clean(r.string())
     var initial=r.string()
     var limit=r.word()
     if not r.ok or limit<1 or limit>256 or initial.to_utf8_buffer().size()>limit or title.length()>128:return
     prompt.emit(token,title,initial,limit)
    else:cancel.emit(token)
   _:return

static func chat_packets(text:String,team:bool):
 var pieces=[]
 var left=text.strip_edges()
 # Leave inter-word separators at the beginning of the next piece.
 while left:
  var n=mini(104,left.length())
  while n>0 and left.left(n).to_utf8_buffer().size()>104:n-=1
  while n>0 and left[n-1]==" ":n-=1
  if not n:
   left=left.substr(1)
   continue
  pieces.append(left.left(n))
  left=left.substr(n)
 var out=[]
 for i in pieces.size():
  out.append("ls2say %s %d %d %s"%["team" if team else "all",i+1,pieces.size(),pieces[i]])
 return out

static func prompt_packets(token:String,text:String):
 var data=Marshalls.raw_to_base64(text.to_utf8_buffer()).replace("+","-").replace("/","_").replace("=","")
 if data.is_empty():data="-"
 var count=ceili(data.length()/64.)
 var out=[]
 for i in count:
  out.append("ls2input %s %d %d %s"%[token,i,count,data.substr(i*64,64)])
 return out
