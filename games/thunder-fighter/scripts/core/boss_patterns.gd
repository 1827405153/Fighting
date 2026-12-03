extends RefCounted
## Boss 弹幕与判定：纯逻辑，可单测。
## 扇形必须朝下（+y），判定盒与视觉一致（96×44 像素）。

const HALF_WIDTH := 48.0
const HALF_HEIGHT := 22.0


## 朝下的扇形角度：以 +PI/2（向下）为中心，向两侧展开。
static func downward_fan(count: int, spread: float) -> Array:
	var angles: Array = []
	for i in count:
		angles.append(PI * 0.5 + (float(i) - float(count - 1) * 0.5) * spread)
	return angles


## 旋转弹幕：从起始角开始均匀铺满一圈。
static func rotating_angles(start: float, count: int) -> Array:
	var angles: Array = []
	for i in count:
		angles.append(start + TAU * float(i) / float(count))
	return angles


## 子弹是否命中 Boss：矩形判定，与 96×44 的视觉尺寸一致。
static func hits(offset: Vector2, radius: float) -> bool:
	return absf(offset.x) <= HALF_WIDTH + radius and absf(offset.y) <= HALF_HEIGHT + radius
