"""Shared order for the office sheet, listening page and in-game recordings."""
# Scene key, room, movement, reverberation time, send, air band, air speed.
FLOORS = [
    ("gallery", "Reception", "Platform Bell", 2.68, .45, (148, 1680), .70),
    ("press", "Copy Room", "Second Copy", .76, .22, (270, 2370), .91),
    ("lightwell", "Atrium", "A Square of Sky", 4.8, .71, (186, 2970), .82),
    ("eclipse", "Boardroom", "Closed Session", 1.47, .27, (74, 760), .51),
    ("bindery", "Records", "Carbon Paper", 1.06, .2, (107, 1440), .61),
    ("skyline", "Lift", "Between Floors", 2.91, .43, (88, 906), .54),
    ("express", "Shuttle", "Last Local", 1.72, .23, (75, 1570), .75),
    ("loom", "Payroll", "Time and a Half", 1.33, .28, (131, 1250), .65),
]
BANKS = ("Lobby", "Transit")

# Bring the softer short strings forward without lifting the brighter bells.
BALANCES = [.194, .21, .159, .218, .21, .215, .262, .213]
