extends RefCounted
## LegacySentry LsMenu and LsToast. All choices refer to a server-issued revision.
const DISABLED=1
const CHECKED=2
const HIDDEN=4
const STAY=8
const DANGER=64
const BACK=128
const FIELDS=["label","right","desc","state","image","share","chips","close"]
enum Selection {NONE, ACCEPTED, UNAVAILABLE}
var menus={}
var serial={}
var partial={}
var toast=""
var toast_id=""
var expires=0
var hint=""
var markup=RegEx.create_from_string("\\{[^{}]*\\}")
var order=0

class Reader:
 var data:PackedByteArray
 var pos=0
 var ok=true
 func _init(bytes):data=bytes
 func take(n):
  var start=pos
  if not ok or pos+n>data.size():
   ok=false
   return -1
  pos+=n
  return start
 func byte():
  var i=take(1)
  return data[i] if ok else 0
 func word():
  var i=take(2)
  return data.decode_u16(i) if ok else 0
 func string():
  var n=word()
  var i=take(n)
  return data.slice(i,i+n).get_string_from_utf8() if ok else ""

func clean(value):
 return markup.sub(value,"",true).replace("\n"," ").strip_edges()

func reset():
 menus.clear()
 serial.clear()
 partial.clear()
 toast=""
 hint=""

func chunk(kind,seq,bytes):
 if bytes.is_empty():return
 if seq!=((serial.get(kind,seq-1)+1)&255):partial.erase(kind)
 serial[kind]=seq
 if bytes[0]&1:partial[kind]=PackedByteArray()
 if not partial.has(kind):return
 if partial[kind].size()+bytes.size()>65537:
  partial.erase(kind)
  return
 partial[kind].append_array(bytes.slice(1))
 if bytes[0]&2:
  var r=Reader.new(partial[kind])
  partial.erase(kind)
  if kind==84:read_toast(r)
  else:read_menu(r)

func read_toast(r):
 var op=r.byte()
 if op==3:r.byte()
 var id=r.string()
 if op==2:
  if toast_id==id:toast=""
  return
 if op not in [1,3]:return
 r.byte()
 var title=clean(r.string())
 var detail=clean(r.string())
 var duration=r.word()
 if not r.ok:return
 toast=title+("  ·  "+detail if detail else "")
 toast_id=id
 expires=Time.get_ticks_msec()+(duration*100 if duration else 3500)

func read_menu(r):
 while r.ok and r.pos<r.data.size():
  var rec=r.byte()
  if rec==5:
   menus.clear()
   hint=""
   continue
  if rec in [4,9]:
   if rec==9:r.take(12)
   hint=clean(r.string())
   continue
  var id=r.word()
  var m=menus.get(id,{})
  match rec:
   1:
    var rev=r.word()
    var view=r.byte()
    var priority=r.byte()
    var timeout=r.word()
    var flags=r.byte()
    var count=r.word()
    var nodes={}
    for i in count:
     var index=r.word()
     var item={"id":index,"parent":r.word(),"kind":r.byte(),"state":r.byte(),"hint":""}
     for field in FIELDS:
      if field=="state":continue
      item[field]=r.byte() if field=="share" else clean(r.string())
     if not r.ok or nodes.has(index):return
     nodes[index]=item
    if not nodes.has(0):return
    var path=[[0,0]]
    if m and flags&1:
     path[0][1]=m.path[0][1]
     for entry in m.path.slice(1):
      var n=nodes.get(entry[0])
      if not n or n.kind!=1 or n.state&(DISABLED|HIDDEN) or n.parent!=path[-1][0]:break
      path.append(entry)
    order+=1
    menus[id]={"id":id,"rev":rev,"view":view,"priority":priority,"flags":flags,"order":order,
     "deadline":Time.get_ticks_msec()+timeout*100 if timeout else 0,"nodes":nodes,"path":path,
     "subtitle":"","overline":"","aside":""}
   2:
    var node=r.word()
    var mask=r.byte()
    for i in 8:
     if mask&(1<<i):
      var value=r.byte() if i in [3,5] else clean(r.string())
      if r.ok and m and m.nodes.has(node):m.nodes[node][FIELDS[i]]=value
   3:menus.erase(id)
   6:
    var node=r.word()
    var label=clean(r.string())
    if m and m.nodes.has(node):m.nodes[node].hint=label
   7:
    var over=clean(r.string())
    var sub=clean(r.string())
    if m:
     m.overline=over
     m.subtitle=sub
   8:
    var aside=clean(r.string())
    if m:m.aside=aside
   _:return

func top():
 var chosen={}
 for id in menus.keys():
  var m=menus[id]
  if m.deadline and Time.get_ticks_msec()>m.deadline and m.view!=3:
   menus.erase(id)
   continue
  if not chosen or m.priority>chosen.priority or (m.priority==chosen.priority and m.order>chosen.order):chosen=m
 return chosen

func page(m):
 var current=m.path[-1]
 var items=[]
 var remove=null
 var count=0
 var wheel=m.view==2
 for n in m.nodes.values():
  if not n.id or n.parent!=current[0] or n.state&HIDDEN:continue
  if wheel and not remove and n.kind==1 and n.state&DANGER:
   remove=n
   continue
  if n.kind<2:count+=1
  items.append(n)
 var size=8 if wheel and not remove else 7
 var pages=ceili(float(count)/size) if count>(8 if wheel else 9) else 1
 current[1]=clampi(current[1],0,pages-1)
 var rows=[]
 var index=0
 var pending=[]
 for item in items:
  if item.kind>=2:
   if not wheel:pending.append([0,item])
   continue
  if pages==1 or int(index/size)==current[1]:
   rows.append_array(pending)
   rows.append([index%size+1 if pages>1 else index+1,item])
  index+=1
  pending.clear()
 if current[1]==pages-1:rows.append_array(pending)
 if remove:rows.append([9,remove])
 return {"rows":rows,"pages":pages,"number":current[1],"next":8 if remove else 9}

func choose(digit,actions):
 var m=top()
 if not m:return Selection.NONE
 if m.flags&4:
  digit=0
  m.path.resize(1)
 if digit==0:
  if m.view==3:return Selection.UNAVAILABLE
  if m.path.size()>1:m.path.pop_back()
  else:
   actions.append([13,m.id,0,0])
   menus.erase(m.id)
  return Selection.ACCEPTED
 if m.view==2 and not m.flags&2:return Selection.UNAVAILABLE
 var pg=page(m)
 if pg.pages>1:
  if digit==pg.next:
   if m.view!=2 and pg.number==pg.pages-1:return Selection.UNAVAILABLE
   m.path[-1][1]=(pg.number+1)%pg.pages
   return Selection.ACCEPTED
  if digit==8 and m.view!=2:
   if pg.number==0:return Selection.UNAVAILABLE
   m.path[-1][1]=pg.number-1
   return Selection.ACCEPTED
 for row in pg.rows:
  if row[0]!=digit:continue
  var n=row[1]
  if n.state&DISABLED:
   actions.append([12,m.id,m.rev,n.id])
   return Selection.UNAVAILABLE
  elif n.state&BACK:return choose(0,actions)
  elif n.kind==1:m.path.append([n.id,0])
  else:
   actions.append([11,m.id,m.rev,n.id])
   if not n.state&STAY:menus.erase(m.id)
  return Selection.ACCEPTED
 return Selection.UNAVAILABLE
