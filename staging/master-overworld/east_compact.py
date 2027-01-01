"""Place the concert terrace, caldera and Astral crossing in the paired Overworld.

Only earthworks, deck spans and their rail runs change length. Move each
sculpture, its trim and its colliders together. Coordinates are in studs.
"""
import math
import re


# West contacts the Academy at x=-60. The venue's south face is also the
# backdrop for the Garden. The split at x=136 leaves a full-width ramp notch.
SHELVES = {
    #                         west, east, north, south
    "AmphitheatrePlateau0": (-60, 20, -444, -120),
    "AmphitheatrePlateau1": (20, 136, -444, -234),
    "VolcanoPlateau0": (136, 280, -256, 126),
    "VolcanoPlateau1": (20, 136, -234, 25),
    "VolcanoPlateau2": (20, 136, 55, 126),
}

BRIDGES = {
    "AcademyAmphitheatre": ((-125, 32, -282), (8, 32, -282)),
    "VolcanoBridgeNorth": ((8, 32, -144), (90, 32, -133)),
    "VolcanoBridgeSouth": ((-2, 16, 40), (136, 32, 40)),
}

# Offsets from the source map. The middle cabinet retains the western chain
# anchor. Group the others behind the seats, clear of the lowered shrine.
CABINETS = ((-50, -5), (-82, 48), (-133, -20))

# Open the northern promenade between the concert seats and the volcano.
# Leave the summit, Ignis ring, survey crystal and viaduct approaches free.
RIDGE_SHIFTS = {
    0: (-230, 10),
    1: (-220, 10),
    3: (-188, -4),
    7: (-149, 133),
    8: (-127, -9),
    9: (-103, 86),
}
RIM_SHIFTS = (
    # Keep the tilted upper facets clear of the violet trail, too. These
    # rocks are decorative, so a successful navmesh route can pass inside one.
    (-181, 124), (-186, 179), (-94, 52), (-135, 18),
    (-221, 7), (-232, 13), (-229, 15), (-217, 10),
    (-177, -16), (-162, -12), (-186, -14),
)


def _span(a, b, width, height, *, deck=False):
    """Align the local Z axis to the segment, matching CompactCity's YXZ frame."""
    dx, dy, dz = (end - start for start, end in zip(a, b))
    run = math.hypot(dx, dz)
    length = math.hypot(run, dy)
    x, y, z = ((start + end) / 2 for start, end in zip(a, b))
    if deck:
        # Anchor the walking surface to the end floors, not the part center.
        x += height / 2 * dy * dx / (run * length)
        y -= height / 2 * run / length
        z += height / 2 * dy * dz / (run * length)
        if dy == 0:
            y += .08
    return (x, y, z, width, height, length,
            -math.degrees(math.atan2(dy, run)), math.degrees(math.atan2(dx, dz)), 0)


def _rail(bridge, side, kind, index, w, h, d):
    """Rebuild the two original guard designs with four evenly spaced bays."""
    south = bridge == "1"
    a, b = BRIDGES["VolcanoBridgeSouth" if south else "VolcanoBridgeNorth"]
    dx, dy, dz = (end - start for start, end in zip(a, b))
    run = math.hypot(dx, dz)
    edge = (14.75 if south else 16.8) * int(side)

    def at(t, rise, extra=0):
        offset = edge + extra * int(side)
        return a[0] + dx*t - dz/run*offset, a[1] + dy*t + rise, a[2] + dz*t + dx/run*offset

    if kind in ("Stringer", "CapRail"):
        if kind == "Stringer":
            height = .62 if south else -1.5
        else:
            height = 3.57 if south else 6.8
        return _span(at(0, height), at(1, height), w, h)
    t = int(index) / 4
    if kind == "Truss":
        if south:
            return _span(at(t, -1.65, .63), at(t+.25, 2.92, .63), w, h)
        return _span(at(t, -3), at(t+.25, -8), w, h)
    if south:
        t = (.8 + (run - 1.6) * t) / run
        position = at(t, .68) if kind == "Post" else at(t, 2.82, .75)
    else:
        position = at(t, 3.5 if kind == "Post" else 6.2)
    return (*position, w, h, d, 0, 0, 0)


def transform(name, x, y, z, w, h, d, rx, ry, rz):
    """Return a compact eastern part, or None for a different district."""
    def move(dx, dz):
        return x+dx, y, z+dz, w, h, d, rx, ry, rz

    if name in SHELVES:
        left, right, north, south = SHELVES[name]
        return ((left+right)/2, y, (north+south)/2, right-left, h, south-north, rx, ry, rz)
    if name in BRIDGES:
        return _span(*BRIDGES[name], w, h, deck=True)
    if name.startswith("EastBridge"):
        rail = re.fullmatch(r"EastBridge([01])Side(-?1)(Stringer|CapRail|Post|Rivet|Truss)([0-4]?)", name)
        if not rail:
            raise ValueError(f"Unknown guard component {name}")
        return _rail(*rail.groups(), w, h, d)
    cabinet = re.match(r"(?:Speaker(?:Tower)?|NorthAudio)([012])", name)
    if cabinet:
        return move(*CABINETS[int(cabinet[1])])
    if name.startswith("NorthMusicFacade"):
        # MusicTier4 runs from radius 112 to 120. The old panels at 126
        # floated a stud above the shelf and left an alley behind each bank.
        inlay = "Inlay" in name
        depth = .16 if inlay else d
        radius = (121 if inlay else 120) + depth/2
        return (8+radius*math.sin(math.radians(ry)), y-1, -282+radius*math.cos(math.radians(ry)),
                w, h, depth, rx, ry, rz)
    if name.startswith(("Music", "NorthMusic", "NorthStage", "Equalizer")):
        return move(-82, 48)
    ridge = re.match(r"(?:VolcanicRidge|LandmarkBasalt)(\d+)", name)
    if ridge:
        return move(*RIDGE_SHIFTS.get(int(ridge[1]), (-188, 10)))
    rim = re.fullmatch(r"East(?:RimShard|RimFacet|MineralSeam)(\d+)", name)
    if rim:
        return move(*RIM_SHIFTS[int(rim[1])])
    # The western chain now spans from the central speaker's face to the
    # original Astral fastening. Preserve the sag and all four bars per link.
    if name.startswith("Chain0_"):
        fraction = int(name.split("_")[1].split("A")[0].split("B")[0]) / 15
        return move(-188 + 66*fraction, -12 - 8*fraction)
    if name in ("EastTetherAnchor2", "EastTetherClamp2"):
        return move(-188, -12)
    if name in ("EastTetherAnchor3", "EastTetherClamp3"):
        # Recess the starter shackle into the caldera, below the first tread.
        y -= 29.8
        return move(-186, -25)
    if name.startswith("Chain1_"):
        # Regions dresses and turns the original bars around the new treads.
        t = int(name.split("_")[1].split("A")[0].split("B")[0]) / 15
        return move(-186 + 64*t, -25 + 5*t)
    # Keep the southwest tributary on the basalt above the ramp cutout.
    if name == "BranchLava2":
        return _span((122, y, -30), (92, y, 16), w, h)
    if name == "LavaFissure3":
        return move(-169, 10)
    if name.startswith("EastLava12"):
        return _span((132, y, -155), (96, y, -99), w, h)
    if name == "ShrineUnderFacet0":
        # Meet the bottom of the floating deck at 50 and the next step at 43.
        y, h = 46.5, 7
    if re.fullmatch(r"ShrineTier[012]\d", name):
        # A suspended inner row trapped the camera under its lip at the ring.
        # Seat every row on the deck, keep the arch's middle support height
        # and preserve the tiny per-segment offsets that prevent z-fighting.
        deck = 64
        top = y + h / 2 - (6 if name.startswith("ShrineTier2") else 0)
        return x-122, (top+deck)/2, z-20, w, top-deck, d, rx, ry, rz
    if name.startswith(("EastPortal", "EastCrystal", "EastShrine", "Shrine", "FloatingShrine", "Crystal",
                        "EastTetherAnchor", "EastTetherClamp")):
        if name in ("EastTetherAnchor1", "EastTetherClamp1"):
            y -= 2.1
        return move(-122, -20)
    if name.startswith(("East", "Chain", "Shrine", "FloatingShrine", "Crystal",
                        "Ignis", "Lava", "BranchLava")):
        return move(-188, 10)
    return None
