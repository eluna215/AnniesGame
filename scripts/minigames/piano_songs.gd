extends RefCounted
## Each pair is a pitch in semitones above middle C and the beats until the next note.
## The nursery rhymes use their traditional melodies, arranged for one octave.

const C4 := 0
const CS4 := 1
const D4 := 2
const DS4 := 3
const E4 := 4
const F4 := 5
const FS4 := 6
const G4 := 7
const GS4 := 8
const A4 := 9
const AS4 := 10
const C5 := 12

const SONGS := {
	"piano_twinkle": {
		"title": "Twinkle, Twinkle, Little Star", "description": "Steady beat",
		"beat": 0.72, "hit_window": 0.29,
		"melody": [
			[C4, 1], [C4, 1], [G4, 1], [G4, 1], [A4, 1], [A4, 1], [G4, 2],
			[F4, 1], [F4, 1], [E4, 1], [E4, 1], [D4, 1], [D4, 1], [C4, 2],
			[G4, 1], [G4, 1], [F4, 1], [F4, 1], [E4, 1], [E4, 1], [D4, 2],
			[G4, 1], [G4, 1], [F4, 1], [F4, 1], [E4, 1], [E4, 1], [D4, 2],
			[C4, 1], [C4, 1], [G4, 1], [G4, 1], [A4, 1], [A4, 1], [G4, 2],
			[F4, 1], [F4, 1], [E4, 1], [E4, 1], [D4, 1], [D4, 1], [C4, 2],
		],
	},
	"piano_mary": {
		"title": "Mary Had a Little Lamb", "description": "Four white keys",
		"beat": 0.76, "hit_window": 0.30,
		"melody": [
			[E4, 1], [D4, 1], [C4, 1], [D4, 1], [E4, 1], [E4, 1], [E4, 2],
			[D4, 1], [D4, 1], [D4, 2], [E4, 1], [G4, 1], [G4, 2],
			[E4, 1], [D4, 1], [C4, 1], [D4, 1], [E4, 1], [E4, 1], [E4, 1], [E4, 1],
			[D4, 1], [D4, 1], [E4, 1], [D4, 1], [C4, 4],
		],
	},
	"piano_london_bridge": {
		"title": "London Bridge Is Falling Down", "description": "Quick pairs",
		"beat": 0.84, "hit_window": 0.19,
		"melody": [
			[G4, 1.5], [A4, 0.5], [G4, 1], [F4, 1], [E4, 1], [F4, 1], [G4, 2],
			[D4, 1], [E4, 1], [F4, 2], [E4, 1], [F4, 1], [G4, 2],
			[G4, 1.5], [A4, 0.5], [G4, 1], [F4, 1], [E4, 1], [F4, 1], [G4, 2],
			[D4, 2], [G4, 2], [E4, 1], [C4, 3],
		],
	},
	"piano_row_your_boat": {
		"title": "Row, Row, Row Your Boat", "description": "Groups of three",
		"beat": 0.42, "hit_window": 0.19,
		"melody": [
			[C4, 3], [C4, 3], [C4, 2], [D4, 1], [E4, 3],
			[E4, 2], [D4, 1], [E4, 2], [F4, 1], [G4, 6],
			[C5, 1], [C5, 1], [C5, 1], [G4, 1], [G4, 1], [G4, 1],
			[E4, 1], [E4, 1], [E4, 1], [C4, 1], [C4, 1], [C4, 1],
			[G4, 2], [F4, 1], [E4, 2], [D4, 1], [C4, 6],
		],
	},
	"piano_jingle_bells": {
		"title": "Jingle Bells", "description": "Chorus",
		"beat": 0.63, "hit_window": 0.27,
		"melody": [
			[E4, 1], [E4, 1], [E4, 2], [E4, 1], [E4, 1], [E4, 2],
			[E4, 1], [G4, 1], [C4, 1], [D4, 1], [E4, 4],
			[F4, 1], [F4, 1], [F4, 1], [F4, 1], [F4, 1], [E4, 1], [E4, 1], [E4, 1],
			[E4, 1], [D4, 1], [D4, 1], [E4, 1], [D4, 2], [G4, 2],
			[E4, 1], [E4, 1], [E4, 2], [E4, 1], [E4, 1], [E4, 2],
			[E4, 1], [G4, 1], [C4, 1], [D4, 1], [E4, 4],
			[F4, 1], [F4, 1], [F4, 1], [F4, 1], [F4, 1], [E4, 1], [E4, 1], [E4, 1],
			[G4, 1], [G4, 1], [F4, 1], [D4, 1], [C4, 4],
		],
	},
	"piano_first": {
		"title": "First Melody", "description": "White-key practice",
		"beat": 0.88, "hit_window": 0.33,
		"melody": [
			[C4, 1], [D4, 1], [E4, 1], [G4, 1], [G4, 1], [F4, 1], [E4, 1], [D4, 1],
			[E4, 1], [F4, 1], [G4, 1], [A4, 1], [C5, 1], [A4, 1], [G4, 2],
			[F4, 1], [E4, 1], [D4, 1], [C4, 1],
		],
	},
	"piano_sharps": {
		"title": "Sharps and Flats", "description": "Black-key practice",
		"beat": 0.70, "hit_window": 0.25,
		"melody": [
			[D4, 1], [E4, 1], [FS4, 1], [A4, 1], [G4, 1], [FS4, 1], [E4, 1], [D4, 1],
			[E4, 1], [FS4, 1], [G4, 1], [GS4, 1], [A4, 2], [AS4, 1], [A4, 1], [G4, 1],
			[FS4, 1], [F4, 1], [DS4, 1], [D4, 1], [CS4, 1], [D4, 1],
		],
	},
}
