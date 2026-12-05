class_name DayNight
extends Node
## DAY & NIGHT — a clock that runs from 0.0 to 1.0 once per day.
##
##   0.00 - 0.05  dawn     (sky turns pink, Gloomlings fade away)
##   0.05 - 0.65  day
##   0.65 - 0.75  dusk     (golden, then purple)
##   0.75 - 1.00  night    (the Gloom! stay near light)
## The screen colour is set with a CanvasModulate, which tints everything.

const NIGHT_START := 0.73
const DAY_START := 0.03

# Time -> screen colour. Lights (campfires, torches) shine through the dark.
const SKY := [
	[0.00, Color(0.62, 0.50, 0.62)],
	[0.05, Color(1.00, 1.00, 1.00)],
	[0.60, Color(1.00, 1.00, 1.00)],
	[0.67, Color(1.00, 0.80, 0.58)],
	[0.73, Color(0.42, 0.36, 0.58)],
	[0.80, Color(0.13, 0.13, 0.28)],
	[0.95, Color(0.13, 0.13, 0.28)],
	[1.00, Color(0.62, 0.50, 0.62)],
]

var time := 0.08        # start in the morning
var day := 1
var day_seconds := 600.0
var modulate_node: CanvasModulate
var _was_night := false


func _ready() -> void:
	add_to_group("day_night")


func _process(delta: float) -> void:
	time += delta / day_seconds
	if time >= 1.0:
		time -= 1.0
		day += 1
	var night := is_night()
	if night and not _was_night:
		Events.night_started.emit(day)
		Events.toast.emit("The Gloom is rising... find light and shelter!")
	elif not night and _was_night:
		Events.day_started.emit(day)
		Events.toast.emit("Dawn breaks. Day %d begins!" % day)
	_was_night = night
	if modulate_node:
		modulate_node.color = sky_color(time)


## 0 in full daylight, about 0.8 in the middle of the night.
func darkness() -> float:
	var c := sky_color(time)
	return clamp(1.0 - (c.r + c.g + c.b) / 3.0, 0.0, 1.0)


func is_night() -> bool:
	return time >= NIGHT_START or time < DAY_START


func sky_color(t: float) -> Color:
	for i in range(SKY.size() - 1):
		var a: Array = SKY[i]
		var b: Array = SKY[i + 1]
		if t >= a[0] and t <= b[0]:
			return (a[1] as Color).lerp(b[1], (t - a[0]) / (b[0] - a[0]))
	return Color.WHITE


func phase_name() -> String:
	if time < 0.05:
		return "Dawn"
	if time < 0.25:
		return "Morning"
	if time < 0.45:
		return "Midday"
	if time < 0.65:
		return "Afternoon"
	if time < 0.75:
		return "Dusk"
	return "Night"


## Seconds until the Gloom arrives (0 if it's already night).
func seconds_until_night() -> float:
	if is_night():
		return 0.0
	return (NIGHT_START - time) * day_seconds
