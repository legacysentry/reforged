extends RefCounted
## The shoe remains planted while the casing, side tanks and crown engage.
static var metal: ShaderMaterial
var level := 0
var upgrade := 1.
var installation := 1.
var time := 0.
var flow := 0.
var supply_age := 0.
var glow := OmniLight3D.new()
var lamp := StandardMaterial3D.new()
var enamel := StandardMaterial3D.new()
var coffer: MeshInstance3D
var rotor: MeshInstance3D
var drop: MeshInstance3D
var left: MeshInstance3D
var right: MeshInstance3D
var crown: MeshInstance3D
var wings: MeshInstance3D

func _init(model:Node3D):
    coffer=model.get_node("Coffer")
    rotor=model.get_node("Rotor")
    drop=model.get_node("Drop")
    left=model.get_node("Ampoules")
    right=model.get_node("Reservoir")
    crown=model.get_node("Chalice")
    wings=model.get_node("Pinions")
    drop.add_child(glow)
    glow.omni_range=.69
    glow.omni_attenuation=1.5
    glow.distance_fade_enabled=true
    glow.distance_fade_begin=12.
    glow.distance_fade_length=5.
    glow.hide()
    lamp.emission_enabled=true
    lamp.roughness=.22
    enamel.roughness=.55
    enamel.metallic=.28
    if not metal:
        metal=ShaderMaterial.new()
        metal.shader=preload("res://arena/building_metal.gdshader")
        metal.set_shader_parameter("wear",preload("res://wear.png"))
    for part in model.find_children("*","MeshInstance3D",true,false):
        for i in part.mesh.get_surface_count():
            match part.mesh.surface_get_material(i).resource_name.right(1):
                "M":part.set_surface_override_material(i,metal)
                "T":part.set_surface_override_material(i,enamel)
                "E":part.set_surface_override_material(i,lamp)

func sync(rank:int,team:int,preview:bool):
    lamp.emission=Color("ff4a26") if team==0 else Color("35e2ff")
    glow.light_color=lamp.emission
    lamp.albedo_color=lamp.emission.lightened(.14)
    enamel.albedo_color=Color("812f28") if team==0 else Color("205178")
    if level==rank:return
    if not preview:
        if level==0:installation=0.
        if rank>level:upgrade=0.
    level=rank
    left.visible=level>=2
    right.visible=left.visible
    crown.visible=level>=3
    wings.visible=level>=4
    animate(0.,supply_age>0.)

func animate(dt:float,supplying:bool):
    installation=minf(1.,installation+dt/.48)
    upgrade=minf(1.,upgrade+dt/.68)
    flow=move_toward(flow,float(supplying),dt*4.)
    supply_age=supply_age+dt if supplying else 0.
    # A short charge on contact, then a half-second beat shared with the ribbons.
    var spark := sin(PI*clampf(supply_age/.27,0.,1.))
    var beat:float = pow(.5+.5*cos(TAU*supply_age*2.),3.)*flow
    glow.visible=flow>.001
    glow.light_energy=flow*.44+beat*1.14+spark*.8
    time+=dt*(1.+flow*1.3)
    var engage := smoothstep(.08,.81,installation)
    var lock := sin(PI*smoothstep(.71,1.,installation))
    var pulse := sin(PI*upgrade)
    var lift := -.22*(1.-engage)+lock*.012
    coffer.position.y=lift
    rotor.position.y=lift+.015*beat+.009*sin(time*4.)+.025*pulse
    rotor.rotation.y+=dt*(.73+3.*flow+2.*pulse)
    drop.rotation.y-=dt*(1.15+1.5*flow)
    drop.position.y=lift+.013*beat+1.169+.014*sin(time*3.)-.10*(1.-engage)
    var slide := .19*(1.-smoothstep(.15,.83,upgrade)) if level==2 else 0.
    left.position=Vector3(slide,lift,0.)
    right.position=Vector3(-slide,lift,0.)
    crown.position.y=lift-(.35*(1.-smoothstep(.1,.77,upgrade)) if level==3 else 0.)
    wings.position.y=lift-(.48*(1.-smoothstep(.13,.83,upgrade)) if level==4 else 0.)
    lamp.emission_energy_multiplier=engage*(.64+.16*sin(time*6.)+.48*flow+1.42*beat+1.21*pulse+spark)
