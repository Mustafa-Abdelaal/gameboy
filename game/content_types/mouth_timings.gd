class_name MouthTimings
extends Resource
## How far a mouth is open at every moment of every voice line of one hero: content/audio/mouth/<hero>.tres.
## Written by `tools/voice/voice.sh <hero> mouth` from the sound files; don't edit it by hand. How the opening
## looks on the face is FaceMouth, in content/presentation/face_expressions.tres.

@export var id: StringName
## The folder with the voice files these lists belong to, ending in "/".
@export var folder: String
## Seconds between two numbers of a list.
@export var step: float = 0.0  # tune-ok
## File name without its ending -> how far the mouth is open, 0 (closed) to 1, one number per step.
@export var lines: Dictionary[String, PackedFloat32Array] = {}


func has_file(path: String) -> bool:
	return path.begins_with(folder) and lines.has(path.get_file().get_basename())


## Is a line of hers still sounding `seconds` into the file?
func sounds_at(path: String, seconds: float) -> bool:
	return has_file(path) and seconds < (lines[path.get_file().get_basename()].size() - 1) * step


## How far the mouth is open `seconds` into the file. 0 before, after and for a file without a list.
func open_at(path: String, seconds: float) -> float:
	if not has_file(path) or seconds < 0.0:
		return 0.0
	var list := lines[path.get_file().get_basename()]
	var at := seconds / step
	var i := int(at)
	if i >= list.size() - 1:
		return 0.0
	return lerpf(list[i], list[i + 1], at - i)


func validate() -> Array[String]:
	var out: Array[String] = []
	var who := "mouth timings %s" % id
	if not folder.ends_with("/"):
		out.append("%s: folder must end in /" % who)
	if step <= 0.0:
		out.append("%s: step must be above 0" % who)
		return out
	for file: String in lines:
		var list := lines[file]
		var path := "%s%s.wav" % [folder, file]
		if not ResourceLoader.exists(path):
			out.append("%s: there is no sound file %s" % [who, path])
			continue
		if list.is_empty() or list[0] != 0.0 or list[-1] != 0.0:
			out.append("%s: %s must start and end closed (0)" % [who, file])
		for open in list:
			if open < 0.0 or open > 1.0:
				out.append("%s: %s has a number outside 0 to 1" % [who, file])
				break
		var length := (load(path) as AudioStream).get_length()
		if absf((list.size() - 1) * step - length) > 2.0 * step:  # tune-ok
			out.append("%s: %s was made for another length of the sound; run tools/voice/voice.sh again" % [who, file])
	return out
