class_name Turbo
extends RefCounted
## Turbo charge from 0 to 1.

## After running dry, turbo stays off until this much charge is back.
const RESTART_CHARGE := 0.15

var charge: float = 1.0
var active: bool = false
var _empty: bool = false


func update(data: CarData, wants_turbo: bool, drifting: bool, delta: float) -> void:
	if charge <= 0.0:
		_empty = true
	elif charge >= RESTART_CHARGE:
		_empty = false
	active = wants_turbo and not _empty and charge > 0.0
	if active:
		charge -= delta / data.turbo_duration
	else:
		var bonus := data.turbo_drift_multiplier if drifting else 1.0
		charge += delta / data.turbo_recharge * bonus
	charge = clampf(charge, 0.0, 1.0)
