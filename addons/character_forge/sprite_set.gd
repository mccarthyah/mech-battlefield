extends RefCounted
## Loads pages directly from a generated ZIP, shared by every actor instance.
const Atlas = preload("atlas.gd")
var manifest := {}
var pages := {}
var clips := {}


func open(path: String, layers := ["color"]) -> Error:
	var zip := ZIPReader.new()
	var error := zip.open(path)
	if error != OK:
		return error
	var data: Variant = JSON.parse_string(zip.read_file("animations.json").get_string_from_utf8())
	if not data is Dictionary or data.get("version") != 2:
		zip.close()
		return ERR_FILE_CORRUPT
	manifest = data
	pages.clear()
	clips.clear()
	for clip: String in manifest.animations:
		clips[Atlas.stem(clip)] = clip
		for layer: String in layers:
			if layer not in manifest.layers:
				zip.close()
				return ERR_DOES_NOT_EXIST
			for file in manifest.animations[clip].files:
				var key: String = ("" if layer == "color" else layer + "_") + file
				var image := Image.new()
				if image.load_png_from_buffer(zip.read_file(key)) != OK:
					zip.close()
					return ERR_FILE_CORRUPT
				pages[key] = ImageTexture.create_from_image(image)
	zip.close()
	return OK


## Facing uses 2D ground axes, with +Y south. A divisor of the baked
## direction count can be used for the legs while aiming at full precision.
func sample(action: String, facing: Vector2, seconds: float, layer := "color", count := 0) -> Dictionary:
	var clip: String = clips.get(manifest.actions.get(action,Atlas.stem(action)),"")
	var n: int = manifest.directions.size()
	if count == 0:
		count = n
	if clip.is_empty() or count <= 0 or n % count != 0:
		return {}
	var d := posmod(roundi(atan2(facing.x,facing.y)*count/TAU),count) * (n / count)
	var info: Dictionary = manifest.animations[clip]
	var frame := floori(maxf(0,seconds) * info.fps)
	frame = frame % int(info.frames) if info.loop else mini(frame,int(info.frames)-1)
	var key: String = ("" if layer == "color" else layer+"_") + info.files[Atlas.page(info,d,frame)]
	if not pages.has(key):
		return {}
	var points: Array = manifest.sockets[clip][d][frame]
	var origin := Vector2(manifest.anchor[0],manifest.anchor[1])
	return {"texture":pages[key],"region":Atlas.frame_rect(info,int(manifest.frame_size),d,frame),
		"origin":origin,"socket":Vector2(points[0][0],points[0][1])-origin,
		"waist":Vector2(points[1][0],points[1][1])-origin}
