extends SceneTree

func _initialize():call_deferred("run")

func run():
    var game=preload("res://arena/arena.tscn").instantiate()
    root.add_child(game)
    game.hud.hide()
    game.tracers.set_process(false)
    var marks=game.wall_marks
    var cam=game.cam
    cam.position=Vector3(28.5,4.9,-70)
    await physics_frame
    await physics_frame
    var world=game.get_world_3d().direct_space_state
    var wall=world.intersect_ray(PhysicsRayQueryParameters3D.create(cam.position,cam.position+Vector3.BACK*100.,1))
    assert(wall and absf(wall.normal.y)<.5)
    cam.position=wall.position+wall.normal*2.
    cam.look_at(wall.position)
    game.tracers.local_shot(cam,22,false)
    await physics_frame
    await physics_frame
    game.tracers._process(.05)
    assert(marks.marks.is_empty())
    for i in 6:game.tracers._process(.04)
    assert(marks.marks.size()==1)
    var chip=marks.marks.front()
    assert(chip.position.distance_to(wall.position)<.01)
    assert(chip.basis.y.dot(wall.normal)>.99)
    assert(chip.cull_mask==marks.WALL_LAYER and chip.cull_mask & game.level.get_node("Citadel").layers)
    var blast=wall.position+wall.normal*.2+cam.basis.x*1.1
    game.grenades.sync([],[[blast.x*40.,-blast.z*40.,blast.y*40.,2.5]])
    await physics_frame
    await physics_frame
    assert(marks.marks.size()==2 and marks.marks.back().texture_albedo==marks.soot)
    if "shot" in OS.get_cmdline_user_args():
        await create_timer(1.4).timeout
        root.get_texture().get_image().save_png("/tmp/wall-marks.png")
    marks.impact(Vector3.ZERO,Vector3.UP)
    assert(marks.marks.size()==2)
    for i in marks.LIMIT:marks.impact(wall.position,wall.normal)
    assert(marks.marks.size()==marks.LIMIT and not is_instance_valid(chip))
    for tween in get_processed_tweens():tween.custom_step(marks.LIFE+.1)
    assert(marks.marks.is_empty())
    marks.impact(wall.position,wall.normal)
    marks.blast(blast,1.)
    game.disconnect_session()
    assert(marks.marks.is_empty() and marks.blasts.is_empty())
    print("Wall marks, projection, lifetime and cleanup OK")
    game.close_game()
