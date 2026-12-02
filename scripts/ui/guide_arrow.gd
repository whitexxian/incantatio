extends AnimatedSprite2D
## The sole custom artwork introduced here: explicitly requested pixel arrow.
## No text or decorative geometry is drawn on the floor.

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = 70
	scale = Vector2(2,2)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default",5)
	for i in 4:
		var region := AtlasTexture.new()
		region.atlas = load("res://assets/ui/guide_arrow.png")
		region.region = Rect2(i*16,0,16,16)
		frames.add_frame("default",region)
	sprite_frames = frames
	play()

func point_at(destination: Vector2, enabled: bool, facing := Vector2.DOWN) -> void:
	visible = enabled
	global_position = (destination-Vector2(0,36)).snapped(Vector2(2,2))
	rotation = snappedf(facing.angle()-PI/2,PI/2)
