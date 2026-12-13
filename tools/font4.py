"""Hand-made 3x7 font for mode 0 (4 wide pixels per tile: 1 gap + 3 glyph columns).

The arcade glyphs are 7x7 pixels; halving them to 4 mode 0 pixels makes them
unreadable (N -> 4, R -> 2...). These replace the text tiles of the char set.
"""

GLYPHS = {
    'A': ".X.|X.X|X.X|XXX|X.X|X.X|X.X",
    'B': "XX.|X.X|X.X|XX.|X.X|X.X|XX.",
    'C': ".XX|X..|X..|X..|X..|X..|.XX",
    'D': "XX.|X.X|X.X|X.X|X.X|X.X|XX.",
    'E': "XXX|X..|X..|XX.|X..|X..|XXX",
    'F': "XXX|X..|X..|XX.|X..|X..|X..",
    'G': ".XX|X..|X..|X.X|X.X|X.X|.XX",
    'H': "X.X|X.X|X.X|XXX|X.X|X.X|X.X",
    'I': "XXX|.X.|.X.|.X.|.X.|.X.|XXX",
    'J': "..X|..X|..X|..X|..X|X.X|.X.",
    'K': "X.X|X.X|XX.|X..|XX.|X.X|X.X",
    'L': "X..|X..|X..|X..|X..|X..|XXX",
    'M': "X.X|XXX|XXX|X.X|X.X|X.X|X.X",
    'N': "XX.|X.X|X.X|X.X|X.X|X.X|X.X",
    'O': ".X.|X.X|X.X|X.X|X.X|X.X|.X.",
    'P': "XX.|X.X|X.X|XX.|X..|X..|X..",
    'Q': ".X.|X.X|X.X|X.X|X.X|XX.|.XX",
    'R': "XX.|X.X|X.X|XX.|X.X|X.X|X.X",
    'S': ".XX|X..|X..|.X.|..X|..X|XX.",
    'T': "XXX|.X.|.X.|.X.|.X.|.X.|.X.",
    'U': "X.X|X.X|X.X|X.X|X.X|X.X|XXX",
    'V': "X.X|X.X|X.X|X.X|X.X|.X.|.X.",
    'W': "X.X|X.X|X.X|X.X|XXX|XXX|X.X",
    'X': "X.X|X.X|X.X|.X.|X.X|X.X|X.X",
    'Y': "X.X|X.X|X.X|.X.|.X.|.X.|.X.",
    'Z': "XXX|..X|..X|.X.|X..|X..|XXX",
    '0': ".X.|X.X|X.X|X.X|X.X|X.X|.X.",
    '1': ".X.|XX.|.X.|.X.|.X.|.X.|XXX",
    '2': "XX.|..X|..X|.X.|X..|X..|XXX",
    '3': "XX.|..X|..X|.X.|..X|..X|XX.",
    '4': "X.X|X.X|X.X|XXX|..X|..X|..X",
    '5': "XXX|X..|X..|XX.|..X|..X|XX.",
    '6': ".XX|X..|X..|XX.|X.X|X.X|.X.",
    '7': "XXX|..X|..X|.X.|.X.|.X.|.X.",
    '8': ".X.|X.X|X.X|.X.|X.X|X.X|.X.",
    '9': ".X.|X.X|X.X|.XX|..X|..X|XX.",
    '.': "...|...|...|...|...|...|.X.",
    ',': "...|...|...|...|...|.X.|X..",
    ':': "...|.X.|...|...|...|.X.|...",
    ';': "...|.X.|...|...|...|.X.|X..",
    '-': "...|...|...|XXX|...|...|...",
    '+': "...|.X.|.X.|XXX|.X.|.X.|...",
    '=': "...|...|XXX|...|XXX|...|...",
    '!': ".X.|.X.|.X.|.X.|.X.|...|.X.",
    '?': "XX.|..X|..X|.X.|.X.|...|.X.",
    "'": ".X.|.X.|...|...|...|...|...",
    '"': "X.X|X.X|...|...|...|...|...",
    '(': "..X|.X.|.X.|.X.|.X.|.X.|..X",
    ')': "X..|.X.|.X.|.X.|.X.|.X.|X..",
    '/': "..X|..X|.X.|.X.|.X.|X..|X..",
    '<': "...|..X|.X.|X..|.X.|..X|...",
    '>': "...|X..|.X.|..X|.X.|X..|...",
    '*': "...|X.X|.X.|XXX|.X.|X.X|...",
}


def code_map():
    """arcade char code -> glyph key (same layout in Rally-X and New Rally-X)."""
    m = {}
    for i, ch in enumerate('0123456789ABCDEF'):
        m[i] = ch                       # #00-#0F hex digits (scores)
    for code in range(0x21, 0x5B):
        ch = chr(code)
        if ch in GLYPHS:
            m[code] = ch                # ASCII punctuation, digits, A-Z
    return m


def glyph_pens(key, fg):
    """8 rows x 4 mode 0 pixels of pen indices (0 = background)."""
    rows = GLYPHS[key].split('|')
    out = []
    for y in range(8):
        r = rows[y] if y < 7 else '...'
        out.append([0] + [fg if c == 'X' else 0 for c in r])
    return out


# Namco logo (tiles #19-#1F, 56x8 arcade pixels): halving per tile breaks the
# odd-aligned strokes ("nE-JO"), so it is redrawn at 28x8 wide pixels.
LOGO = [
    "." + "XXX." + "." + "XXX." + "." + "XXXX." + "." + ".XXX" + "." + ".XX." + "..",
    "." + "XXXX" + "." + "XXXX" + "." + "XXXXX" + "." + "XXXX" + "." + "XXXX" + "..",
    "." + "X..X" + "." + "...X" + "." + "X.X.X" + "." + "X..." + "." + "X..X" + "..",
    "." + "X..X" + "." + "XXXX" + "." + "X.X.X" + "." + "X..." + "." + "X..X" + "..",
    "." + "X..X" + "." + "XXXX" + "." + "X.X.X" + "." + "X..." + "." + "X..X" + "..",
    "." + "X..X" + "." + "X..X" + "." + "X.X.X" + "." + "X..." + "." + "X..X" + "..",
    "." + "X..X" + "." + "XXXX" + "." + "X.X.X" + "." + "XXXX" + "." + "XXXX" + "..",
    "." + "X..X" + "." + "XXXX" + "." + "X.X.X" + "." + ".XXX" + "." + ".XX." + "..",
]
LOGO_FIRST = 0x19


def logo_pens(code, fg):
    i = code - LOGO_FIRST
    return [[fg if c == 'X' else 0 for c in row[i * 4:i * 4 + 4]] for row in LOGO]
