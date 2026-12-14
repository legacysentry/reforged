extends SceneTree

func _initialize():call_deferred("run")

func run():
    var game=preload("res://arena/arena.tscn").instantiate()
    root.add_child(game)
    game.hud.hide()
    await physics_frame
    var feet=Vector3(30.25,4.,-66.5)
    var ray=PhysicsRayQueryParameters3D.create(feet+Vector3.UP,feet-Vector3.UP*5.,1)
    feet=game.get_world_3d().direct_space_state.intersect_ray(ray).position
    game.cam.position=feet+Vector3(.34,1.52,-3.18)
    game.cam.look_at(feet+Vector3(.08,1.12,0))
    var f=game.fighters
    f.set_process(false)
    var row=[2,1,feet.x*40.,-feet.z*40.,feet.y*40.+36.,73,0,0,0,false,0,1.]
    f.sync([row],1,2,.016)
    var a=f.actors[2]
    var pos=a.model.to_global(Vector3(.24,1.30,.26))
    var pose=a.rig.get_bone_pose_rotation(a.bone.spine)
    f.hit(12,pos)
    f.hit(2,Vector3.ZERO)
    assert(not a.burst)
    f.hit(2,pos)
    f._process(.053)
    assert(a.burst.visible)
    assert(a.burst.global_position.is_equal_approx(pos))
    assert(a.rig.get_bone_pose_rotation(a.bone.spine).angle_to(pose)>.2)
    assert(a.meshes[0].get_instance_shader_parameter("bruise").w>.5)
    if "shot" in OS.get_cmdline_user_args():
        game.gear.position=Vector3(.208,-.259,0.)*.38
        game.gear.show()
        for i in 30:await process_frame
        root.get_texture().get_image().save_png("/tmp/hit-fx.png")
    var old=a.burst
    f.hit(2,pos)
    f._process(.36)
    assert(not a.burst.visible and old==a.burst)
    assert(a.rig.get_bone_pose_rotation(a.bone.spine).angle_to(pose)<.002)
    assert(a.meshes[0].get_instance_shader_parameter("bruise")==Vector4.ZERO)
    f.hit(2,pos)
    row[11]=.1
    f.sync([row],1,2,.016)
    f.hit(2,pos)
    assert(not a.burst.visible)
    row[11]=1.
    f.sync([row],1,2,.016)
    f.sync([],1,2,.016)
    f.hit(2,pos)
    assert(not a.burst.visible)
    f.sync([row],1,2,.016)
    f.die(2)
    f.hit(2,pos)
    assert(a.burst.visible)
    f._process(.5)
    f.hit(2,pos)
    assert(not a.burst.visible)
    print("Hit reaction, recovery and visibility OK")
    game.close_game()
