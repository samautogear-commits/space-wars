class_name Names
const A := ["Tarn", "Ives", "Korrin", "Dace", "Mirel", "Oskan", "Pell", "Runa", "Sorrel", "Varo", "Wexley", "Yara", "Bram", "Calla", "Doran", "Esk", "Fenn", "Galen", "Hale", "Isk", "Jorah", "Kest", "Lunn", "Marek", "Nadir", "Orla", "Priya", "Quill", "Rook", "Sable", "Teo", "Ulan"]
const B := ["Hex", "Grim", "Volt", "Ash", "Crane", "Dusk", "Ember", "Flint", "Gore", "Husk", "Iron", "Jax", "Knell", "Lash", "Mire", "Null", "Onyx", "Pike", "Quarry", "Rust", "Slate", "Thorn", "Umber", "Vex", "Wrath", "Yoke", "Zero", "Brand", "Cinder", "Dread", "Fang", "Gall"]
static func pick(side: int, i: int) -> String: return (A if side == 0 else B)[i % 32] + "-%02d" % ((i * 37) % 89 + 10)
