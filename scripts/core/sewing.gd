class_name Sewing
extends RefCounted
## Scores hand-placed stitches along a seam. Seam runs from 0 to 1; each stitch is (where along it, how far off it).

const NEEDED := 8


## 0 is a mess, 1 is a surgeon. Needs enough stitches, evenly spaced, close to the seam.
static func neatness(stitches: Array[Vector2]) -> float:
	if stitches.is_empty():
		return 0.0
	var at: Array[float] = [0.0]
	var off := 0.0
	for s in stitches:
		at.append(clampf(s.x, 0.0, 1.0))
		off += minf(absf(s.y), 1.0)
	at.append(1.0)
	at.sort()
	var widest := 0.0
	for i in range(1, at.size()):
		widest = maxf(widest, at[i] - at[i - 1])
	var enough := minf(float(stitches.size()) / NEEDED, 1.0)
	var close := 1.0 - off / stitches.size()
	var even := clampf(1.0 - (widest - 1.0 / NEEDED) * 1.4, 0.0, 1.0)
	return clampf(enough * close * even, 0.0, 1.0)
