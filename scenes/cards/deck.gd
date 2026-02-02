class_name Deck
extends RefCounted

var cards: Array = []
var discard_pile: Array = []

func _init() -> void:
	reset()

func reset() -> void:
	cards = CardData.get_full_deck()
	discard_pile.clear()

func shuffle() -> void:
	for i in range(cards.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var temp = cards[i]
		cards[i] = cards[j]
		cards[j] = temp

func draw() -> Array:
	if cards.is_empty():
		return []
	return cards.pop_back()

func draw_multiple(count: int) -> Array:
	var drawn := []
	for i in count:
		var card := draw()
		if card.is_empty():
			break
		drawn.append(card)
	return drawn

func discard(card: Array) -> void:
	discard_pile.append(card)

func return_discards_to_deck() -> void:
	cards.append_array(discard_pile)
	discard_pile.clear()

func cards_remaining() -> int:
	return cards.size()

func is_empty() -> bool:
	return cards.is_empty()
