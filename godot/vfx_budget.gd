extends RefCounted
## Bounded particle admission for the paper-craft canvas. Critical game feedback
## (tap, hit, ward and spell silhouettes) outranks decorative weather and dust.
const HIGH_CAP := 260
const LOW_CAP := 90
const HIGH_RESERVE := 52
const LOW_RESERVE := 18

static func capacity(low: bool) -> int:
	return LOW_CAP if low else HIGH_CAP

static func essential(kind: String) -> bool:
	return kind in ["ring", "wave", "flash"] or kind.begins_with("fx:")

static func discard_oldest(bits: Array):
	# The array preserves insertion order, so the first decorative particle is
	# oldest. If all are essential, the newest feedback wins over stale cues.
	for i in bits.size():
		if not essential(bits[i][4]):
			bits.remove_at(i)
			return
	if not bits.is_empty(): bits.pop_front()

static func trim(bits: Array, low: bool):
	while bits.size() > capacity(low):
		discard_oldest(bits)

static func push(bits: Array, particle: Array, low: bool) -> bool:
	trim(bits, low)
	var cap := capacity(low)
	if not essential(particle[4]):
		if bits.size() >= cap-(LOW_RESERVE if low else HIGH_RESERVE): return false
	elif bits.size() >= cap:
		discard_oldest(bits)
	bits.append(particle)
	return true
