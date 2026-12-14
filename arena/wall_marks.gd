extends Node3D
## Cosmetic imprints only. The projector layer excludes actors and equipment.
const WALL_LAYER := 4
const LIMIT := 48
const LIFE := 9.
const DIRECTIONS := [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]
var marks: Array[Decal] = []
var blasts: Array[Vector4] = []
var chip := _texture(false)
var soot := _texture(true)
var rng := RandomNumberGenerator.new()

func _texture(burn:bool) -> ImageTexture:
    var side := 128 if burn else 64
    var noise := FastNoiseLite.new()
    noise.frequency=.09
    var image := Image.create_empty(side,side,false,Image.FORMAT_RGBA8)
    for y in side:
        for x in side:
            var p := Vector2(x,y)*2./side-Vector2.ONE
            var grain := noise.get_noise_2d(x,y)
            var r := p.length()*(1.+grain*.38)
            var color := Color("211815")
            if burn:
                color.a=(1.-smoothstep(.06,.91,r))*(.62+grain*.36)
            else:
                var rim := smoothstep(.20,.29,r)
                color=color.lerp(Color("baab98"),rim)
                color.a=(1.-smoothstep(.31,.67,r))*(.94-rim*.45)
            image.set_pixel(x,y,color)
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

func clear() -> void:
    for mark in marks:mark.free()
    marks.clear()
    blasts.clear()

func impact(point:Vector3,normal:Vector3) -> void:
    _place(point,normal,chip,rng.randf_range(.15,.21))

func blast(point:Vector3,strength:float) -> void:
    if blasts.size()<8:blasts.append(Vector4(point.x,point.y,point.z,strength))

func _physics_process(_dt:float) -> void:
    if blasts.is_empty():return
    var world := get_world_3d().direct_space_state
    for event in blasts:
        var origin := Vector3(event.x,event.y,event.z)
        var reach := clampf(event.w*2.,.65,3.)
        var nearest := {}
        for direction in DIRECTIONS:
            var ray := PhysicsRayQueryParameters3D.create(origin,origin+direction*reach,1)
            var hit := world.intersect_ray(ray)
            if hit and absf(hit.normal.y)<.5:
                nearest=hit
                reach=origin.distance_to(hit.position)
        if nearest:_place(nearest.position,nearest.normal,soot,clampf(event.w*1.9,.8,2.8))
    blasts.clear()

func _place(point:Vector3,normal:Vector3,texture:Texture2D,diameter:float) -> void:
    if absf(normal.y)>.5 or normal.is_zero_approx():return
    var mark := Decal.new()
    mark.cull_mask=WALL_LAYER
    mark.texture_albedo=texture
    mark.normal_fade=.65
    mark.size=Vector3(diameter,.28,diameter)
    mark.position=point
    mark.basis=Basis(Quaternion(Vector3.UP,normal)).rotated(normal,rng.randf_range(0.,TAU))
    if marks.size()>=LIMIT:marks.pop_front().free()
    marks.append(mark)
    add_child(mark)
    var fade := mark.create_tween()
    fade.tween_interval(LIFE-1.5)
    fade.tween_property(mark,"modulate:a",0.,1.5)
    fade.tween_callback(func():
        marks.erase(mark)
        mark.queue_free())
