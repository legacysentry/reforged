extends SceneTree

func _initialize():call_deferred("run")

func run():
    var game=preload("res://arena/arena.tscn").instantiate()
    root.add_child(game)
    game.hud.hide()
    var devices=game.buildings
    devices.set_process(false)
    var row=[41,1,0,0,0,0,90,0,0,0,1,0,0,0,0,0,0,0]
    devices.sync([row])
    var device=devices.instances[41].dispenser
    assert(device.coffer.position.y<0 and not device.left.visible)
    devices._process(.8)
    assert(is_zero_approx(device.coffer.position.y))
    row[10]=2
    devices.sync([row])
    assert(device.left.visible and device.left.position.x>0)
    devices._process(.8)
    assert(device.left.position.is_zero_approx() and not device.crown.visible)
    row[10]=3
    devices.sync([row])
    assert(device.crown.visible and device.crown.position.y<0 and not device.wings.visible)
    devices._process(.8)
    row[10]=4
    row[17]=1
    devices.sync([row])
    assert(device.wings.visible and device.wings.position.y<0)
    devices._process(.8)
    assert(device.flow==1. and device.wings.position.is_zero_approx())
    assert(device.glow.visible)
    devices._process(.20)
    var bright=device.glow.light_energy
    devices._process(.25)
    assert(device.glow.light_energy<bright)
    row[17]=0
    devices.sync([row])
    devices._process(.30)
    assert(not device.glow.visible and device.supply_age==0.)
    row[0]=-1
    row[17]=0
    devices.sync([row])
    assert(devices.instances[-1].dispenser.installation==1.)
    devices.clear()
    if "shot" in OS.get_cmdline_user_args():
        await physics_frame
        await physics_frame
        var rows=[]
        for i in 4:
            var p=Vector3(28+(1.5-i)*1.46,3,-67)
            var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*5,1)
            p=game.get_world_3d().direct_space_state.intersect_ray(ray).get("position",p)
            rows.append([41+i,1,p.x*40,-p.z*40,p.y*40,0,105,i%2,0,0,i+1])
        devices.sync(rows)
        devices._process(1.)
        game.cam.position=Vector3(28,rows[0][4]/40.+1.47,-70.05)
        game.cam.look_at(Vector3(28,rows[0][4]/40.+.68,-67))
        for i in 16:await process_frame
        root.get_texture().get_image().save_png("/tmp/reforged-dispensers.png")
    print("Dispenser installation, upgrades, supply and preview OK")
    game.close_game()
