class_name PricePill
extends Control
## What something costs, in a capsule with the money's picture on it. Gold
## once there is enough; until then it fills up like a jar as the gold comes
## in. Cards that draw themselves use paint(); tell() and set_share() are for
## one that stands by itself.

## Stardust's own lilac on a lilac pill needs to be darker to be seen.
const DUST_ON_DUST := Color(0.45, 0.30, 0.72)

var _words: String = ""
var _icon: String = "gold"
var _share: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## `icon` is "gold", "stardust", another of UiIcons, or empty for words that
## are not a price.
func tell(words: String, icon: String = "gold") -> void:
	if words != _words or icon != _icon:
		_words = words
		_icon = icon
		queue_redraw()


## How much of the price he has, 0 to 1. Redrawn only when it would show.
func set_share(share: float) -> void:
	share = clampf(share, 0.0, 1.0)
	if roundi(share * size.x) == roundi(_share * size.x) and (share >= 1.0) == (_share >= 1.0):
		return
	_share = share
	queue_redraw()


func can_pay() -> bool:
	return _share >= 1.0


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), _words, _icon, _share)


## `have` against `price`, never full while there is not enough, whatever the
## rounding says.
static func share_of(have: float, price: float) -> float:
	return 1.0 if have >= price else clampf(have / maxf(price, 1.0), 0.0, 0.97)


static func paint(on: CanvasItem, rect: Rect2, words: String, icon: String, share: float) -> void:
	var ready := share >= 1.0
	var dust := icon == "stardust"
	var tall := rect.size.y
	var full := UiTheme.STARDUST if dust else UiTheme.ACCENT
	on.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.85), tall * 0.5), rect)
	if ready:
		on.draw_style_box(PageArt.flat(full, tall * 0.5), rect)
		on.draw_style_box(PageArt.flat(full.lightened(0.35), 2.0),
			Rect2(rect.position + Vector2(tall * 0.5, 2.0), Vector2(rect.size.x - tall, 2.0)))
	elif share * rect.size.x > tall:
		# A jar with a round bottom: whole pixels, so that it is not a new box
		# every time a coin drops.
		on.draw_style_box(
			PageArt.flat(Color("#6b4a9a") if dust else Color("#8a5f2a"), tall * 0.5),
			Rect2(rect.position, Vector2(roundf(share * rect.size.x), tall)))

	var picture := PageArt.gold() if icon == "gold" else icon
	if ready and icon == "gold":
		# The same with a dark edge, as gold on gold is nothing.
		picture = "gold_dark" if UiIcons.ORDER.has("gold_dark") else "price"
	var mark := tall * 0.80 if not picture.is_empty() else 0.0
	var gap := 3.0 if mark > 0.0 else 0.0
	var letters := roundi(tall * 0.60)
	var wide := PageArt.width(words, letters)
	while wide + mark + gap > rect.size.x - tall * 0.5 and letters > 11:
		letters -= 1
		wide = PageArt.width(words, letters)
	var from := rect.position.x + (rect.size.x - wide - mark - gap) * 0.5
	if mark > 0.0 and UiIcons.ORDER.has(picture):
		UiIcons.paint(on, picture, Rect2(from, rect.position.y + (tall - mark) * 0.5, mark, mark),
			(DUST_ON_DUST if dust else Color.WHITE) if ready else Color(0.90, 0.88, 0.96))
		from += mark + gap
	PageArt.line(on, words, Rect2(from, rect.position.y, wide + 2.0, tall), letters,
		UiTheme.INK if ready else UiTheme.TEXT)
