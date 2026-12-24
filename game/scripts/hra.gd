class_name Hra
## Odkazy na právě běžící úroveň a krátké pomocné funkce.
static var L: Level
static func c(k: String) -> Color: return Game.COLORS.get(k, Color.WHITE)
static func diff(a: Variant, b: Variant, cc: Variant) -> Variant: return [a, b, cc][Game.diff]
