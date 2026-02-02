class_name CardData
extends RefCounted

enum Suit { CLUBS, DIAMONDS, HEARTS, SPADES }
enum Rank { ACE = 1, TWO, THREE, FOUR, FIVE, SIX, SEVEN, EIGHT, NINE, TEN, JACK, QUEEN, KING }

# Suit symbols (Unicode)
const SUIT_SYMBOLS := {
	Suit.CLUBS: "♣",
	Suit.DIAMONDS: "♦",
	Suit.HEARTS: "♥",
	Suit.SPADES: "♠",
}

# Suit colors
const SUIT_COLORS := {
	Suit.CLUBS: Color.BLACK,
	Suit.DIAMONDS: Color.RED,
	Suit.HEARTS: Color.RED,
	Suit.SPADES: Color.BLACK,
}

# Rank display strings
const RANK_STRINGS := {
	Rank.ACE: "A",
	Rank.TWO: "2",
	Rank.THREE: "3",
	Rank.FOUR: "4",
	Rank.FIVE: "5",
	Rank.SIX: "6",
	Rank.SEVEN: "7",
	Rank.EIGHT: "8",
	Rank.NINE: "9",
	Rank.TEN: "10",
	Rank.JACK: "J",
	Rank.QUEEN: "Q",
	Rank.KING: "K",
}

# Standard card dimensions (poker size, in relative units)
const CARD_WIDTH := 2.5
const CARD_HEIGHT := 3.5
const CARD_THICKNESS := 0.02

# Get all 52 cards as [suit, rank] pairs
static func get_full_deck() -> Array:
	var cards := []
	for suit in Suit.values():
		for rank in Rank.values():
			cards.append([suit, rank])
	return cards

static func get_suit_name(suit: Suit) -> String:
	return Suit.keys()[suit]

static func get_rank_name(rank: Rank) -> String:
	return Rank.keys()[rank - 1]  # Rank enum starts at 1

static func get_card_name(suit: Suit, rank: Rank) -> String:
	return "%s of %s" % [get_rank_name(rank), get_suit_name(suit)]
