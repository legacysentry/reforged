extends SceneTree
func _initialize():call_deferred("run")
func run():
    var game=preload("res://arena/arena.tscn").instantiate()
    root.add_child(game)
    var fx=game.tracers
    game.hud.hide()
    var cam=game.cam
    cam.position=Vector3(32,4.9,-70)
    cam.look_at(Vector3(32,3.2,-65))
    for i in 12:await process_frame
    var self_row=[1,2,1280,2700,155,90,0,0,0,true,0]
    var hidden=[2,2,1280,2700,155,90,0,0,0,true,0,.25]
    var firing=[3,1,1210,2670,154,-9,0,0,0,true,5]
    game.gear.position=Vector3(.208,-.259,0.)*.38
    game.gear.show()
    game.fighters.sync([firing],1,2,.016)
    game.fighters.set_process(false)
    fx.sync([self_row,hidden],1)
    fx.local_shot(cam,29,false)
    fx.local_shot(cam,4,false)
    assert(fx._pending.is_empty())
    fx.sync([firing],1)
    fx.sync([firing],1)
    assert(fx._pending.size()==1)
    fx.local_shot(cam,22,false)

    fx.set_process(false)
    await physics_frame
    await physics_frame
    assert(fx._active.size()==2)
    for s in fx._active:
        assert(s.a.distance_to(s.b)<100.)
        s.age=s.flight*(.38 if s.tint==fx.PALETTE[1] else .78)
    fx._process(.01)
    assert(fx._mesh.get_surface_count()==1)
    if "shot" in OS.get_cmdline_user_args():
        for i in 10:await process_frame
        root.get_texture().get_image().save_png("/tmp/tracer.png")
    for i in 40:fx._process(.016)
    assert(fx._active.is_empty() and not fx._mesh.get_surface_count())
    fx.training_shot(cam,cam.global_position-cam.global_basis.z)
    fx.local_shot(cam,10,true)
    assert(fx._pending.size()==2)
    fx.clear()
    assert(fx._pending.is_empty())
    print("Tracers OK")
    game.close_game()
