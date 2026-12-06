class_name RankRow
extends HFlowContainer
## The rank row of the main menu (GDD 32.1, DESIGN_SYSTEM.md 12.5): the rank's
## emblem, "Rank:" and the title, then the star and "{n} stars". Two parts 12 dp
## apart in a flow container, centered: the stars part wraps under the rank
## part only when the line is too narrow. Not tappable. The Scores strip
## (RankStrip) builds the same two parts.
## Owner: ui-systems-dev.

var rank_part: Part = null
var stars_part: StarsPart = null


## "Rank: Solver".
static func rank_text(rank: int) -> String:
	return "Rank: %s" % Career.rank_title(rank)


## "214 stars", "1 star".
static func stars_text(stars: int) -> String:
	return "1 star" if stars == 1 else "%d stars" % stars


func setup(s: GameSkin, emblem_side: float) -> void:
	alignment = FlowContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"h_separation", roundi(s.space_m))
	add_theme_constant_override(&"v_separation", roundi(s.space_xs))
	rank_part = Part.new()
	rank_part.name = "RankPart"
	rank_part.setup(s, emblem_side)
	add_child(rank_part)
	stars_part = StarsPart.new()
	stars_part.name = "StarsPart"
	stars_part.setup(s)
	add_child(stars_part)


## Shows the career's rank and lifetime stars.
func show_career(career: Career) -> void:
	if rank_part == null or career == null:
		return
	rank_part.show_rank(career.rank())
	stars_part.show_stars(career.lifetime_stars())


## The emblem, "Rank:" and the title.
class Part extends HBoxContainer:
	var emblem: BadgeView = null
	var caption: Label = null
	var title: Label = null

	func setup(s: GameSkin, emblem_side: float) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override(&"separation", roundi(s.space_xs))
		emblem = BadgeView.new()
		emblem.name = "Emblem"
		emblem.rank_index = 0
		emblem.custom_minimum_size = Vector2(emblem_side, emblem_side)
		emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(emblem)
		# 6 dp from the emblem to the caption (the box's own 4 dp and 2 more).
		var gap: Control = Control.new()
		gap.name = "EmblemGap"
		gap.custom_minimum_size.x = MenuSizes.EMBLEM_GAP - s.space_xs
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(gap)
		caption = UiKit.label(ThemeFactory.BODY_MUTED, "Rank:")
		caption.name = "Caption"
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(caption)
		title = UiKit.label(ThemeFactory.RANK_TITLE, Career.rank_title(0))
		title.name = "Title"
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(title)

	func show_rank(rank: int) -> void:
		emblem.rank_index = clampi(rank, 0, Career.RANK_COUNT - 1)
		UiKit.set_text(title, Career.rank_title(rank))


## The filled star and "{n} stars".
class StarsPart extends HBoxContainer:
	var mark: StarMark = null
	var count: Label = null

	func setup(s: GameSkin) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override(&"separation", roundi(s.space_xs))
		mark = StarMark.new()
		mark.name = "Star"
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(mark)
		count = UiKit.label(ThemeFactory.BODY_SMALL, "0 stars")
		count.name = "Count"
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(count)

	func show_stars(stars: int) -> void:
		UiKit.set_text(count, RankRow.stars_text(stars))


## One filled star of MenuSizes.STAR_MARK, drawn from the skin.
class StarMark extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(MenuSizes.STAR_MARK, MenuSizes.STAR_MARK)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _draw() -> void:
		StarRow.draw_star(self, Rect2(Vector2.ZERO, size), true, UiKit.skin_of(self), false)
