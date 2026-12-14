extends SceneTree

const DamageNumbers=preload("res://arena/damage_numbers.gd")
const Transport=preload("res://arena/transport.gd")

func _initialize():
 test_numbers()
 test_transport()

func test_numbers():
 var model=DamageNumbers.new()
 model.rng.seed=1
 model.hit(0,5,31,0.)
 model.hit(0,5,29,.1)
 model.hit(DamageNumbers.KILL,5,33,.2)
 assert(model.numbers.size()==1)
 var defeated=model.numbers[0]
 assert(defeated.total==93 and defeated.dead)
 var still=DamageNumbers.place(defeated,.8)
 var fading=DamageNumbers.place(defeated,1.075)
 assert(is_equal_approx(still.z,1.) and is_equal_approx(fading.z,.5))
 assert(Vector2(fading.x,fading.y).length()>DamageNumbers.RADIUS)
 model.hit(0,5,23,.9)
 assert(model.numbers.size()==2 and model.numbers[-1].total==23)

 model.clear()
 model.hit(DamageNumbers.GRENADE,5,31,0.)
 model.hit(DamageNumbers.GRENADE|DamageNumbers.KILL,5,29,.1)
 model.hit(DamageNumbers.ON_ME|DamageNumbers.GRENADE,5,9,.1)
 model.hit(DamageNumbers.ON_ME,5,11,.2)
 model.hit(0,5,13,.2)
 assert(model.numbers.size()==3)
 assert(model.numbers[0].total==60 and model.numbers[0].count==2 and not model.numbers[0].dead)
 assert(model.numbers[1].total==20 and model.numbers[1].count==0 and model.numbers[1].down)
 assert(DamageNumbers.place(model.numbers[1],.3).y>0.)
 model.hit(DamageNumbers.GRENADE,5,1,.9)
 assert(model.numbers[0].total==61 and model.numbers[0].count==3)
 assert(is_equal_approx(DamageNumbers.place(model.numbers[0],.9).z,1.))
 model.expire(2.)
 assert(model.numbers.is_empty())

 for target in range(1,6):model.hit(0,target,20,.1*target)
 assert(model.numbers[0].evicted_at>=0. and model.numbers[-1].settled(.5))
 var active=model.numbers.filter(func(number):return number.settled(.5))
 assert(active.size()<=DamageNumbers.MAX_PER_HALF)
 for i in active.size():
  for j in range(i+1,active.size()):
   assert(DamageNumbers.distance(active[i].angle,false,active[j])>=DamageNumbers.MIN_SPACING)

func test_transport():
 var transport=Transport.new()
 transport.key="0123456789abcdef0123456789abcdef"
 var received=[]
 transport.damage_hit.connect(func(flags,target,amount):received.append([flags,target,amount]))
 var model=DamageNumbers.new()
 model.hit(0,1,1,0.)
 transport.session_stopped.connect(model.clear)

 var message=PackedByteArray([68])+transport.key.to_ascii_buffer()+PackedByteArray([241,17,0x24,0x12,0x01,0x02])
 var invalid=message.duplicate()
 invalid[1]=0
 transport.read_event(invalid)
 transport.read_event(message.slice(0,38))
 transport.read_event(message)
 assert(received==[[17,0x1224,0x0201]])
 transport.stop()
 assert(model.numbers.is_empty())
 print("Damage numbers OK")
 quit()
