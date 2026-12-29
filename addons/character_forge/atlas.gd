extends RefCounted
## A page holds a contiguous bank of directions and a contiguous interval
## of frames. Split both axes when 32 rows would exceed the texture limit.
const DIRECTIONS := ["s","se","e","ne","n","nw","w","sw"]
const DIRECTIONS_16 := ["s","sse","se","ese","e","ene","ne","nne","n","nnw","nw","wnw","w","wsw","sw","ssw"]
const DIRECTIONS_32 := ["s","sbe","sse","sebs","se","sebe","ese","ebs",
	"e","ebn","ene","nebe","ne","nebn","nne","nbe",
	"n","nbw","nnw","nwbn","nw","nwbw","wnw","wbn",
	"w","wbs","wsw","swbw","sw","swbs","ssw","sbw"]
const MAX_SIDE := 4096


static func names(count: int) -> Array:
	return {8:DIRECTIONS, 16:DIRECTIONS_16, 32:DIRECTIONS_32}.get(count, [])


static func stem(clip: String) -> String:
	return clip.to_lower().replace(" ", "_")


static func layout(clip: String, duration: float, loop: bool, pixels: int, fps: int, directions: int) -> Dictionary:
	if directions not in [8,16,32] or pixels < 16 or pixels > 512 or duration <= 0 or fps <= 0:
		return {}
	var count := maxi(2, roundi(duration * fps))
	var across := floori(float(MAX_SIDE) / pixels)
	var bank := directions
	while bank > across:
		bank >>= 1
	var per_page := mini(count, across * floori(float(across) / bank))
	var rows := ceili(float(per_page) / across)
	var columns := ceili(float(per_page) / rows)
	var pages := ceili(float(count) / per_page)
	var files := PackedStringArray()
	for i in pages * (directions / bank):
		files.append(stem(clip) + (".png" if i == 0 else "_%d.png" % (i + 1)))
	return {"file": files[0], "files": files, "frames_per_sheet": per_page,
		"directions_per_sheet": bank, "pages_per_bank": pages, "frames": count,
		"columns": columns, "rows_per_direction": rows, "duration": duration,
		"fps": count / duration, "loop": loop}


static func page(info: Dictionary, direction: int, frame: int) -> int:
	return floori(float(direction) / info.directions_per_sheet) * int(info.pages_per_bank) + floori(float(frame) / info.frames_per_sheet)


static func frame_rect(info: Dictionary, pixels: int, direction: int, frame: int) -> Rect2i:
	frame %= int(info.frames_per_sheet)
	var row := (direction % int(info.directions_per_sheet)) * int(info.rows_per_direction) + floori(float(frame) / info.columns)
	return Rect2i((frame % int(info.columns)) * pixels, row * pixels, pixels, pixels)


static func sample_time(info: Dictionary, frame: int) -> float:
	return info.duration * frame / (info.frames if info.loop else info.frames - 1)


static func frames_resource(plan: Dictionary, pixels: int, directions := 8, prefix := "", lit := false) -> String:
	var labels := names(directions)
	var lines := PackedStringArray(['[gd_resource type="SpriteFrames" format=3]', ""])
	var animations := PackedStringArray()
	for clip: String in plan:
		for file: String in plan[clip].files:
			lines.append('[ext_resource type="Texture2D" path="%s" id="%s"]' % [prefix + file, file.get_basename()])
			if lit:
				lines.append('[ext_resource type="Texture2D" path="normal_%s" id="normal_%s"]' % [file, file.get_basename()])
	if lit:
		for clip: String in plan:
			for file: String in plan[clip].files:
				var id := file.get_basename()
				lines.append('\n[sub_resource type="CanvasTexture" id="lit_%s"]' % id)
				lines.append('diffuse_texture = ExtResource("%s")' % id)
				lines.append('normal_texture = ExtResource("normal_%s")' % id)
	for clip: String in plan:
		var info: Dictionary = plan[clip]
		for d in labels.size():
			var key := "%s_%s" % [stem(clip), labels[d]]
			var frames := PackedStringArray()
			for f in info.frames:
				var rect := frame_rect(info, pixels, d, f)
				var id := "%s_%d" % [key, f]
				lines.append('\n[sub_resource type="AtlasTexture" id="%s"]' % id)
				var file: String = info.files[page(info,d,f)]
				if lit:
					lines.append('atlas = SubResource("lit_%s")' % file.get_basename())
				else:
					lines.append('atlas = ExtResource("%s")' % file.get_basename())
				lines.append("region = Rect2(%d, %d, %d, %d)" % [rect.position.x, rect.position.y, pixels, pixels])
				lines.append("filter_clip = true")
				frames.append('{"duration": 1.0, "texture": SubResource("%s")}' % id)
			animations.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %.6f}' %
				[", ".join(frames), str(info.loop), key, info.fps])
	lines.append("\n[resource]\nanimations = [\n%s\n]\n" % ",\n".join(animations))
	return "\n".join(lines)


static func scene_text(kind: String, clip: String, anchor: Vector2i) -> String:
	return """[gd_scene format=3]

[ext_resource type="SpriteFrames" path="frames.tres" id="frames"]

[node name="%s" type="AnimatedSprite2D"]
sprite_frames = ExtResource("frames")
animation = &"%s_s"
autoplay = "%s_s"
centered = false
offset = Vector2(-%d, -%d)
""" % [kind.capitalize(), stem(clip), stem(clip), anchor.x, anchor.y]


static func body_text(kind: String, radius: float) -> String:
	return """[gd_scene format=3]

[ext_resource type="PackedScene" path="%s.tscn" id="visual"]

[sub_resource type="CircleShape2D" id="shape"]
radius = %.4f

[node name="Body" type="CharacterBody2D"]
motion_mode = 1

[node name="Visual" parent="." instance=ExtResource("visual")]

[node name="Collider" type="CollisionShape2D" parent="."]
shape = SubResource("shape")
""" % [kind, radius]
