extends Node3D
## Standalone look development courtyard. Local +Z points out of each facade.
const Lighting = preload("lighting.gd")
const STONE = Color("ac9b89")
const TRIM = Color("d9b786")
const IRON = Color("413635")
const GOLD = Color("d19342")
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var rng := RandomNumberGenerator.new()
var mesh := SurfaceTool.new()
var frame := Transform3D.IDENTITY
var camera := Camera3D.new()
var fires: Array[OmniLight3D] = []
var time := 0.0
var sun := DirectionalLight3D.new()
var dust := CPUParticles3D.new()
var masonry := ShaderMaterial.new()
var daylight: Environment
var film: ShaderMaterial

func r(a: float,b: float) -> float:
	return rng.randf_range(a,b)

func tri(a:Vector3,b:Vector3,c:Vector3):
	var n := frame.basis * (b-a).cross(c-a).normalized()
	mesh.set_normal(n)
	mesh.add_vertex(frame*a)
	mesh.add_vertex(frame*c)
	mesh.add_vertex(frame*b)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	tri(a,b,c)
	tri(a,c,d)

func paint(col:Color,kind:int):
	mesh.set_color(col.srgb_to_linear())
	mesh.set_uv(Vector2(kind,0))

# Three rings give each block a chipped perimeter and a sloping front bevel.
func block(p:Vector3,size:Vector3,col:Color,kind:=0,bevel:=.04,rot:=Basis.IDENTITY):
	var w:=size.x*.5
	var h:=size.y*.5
	var e:=minf(bevel,minf(w,h)*.36)
	var a:=e*r(.6,2.1)
	var b:=e*r(.6,2.1)
	var corners:=[Vector2(-w+a,-h),Vector2(w-b,-h),Vector2(w,-h+b),Vector2(w,h-a),
		Vector2(w-a,h),Vector2(-w+b,h),Vector2(-w,h-b),Vector2(-w,-h+a)]
	paint(col,kind)
	var prev: Array[Vector3]=[]
	for j in 3:
		var ring: Array[Vector3]=[]
		for v:Vector2 in corners:
			if j==2: v-=v.sign()*e*r(.65,1.1)
			ring.append(p+rot*Vector3(v.x,v.y,[-size.z,-e,0.][j]))
		for i in 8:
			if j==0:
				tri(p-rot*Z*size.z,ring[i],ring[i-1])
			else:
				quad(prev[i-1],prev[i],ring[i],ring[i-1])
				if j==2: tri(p,ring[i-1],ring[i])
		prev=ring

func arch(center:Vector3,radius:float,width:float,count:int):
	for i in count:
		var t:=PI*(i+.5)/count
		var thick:=width*(1.34 if i==count/2 else r(.96,1.04))
		var pos:=center+Vector3(cos(t),sin(t),0)*(radius+thick*.5)
		block(pos+Z*r(.01,.055),Vector3(2.*(radius+thick*.6)*tan(PI*.5/count),thick,.52),TRIM.darkened(r(.0,.23)),0,width*.1,Basis(Z,t-PI*.5))

func mortar(left:float,right:float,bottom:float,top:float):
	paint(Color("504840"),0)
	quad(Vector3(left,bottom,-.15),Vector3(right,bottom,-.15),
		Vector3(right,top,-.15),Vector3(left,top,-.15))

func gate():
	mortar(-6.,-1.7,0.,6.)
	mortar(1.7,6.,0.,6.)
	mortar(-1.7,1.7,4.2,6.)
	block(Vector3(0,2.3,-1.2),Vector3(4,5,.3),Color("181321"))
	for side in [-1,1]:
		for i in 6:
			var x:float=side*(.14+i*.265+.075)
			var h:=2.65+sqrt(maxf(0.,2.89-x*x))
			block(Vector3(x,h*.5,-.22),Vector3(.266,h,.16),Color("76432a").darkened(r(0,.24)),3,.014)
		for y in [.38,1.96,2.63]:
			block(Vector3(side*.88,y,-.15),Vector3(1.56,.155,.09),IRON,4,.018)
			for i in 6:
				block(Vector3(side*(.21+i*.255),y,-.12),Vector3(.065,.065,.05),GOLD,4,.016,Basis(Z,.785))
		var hub:=Vector3(side*.41,1.52,-.13)
		block(hub,Vector3(.28,.28,.1),IRON,4,.03,Basis(Z,.785))
		block(hub+Z*.05,Vector3(.12,.12,.08),GOLD,4,.025)
		for j in 14:
			var rot:=Basis(Z,TAU*j/14.)
			block(hub-UP*.14+rot*UP*.14+Z*.07,Vector3(.072,.037,.04),GOLD,4,.008,rot)
		for j in 5:
			block(Vector3(side*1.92,.25+j*.5,.34),Vector3(.49,.497,.8),TRIM.darkened(r(.05,.24)))
	arch(Vector3(0,2.5,.34),1.68,.49,17)
	for j in 12:
		var y:=j*.5+.25
		var gap:=1.7 if j<5 else sqrt(maxf(0.,2.89-pow(j*.5-2.5,2)))
		for side in [-1,1]:
			course(gap,6.,y,.5,side)
	# Dark backing behind the voussoirs closes the stepped opening.
	paint(Color("403531"),0)
	for i in 32:
		var a:=PI*i/32
		var b:=PI*(i+1)/32
		var v:=Vector3(1.69*cos(a),2.5+1.69*sin(a),-.13)
		var u:=Vector3(1.69*cos(b),2.5+1.69*sin(b),-.13)
		quad(v,v+UP*2.,u+UP*2.,u)
	for i in range(-6,7):
		block(Vector3(i*.94,6.12,.28),Vector3(.94,.26,.83),TRIM)
		if i%2==0: block(Vector3(i*.94,6.51,.13),Vector3(.86,r(.4,.68),.66),STONE)
		if abs(i)>2:
			for j in 6: ivy(Vector3(i*.94+r(-.48,.48),6.23,.33),r(.3,1.5))
	for side in [-1,1]:
		pillar(side*2.83,6.7)
		torch(side*2.83)
		banner(side*4.24,5.86)

func course(start:float,end:float,y:float,h:float,side:int=1):
	var x:=start
	while x<end-.001:
		var w:=r(.62,1.29)
		if end-x<w+.42: w=end-x
		block(Vector3(side*(x+w*.5),y,r(-.018,.043)),Vector3(w-.003,h-.004,.62),STONE.darkened(r(.0,.32)),0,r(.018,.048))
		x+=w

func pillar(x:float,height:float):
	for j in int(height/.5):
		block(Vector3(x,j*.5+.25,.38),Vector3(.86,.5,.75),STONE.darkened(r(.0,.2)))
	for y in [.18,.47,3.54,height-.34,height-.13]:
		block(Vector3(x,y,.51),Vector3(1.13,.26,.94),TRIM.darkened(.17))

func banner(x:float,y:float):
	var top:=Vector3(x,y,.39)
	block(top,Vector3(1.82,.07,.09),GOLD,4)
	for i in 40:
		var f:=i/39.0-.5
		var pos:=top+X*f*1.3+Z*.065*sin(f*19)
		var h:=2.84-absf(f)*1.25-r(0,.09)
		var col:=GOLD if i in [2,3,36,37] else Color("8c1226")
		paint(col,5)
		quad(pos-UP*h,pos-UP*h+X*.035,pos+X*.035,pos)
	for side in [-1,1]:
		for k in [-1,1]:
			block(top+Vector3(side*.19,-1.15+k*.29,.09),Vector3(.039,.72,.035),GOLD,4,.006,Basis(Z,side*k*.58))
	block(top+Vector3(0,-1.15,.095),Vector3(.24,.24,.05),GOLD,4,.02,Basis(Z,.785))

func facade():
	for bay in 4:
		var x:=bay*5.+2.5
		var rows:=rng.randi_range(13,16)
		mortar(x-2.5,x+2.5,0.,3.5)
		mortar(x-2.5,x+2.5,5.5,rows*.5)
		mortar(x-2.5,x-.75,3.5,5.5)
		mortar(x+.75,x+2.5,3.5,5.5)
		for j in rows:
			var y:=j*.5+.25
			if j>=7 and j<11:
				course(x-2.5,x-.75,y,.5)
				course(x+.75,x+2.5,y,.5)
			else: course(x-2.5,x+2.5,y,.5)
		pillar(x-2.5,rows*.5)
		if bay%2==1: torch(x-2.5)
		for i in 5:
			block(Vector3(x-2+i,3.19,.18),Vector3(1.,.21,.66),TRIM.darkened(.2))
			block(Vector3(x-2+i,rows*.5,.19),Vector3(1.,.27,.85),STONE)
		for j in 16:
			var cx:=x-2.5+(j+.5)*.3125
			block(Vector3(cx,3.19,.22),Vector3(.134,.134,.07),IRON,4,.01,Basis(Z,.785))
			block(Vector3(cx,3.19,.235),Vector3(.081,.081,.03),GOLD,4,.01,Basis(Z,.785))
		for y in [3.05,3.33]:
			block(Vector3(x,y,.23),Vector3(5.,.075,.32),TRIM,0,.015)
		block(Vector3(x,4.5,-.42),Vector3(1.55,2.1,.16),Color("100f18"))
		block(Vector3(x,3.45,.31),Vector3(2.25,.19,.87),TRIM)
		for i in range(-3,4):
			block(Vector3(x+i*.203,4.46,-.17),Vector3(.046,1.92,.06),IRON,4)
		for side in [-1,1]:
			for i in 3:
				block(Vector3(x+side*.86,3.72+i*.39,.2),Vector3(.31,.39,.73),TRIM.darkened(.18))
		arch(Vector3(x,4.65,.21),.708,.31,11)
		for i in 14: ivy(Vector3(x+r(-2.3,2.3),rows*.5,.25),r(.5,4.2))

func ivy(p:Vector3,length:float):
	for j in int(length/.084):
		var next:=p+Vector3(r(-.083,.083),-.084,0)
		paint(Color("49472a"),5)
		quad(next,next+X*.013,p+X*.013,p)
		var d:=Vector3(r(.05,.17)*(-1 if j%2 else 1),-.15,r(.02,.11))
		var w:=Vector3(-d.y,d.x,0)*r(.28,.62)
		paint(Color("668339").darkened(r(.0,.54)),5)
		quad(p,p+d*.39+w,p+d,p+d*.39-w)
		p=next

func road():
	var flat:=Basis(X,-PI*.5)
	block(Vector3(0,0,9),Vector3(14,32,.3),Color("c49b67"),2,.04,flat)
	for j in range(-9,69):
		var z:=j*.32
		var x:=r(-3.9,-2.8)+.53*sin(z*.58)
		while x<3.6:
			var w:=r(.32,.68)
			var y:=r(.018,.056)-.021*maxf(0,absf(x)-1.53)
			if y>0:
				block(Vector3(x+w*.5,maxf(y,.012),z),Vector3(w-.006,.312,.13),Color("a49b8f").darkened(r(.0,.35)),1,.031,flat)
			x+=w
	for i in 2350:
		var s:=1 if i%2 else -1
		var p:=Vector3(s*(5.48-3.45*pow(r(0,1),2.6)),0,r(.02,20.))
		var w:=.018+.25*pow(r(0,1),5.)
		block(p+UP*w*.54,Vector3(w*1.4,w,w),STONE.darkened(r(.08,.55)),0,w*.16,Basis(UP,r(0,6))*flat)

func vegetation():
	var plants := preload("res://arena/keep_plants.gd").new()
	plants.rng = rng
	var grass := SurfaceTool.new()
	var ferns := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	ferns.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 590:
		var side := 1 if i%2 else -1
		var p := Vector3(side*r(3.24,5.29),0,r(.3,19.8))
		var size := r(.15,.43)*smoothstep(3.,4.4,absf(p.x))
		var angle := r(0,TAU)
		for j in 3:
			plants.plant(grass,p,X.rotated(UP,angle+j*PI/3.),size,false)
		if i%5==0 and absf(p.x)>3.72:
			for j in 10:
				plants.plant(ferns,p,X.rotated(UP,angle+j*2.4),r(.3,.82),true)
	plants.batch(self,grass,"grass_medium_01")
	plants.batch(self,ferns,"fern_02")

func torch(x:float):
	var p:=Vector3(x,2.1,.92)
	block(p-Z*.04,Vector3(.12,.12,.58),IRON,4)
	for i in 3:
		block(p+UP*(i*.105),Vector3(.24+i*.1,.11,.29),GOLD if i==2 else IRON,4)
	for side in [-1,1]:
		var rot:=Basis(Z,-side*.34)
		block(p+Vector3(side*.198,.22,.025),Vector3(.043,.46,.34),IRON,4,.009,rot)
	var light:=OmniLight3D.new()
	add_child(light)
	light.position=frame*(p+UP*.57)
	light.light_color=Color("ff9c4a")
	light.omni_range=5.9
	light.light_volumetric_fog_energy=.35
	fires.append(light)
	var fire:=CPUParticles3D.new()
	add_child(fire)
	fire.position=frame*(p+UP*.32-Z*.13)
	fire.amount=52
	fire.lifetime=.44
	fire.preprocess=1
	fire.direction=UP
	fire.spread=19
	fire.gravity=UP*.43
	fire.initial_velocity_min=.66
	fire.initial_velocity_max=1.53
	fire.scale_amount_min=.12
	fire.scale_amount_max=.23
	fire.scale_amount_curve=Curve.new()
	fire.scale_amount_curve.add_point(Vector2(0,1))
	fire.scale_amount_curve.add_point(Vector2(1,0))
	fire.mesh=glowing_sphere(Color("ff7c13"),8.)

func glowing_sphere(col:Color,energy:float) -> SphereMesh:
	var sphere:=SphereMesh.new()
	sphere.radial_segments=7
	sphere.rings=4
	var mat:=StandardMaterial3D.new()
	mat.emission_enabled=true
	mat.emission=col
	mat.emission_energy_multiplier=energy
	sphere.material=mat
	return sphere

func atmosphere(tex:Texture2D):
	var env:=Environment.new()
	var world:=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=preload("sky.gdshader")
	sky.set_shader_parameter("noise_tex",tex)
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("93bcff")
	env.ambient_light_energy=1.02
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.ssao_enabled=true
	env.ssao_radius=.72
	env.ssao_intensity=3
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=.019
	env.volumetric_fog_length=60.
	env.volumetric_fog_albedo=Color("7385a1")
	env.volumetric_fog_anisotropy=.43
	add_child(sun)
	sun.look_at(Vector3(-.27,-.54,1))
	sun.light_color=Color("ffcc88")
	sun.light_energy=4.2
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=45
	add_child(dust)
	dust.position=Vector3(0,3,9)
	dust.amount=680
	dust.lifetime=9.
	dust.preprocess=9.
	dust.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents=Vector3(5,3,10)
	dust.gravity=Vector3(.018,.012,0)
	dust.initial_velocity_max=.19
	dust.scale_amount_min=.004
	dust.scale_amount_max=.017
	dust.mesh=glowing_sphere(Color("ffbb59"),1.8)

	# Camera override leaves the sunset environment intact for live comparisons.
	daylight = Lighting.daylight(tex)
	film = Lighting.grade(self)

func set_film(enabled: bool):
	camera.environment = daylight if enabled else null
	film.set_shader_parameter("cinematic", enabled)
	masonry.set_shader_parameter("rain", enabled)
	if enabled:
		Lighting.daylight_sun(sun)
	else:
		sun.look_at(Vector3(-.27,-.54,1))
		sun.light_color = Color("ffcc88")
		sun.light_energy = 4.2
		sun.light_angular_distance = 0.
	dust.amount = 140 if enabled else 680

func pine(root:Vector3,height:float):
	block(root+UP*height*.45,Vector3(.22,height*.92,.22),Color("453437"),3)
	for i in 140:
		var f:=i/140.
		var dir:=X.rotated(UP,i*2.4)
		var base:=root+UP*height*(.26+.73*f)
		var length:=height*(.24-.222*f)*r(.62,1.14)
		var side:=dir.cross(UP)
		paint(Color("245c51").darkened(r(.0,.54)),5)
		for j in 10:
			var t:=j*.1
			var p:=base+length*(dir*t-UP*t*t*.26)
			var w:=side*length*(1.-t)*.31
			var end:=p+length*(dir*.31-UP*r(.12,.33))
			tri(p,end+w,p+dir*length*.26)
			tri(p,p+dir*length*.26,end-w)

func keep(x:float,z:float,h:float,radius:float):
	var top:=Vector3(x,h,z)
	for j in 12:
		var a:=TAU*j/12.
		var dir:=Z.rotated(UP,a)
		var next:=Z.rotated(UP,a+TAU/12.)
		var p:=top+dir*radius
		var q:=top+next*radius
		paint(Color("726778").darkened(r(.0,.16)),0)
		quad(p,p-UP*h,q-UP*h,q)
		var mid:=(p+q)*.5
		var rot:=Basis(UP,a+PI/12)
		for y in [.0,-2.36]:
			block(mid+UP*y+rot*Z*.21,Vector3(radius*.61,.32,.52),STONE,0,.03,rot)
		block(mid-UP*1.1+rot*Z*.03,Vector3(.25,1.26,.1),Color("231827"),4,.03,rot)
		paint(Color("303145"),0)
		tri(p+dir*.39,q+next*.39,top+UP*radius*2.68)
	block(top+UP*radius*2.69,Vector3(.09,2.4,.09),IRON,4)

func skyline():
	keep(-6,-11,11,2.3)
	keep(-10,-14,9,1.6)
	keep(15,-19,13,2.6)
	for i in 42:
		pine(Vector3(r(-27,27),0,r(-15,-5)),r(6,13))
	for side in [-1,1]:
		for i in 9:
			pine(Vector3(side*r(9.8,12),0,r(-2,19)),r(8,14))

func _ready():
	rng.seed=451
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	road()
	gate()
	for side in [-1,1]:
		frame=Transform3D(Basis(UP,-side*PI*.5),Vector3(side*5.5,0,0 if side==1 else 20))
		facade()
	frame=Transform3D.IDENTITY
	skyline()
	var tex:=Lighting.noise_texture()
	masonry.shader=preload("masonry.gdshader")
	preload("res://arena/keep_materials.gd").configure(masonry)
	mesh.set_material(masonry)
	var model:=MeshInstance3D.new()
	model.mesh=mesh.commit()
	add_child(model)
	mesh.clear()
	vegetation()
	atmosphere(tex)
	add_child(camera)
	camera.fov=65
	camera.near=.04
	view(0)
	set_film(true)

func view(i:int):
	if i==3:
		camera.position=Vector3(2.94,1.1,8.5)
		camera.look_at(Vector3(5.4,.46,6.6))
		return
	camera.position=[Vector3(-2.2,1.63,13),Vector3(2.4,1.75,10),Vector3(-2,3.8,7)][i]
	camera.look_at([Vector3(0,2.83,0),Vector3(-4.3,3.3,4),Vector3(2,2.1,0)][i])

func _input(event):
	if event is InputEventMouseButton and event.pressed: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		camera.rotation.y-=event.relative.x*.002
		camera.rotation.x=clampf(camera.rotation.x-event.relative.y*.002,-1.5,1.5)
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_F and not event.echo: set_film(camera.environment != daylight)
		if event.keycode==KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		if event.keycode>=KEY_1 and event.keycode<=KEY_4: view(event.keycode-KEY_1)

func axis(a:Key,b:Key) -> float:
	return float(Input.is_physical_key_pressed(a))-float(Input.is_physical_key_pressed(b))

func _process(delta):
	time+=delta
	for i in fires.size():
		fires[i].light_energy=2.65+.29*sin(time*11+i)+.24*sin(time*21-i)
	var dir:=camera.basis*Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W))+UP*axis(KEY_E,KEY_Q)
	camera.position=(camera.position+dir.limit_length()*delta*4.).clamp(Vector3(-4.4,.3,1.5),Vector3(4.4,7,18))
