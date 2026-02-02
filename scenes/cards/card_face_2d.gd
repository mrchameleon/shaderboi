class_name CardFace2D
extends SubViewport

@onready var background: ColorRect = $Background
@onready var top_left_rank: Label = $TopLeftRank
@onready var top_left_suit: Label = $TopLeftSuit
@onready var bottom_right_rank: Label = $BottomRightRank
@onready var bottom_right_suit: Label = $BottomRightSuit
@onready var center_display: Label = $CenterDisplay
@onready var pips_container: Control = $PipsContainer

var suit: CardData.Suit = CardData.Suit.SPADES
var rank: CardData.Rank = CardData.Rank.ACE

const CARD_WIDTH := 256
const CARD_HEIGHT := 358

# Pip positions for numbered cards (normalized 0-1 coordinates)
const PIP_LAYOUTS := {
	2: [Vector2(0.5, 0.25), Vector2(0.5, 0.75)],
	3: [Vector2(0.5, 0.2), Vector2(0.5, 0.5), Vector2(0.5, 0.8)],
	4: [Vector2(0.3, 0.25), Vector2(0.7, 0.25), Vector2(0.3, 0.75), Vector2(0.7, 0.75)],
	5: [Vector2(0.3, 0.25), Vector2(0.7, 0.25), Vector2(0.5, 0.5), Vector2(0.3, 0.75), Vector2(0.7, 0.75)],
	6: [Vector2(0.3, 0.2), Vector2(0.7, 0.2), Vector2(0.3, 0.5), Vector2(0.7, 0.5), Vector2(0.3, 0.8), Vector2(0.7, 0.8)],
	7: [Vector2(0.3, 0.2), Vector2(0.7, 0.2), Vector2(0.5, 0.35), Vector2(0.3, 0.5), Vector2(0.7, 0.5), Vector2(0.3, 0.8), Vector2(0.7, 0.8)],
	8: [Vector2(0.3, 0.2), Vector2(0.7, 0.2), Vector2(0.5, 0.35), Vector2(0.3, 0.5), Vector2(0.7, 0.5), Vector2(0.5, 0.65), Vector2(0.3, 0.8), Vector2(0.7, 0.8)],
	9: [Vector2(0.3, 0.2), Vector2(0.7, 0.2), Vector2(0.3, 0.4), Vector2(0.7, 0.4), Vector2(0.5, 0.5), Vector2(0.3, 0.6), Vector2(0.7, 0.6), Vector2(0.3, 0.8), Vector2(0.7, 0.8)],
	10: [Vector2(0.3, 0.15), Vector2(0.7, 0.15), Vector2(0.5, 0.28), Vector2(0.3, 0.38), Vector2(0.7, 0.38), Vector2(0.3, 0.62), Vector2(0.7, 0.62), Vector2(0.5, 0.72), Vector2(0.3, 0.85), Vector2(0.7, 0.85)],
}

func _ready() -> void:
	size = Vector2i(CARD_WIDTH, CARD_HEIGHT)
	update_display()

func set_card(new_suit: CardData.Suit, new_rank: CardData.Rank) -> void:
	suit = new_suit
	rank = new_rank
	if is_inside_tree():
		update_display()

func update_display() -> void:
	var suit_color: Color = CardData.SUIT_COLORS[suit]
	var suit_symbol: String = CardData.SUIT_SYMBOLS[suit]
	var rank_str: String = CardData.RANK_STRINGS[rank]

	# Make colors more saturated for better visibility
	if suit_color == Color.RED:
		suit_color = Color(0.85, 0.1, 0.1)
	else:
		suit_color = Color(0.1, 0.1, 0.1)

	# Update corner labels
	top_left_rank.text = rank_str
	top_left_rank.add_theme_color_override("font_color", suit_color)

	top_left_suit.text = suit_symbol
	top_left_suit.add_theme_color_override("font_color", suit_color)

	bottom_right_rank.text = rank_str
	bottom_right_rank.add_theme_color_override("font_color", suit_color)

	bottom_right_suit.text = suit_symbol
	bottom_right_suit.add_theme_color_override("font_color", suit_color)

	# Handle center display based on rank
	_update_center_display(suit_color, suit_symbol, rank_str)

func _update_center_display(suit_color: Color, suit_symbol: String, rank_str: String) -> void:
	# Clear existing pips
	for child in pips_container.get_children():
		child.queue_free()

	center_display.visible = false
	pips_container.visible = false

	if rank >= CardData.Rank.JACK:
		# Face cards - show large letter
		center_display.visible = true
		center_display.text = rank_str
		center_display.add_theme_color_override("font_color", suit_color)
	elif rank == CardData.Rank.ACE:
		# Ace - show large suit symbol
		center_display.visible = true
		center_display.text = suit_symbol
		center_display.add_theme_color_override("font_color", suit_color)
	else:
		# Number cards - show pips
		pips_container.visible = true
		_create_pips(suit_color, suit_symbol)

func _create_pips(suit_color: Color, suit_symbol: String) -> void:
	var rank_value: int = rank
	if not PIP_LAYOUTS.has(rank_value):
		return

	var positions: Array = PIP_LAYOUTS[rank_value]
	var pip_area_y_start := 60.0
	var pip_area_height := CARD_HEIGHT - 120.0
	var pip_area_x_start := 30.0
	var pip_area_width := CARD_WIDTH - 60.0

	for i in range(positions.size()):
		var pos: Vector2 = positions[i]
		var pip := Label.new()
		pip.text = suit_symbol
		pip.add_theme_font_size_override("font_size", 36)
		pip.add_theme_color_override("font_color", suit_color)
		pip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pip.size = Vector2(40, 40)

		var x := pip_area_x_start + pos.x * pip_area_width - 20
		var y := pip_area_y_start + pos.y * pip_area_height - 20
		pip.position = Vector2(x, y)

		# Flip bottom pips
		if pos.y > 0.5:
			pip.rotation = PI
			pip.pivot_offset = Vector2(20, 20)

		pips_container.add_child(pip)
