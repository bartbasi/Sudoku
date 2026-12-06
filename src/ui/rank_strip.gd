class_name RankStrip
extends VBoxContainer
## The rank strip under the Scores title (GDD 32.5, DESIGN_SYSTEM.md 12.5), on
## every tab. Line 1: the 24 dp emblem, "Rank:" and the title at the left, the
## star and "{n} stars" at the right end. Line 2: "Rank points {p}. {m} more
## for {next}." or "Rank points {p}. Top rank reached." Flat, not tappable.
## Owner: ui-systems-dev.

var rank_part: RankRow.Part = null
var stars_part: RankRow.StarsPart = null
var points_line: Label = null
var line_one: HBoxContainer = null


## "Rank points 21930. 18070 more for Veteran." or "Rank points 400000. Top rank reached."
static func points_text(career: Career) -> String:
	if career.rank() >= Career.RANK_COUNT - 1:
		return "Rank points %d. Top rank reached." % career.rank_points()
	return "Rank points %d. %d more for %s." % [career.rank_points(), career.points_to_next(), Career.rank_title(career.rank() + 1)]


func setup(s: GameSkin) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", roundi(MenuSizes.STRIP_LINE_GAP))
	line_one = UiKit.hbox(s.space_m)
	line_one.name = "LineOne"
	add_child(line_one)
	rank_part = RankRow.Part.new()
	rank_part.name = "RankPart"
	rank_part.setup(s, MenuSizes.EMBLEM_STRIP)
	line_one.add_child(rank_part)
	var spread: Control = Control.new()
	spread.name = "Spread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_one.add_child(spread)
	stars_part = RankRow.StarsPart.new()
	stars_part.name = "StarsPart"
	stars_part.setup(s)
	line_one.add_child(stars_part)
	points_line = UiKit.label(ThemeFactory.BODY_MUTED, "", true)
	points_line.name = "Points"
	add_child(points_line)


func show_career(career: Career) -> void:
	if rank_part == null or career == null:
		return
	rank_part.show_rank(career.rank())
	stars_part.show_stars(career.lifetime_stars())
	UiKit.set_text(points_line, points_text(career))


## The width the strip likes: line 1 as it is, or line 2 on one line.
func natural_width() -> float:
	var font: Font = points_line.get_theme_font(&"font")
	var font_size: int = points_line.get_theme_font_size(&"font_size")
	var line_two: float = font.get_string_size(points_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	return maxf(line_one.get_combined_minimum_size().x, line_two)


## The height the strip needs at this width: line 2 wraps when it must.
func height_for(width: float) -> float:
	points_line.size = Vector2(maxf(1.0, width), points_line.size.y)
	return line_one.get_combined_minimum_size().y + MenuSizes.STRIP_LINE_GAP + points_line.get_combined_minimum_size().y
