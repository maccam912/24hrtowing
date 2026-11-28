extends RefCounted
## Distance into the frozen channel in metres. Used by both the snowbanks and ice.
const CREEK_X := 1325.
const RIVER_X := -475.

static func inside_shore(x: float, z: float) -> float:
	if x < 0.:
		var center := RIVER_X + sin(z*.047)*1.65 + sin(z*.103)*.65
		var half_width := 17.6 + sin(z*.058+.6)*1.55 + cos(z*.123)*.9
		return half_width - absf(x-center)
	var bend := sin(z*.054)*2.25 + sin(z*.089)*.9 + sin(z*.034)*2.1
	bend *= smoothstep(7.,27.,absf(z))
	var half_width := 2.35 + sin(z*.12)*.57 + cos(z*.044)*.44
	return minf(half_width - absf(x-CREEK_X-bend), (128.-absf(z))*.16)
