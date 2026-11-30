class_name FxColors
extends RefCounted
## VFX colours. Base hues come from Vesper 32 (11 §4); HD rendering (D-071) allows gradients and alpha between them.
## Faction rule (11 §2) still holds: warm F = Taper's own light, G = Gloam (enemies), S = neutral air / stone.

# Flame (Taper's light, parry-able sparks)
const F1: Color = Color("#c4501f")
const F2: Color = Color("#f08a2c")
const F3: Color = Color("#ffc857")
const F4: Color = Color("#fff4c2")
# Wax
const W2: Color = Color("#d4c3a3")
const W3: Color = Color("#f2ead6")
# Stone (wind, dust, clang)
const S3: Color = Color("#6d7889")
const S4: Color = Color("#8c96a3")
const S5: Color = Color("#b0b7bd")
const S6: Color = Color("#d3d6d2")
# Gloam (enemy bleed-out smoke)
const G1: Color = Color("#2e2236")
const G2: Color = Color("#4b3754")
const G3: Color = Color("#6e5578")
const G4: Color = Color("#9a84a0")


static func with_alpha(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))
