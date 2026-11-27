class_name Palette
extends RefCounted
## Pigmentos. Ver docs/design/direccion-artistica.md.

const COLORS := {
	"tinta": Color("171717"),
	"bermellon": Color("b8402f"),
	"indigo": Color("2f4a6b"),
	"azurita": Color("2e5c8a"),
	"malaquita": Color("45705a"),
	"ocre": Color("8f6531"),
	"gofun": Color("f6f2e4"),
	"grafito": Color("6f6a5f"),
}

static func of(name: String, alpha := 1.0) -> Color:
	return Color(COLORS.get(name, COLORS.tinta), alpha)
