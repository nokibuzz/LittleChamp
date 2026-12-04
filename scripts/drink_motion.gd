class_name DrinkMotion
extends RefCounted
## Sensor units cancel out. Calibrate to the posture used while filling the cup,
## so both a flat tabletop and an upright phone can be the starting position.
const START_ANGLE := 48.0
const STOP_ANGLE := 33.0
const DWELL := 0.18
var neutral := Vector3.DOWN
var filtered := Vector3.DOWN
var calibrated := false
var active := false
var angle := 0.0
var slope := 0.0
var dwell := 0.0
var available := false

func reset() -> void:
	calibrated=false
	active=false
	dwell=0
	angle=0
	slope=0

func update(gravity: Vector3, delta: float, allowed: bool, calibrate: bool = false) -> void:
	available=gravity.is_finite() and gravity.length()>.25
	if not available:
		active=false
		dwell=0
		return
	var direction := gravity.normalized()
	if not calibrated or calibrate:
		neutral=direction
		filtered=direction
		calibrated=true
		active=false
		dwell=0
		angle=0
		slope=0
		return
	filtered=filtered.lerp(direction,1-exp(-delta*10)).normalized()
	angle=rad_to_deg(acos(clampf(neutral.dot(filtered),-1,1)))
	slope=clampf((filtered.x-neutral.x)*1.15,-1.05,1.05)
	if not allowed or angle<STOP_ANGLE:
		active=false
		dwell=0
	elif angle>=START_ANGLE:
		dwell+=delta
		if dwell>=DWELL: active=true
	elif not active:
		dwell=0

func drain_rate() -> float:
	return .13+.35*clampf((angle-START_ANGLE)/35.0,0,1) if active else 0.0
