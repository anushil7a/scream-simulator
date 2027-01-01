"""Run the finish module with Instance/CFrame doubles, not Studio physics or visual evidence."""
import json
import math
import re
from pathlib import Path
import subprocess
import sys
import tempfile
R=Path(__file__).resolve().parents[1]; S=R/'src/ServerScriptService'
doc=json.loads((R/'prototypes/map10/finish_geometry.json').read_text())
assert set(doc['groups'])=={'Stadium','North','East','Coast','Landmark'}
base = json.loads((R/'prototypes/map10/geometry.json').read_text())
ridge_indices = {m[1] for part in base['parts'] if (m := re.fullmatch(r'VolcanicRidge(\d+)', part['id']))}
basalt_parts = [part for part in doc['parts'] if part['id'].startswith('LandmarkBasalt')]
assert {part['id'] for part in basalt_parts} == {
    f'LandmarkBasalt{index}{suffix}' for index in ridge_indices for suffix in ('Long', 'Cut')
}, 'Basalt crowns must follow the standing ridges and leave the bridge gate open'
assert all(not part['collidable'] for part in basalt_parts)
assert not any(re.fullmatch(r'NorthPavilion[0-3]Entablature|StadiumEntry(?:-1|1)(?:Lantern|LanternLens|GlazedPanel)|StadiumCorner-246_(?:36|204)Z', part['id']) for part in doc['parts'])
solid_parts = [part for part in doc['parts'] if part['collidable']]
expected_groups = {
    r'EastBridge1Side(?:-1|1)(?:Stringer|CapRail)': 4,
    r'StadiumEntry(?:-1|1)(?:Plinth|Stone)': 4,
    r'StadiumButtress[0134567]_[01](?:Base|Stem)': 28,
    r'NorthCourtPlanter[0-3]': 4,
    r'NorthAcademyMarqueePost[LR]': 2,
    r'NorthMusicMarqueePost[LR]': 2,
    r'CoastBench(?:Slat[0-3]_(?:-1[.]3|0|1[.]3)|Back[0-3]|Foot[0-3]_(?:-1|1))': 24,
    r'CoastPlanter[0-5]': 6,
    r'CoastBollard[01]': 2,
    r'LandmarkCoastPalm[0-5]Trunk': 6,
}
for pattern, count in expected_groups.items():
    assert sum(bool(re.fullmatch(pattern, part['id'])) for part in solid_parts) == count, pattern
assert len(solid_parts) == sum(expected_groups.values())

def footprint(part):
    x, _, z = part['position']
    sx, sy, sz = part['size']
    rx, ry, rz = map(math.radians, part['rotation'])
    # Conservative XZ bound for the authored cylinders, yawed blocks and tilted trunks.
    if part['shape'] == 'Cylinder':
        assert part['rotation'] == [0, 0, 90]
        return x - sy/2, x + sy/2, z - sz/2, z + sz/2
    # Match Map10Finish's yaw * pitch * roll. Project the three local box
    # axes on world X and Z before summing their unsigned half extents.
    cx,cy,cz = map(math.cos,(rx,ry,rz))
    ax,ay,az = map(math.sin,(rx,ry,rz))
    hx = (abs(cy*cz+ay*ax*az)*sx + abs(-cy*az+ay*ax*cz)*sy + abs(ay*cx)*sz)/2
    hz = (abs(-ay*cz+cy*ax*az)*sx + abs(ay*az+cy*ax*cz)*sy + abs(cy*cx)*sz)/2
    return x - hx, x + hx, z - hz, z + hz

def check_footprint(rotation,shape,expected):
    sample={'position':[0,0,0],'size':[2,4,8],'rotation':rotation,'shape':shape}
    assert all(math.isclose(actual,want,abs_tol=1e-8) for actual,want in zip(footprint(sample),expected)), \
        'Incorrect rotated footprint for '+str(rotation)

check_footprint([0,0,90],'Cylinder',(-2,2,-4,4))
check_footprint([0,90,90],None,(-4,4,-2,2))
diagonal=3/math.sqrt(2)
check_footprint([0,0,45],None,(-diagonal,diagonal,-4,4))
pitched_extent=6/math.sqrt(2)
check_footprint([-45,90,0],None,(-pitched_extent,pitched_extent,-1,1))

def assert_clear(name, x0, x1, z0, z1):
    for part in solid_parts:
        left, right, near, far = footprint(part)
        assert right < x0 or left > x1 or far < z0 or near > z1, (name, part['id'])

assert_clear('stadium east gate', -260, -170, 108, 132)
assert_clear('academy spawn approach', -340, -260, -274, -247)
assert_clear('academy directory passage', -290, -282, -278, -276)
assert_clear('Amphitheatre arrival', 108, 116, -233, -225)
assert_clear('academy training corridor', -475, -125, -413, -387)
assert_clear('Amphitheatre marquee centre', 107, 117, -243, -231)
assert all(part['id'] not in {'NorthMusicFacade6','NorthMusicFacadeInlay6'} for part in doc['parts']), \
    'A decorative wall masks the west entrance'
assert_clear('Amphitheatre west bridge', -70, 90, -346, -314)
assert_clear('coastal walkway centre', -480, 480, 410, 430)
assert_clear('coastal pitch', 254, 366, 257.5, 342.5)
assert_clear('dock centre', -227, -213, 430, 589)

def assert_south_guard(parts):
    deck = next(p for p in base['parts'] if p['id'] == 'VolcanoBridgeSouth')
    pitch, yaw, _ = deck['rotation']
    dx, dy, dz = deck['position']
    angle = math.radians(-pitch)
    cosine, sine = math.cos(angle), math.sin(angle)

    def upper_surface(part, world_x):
        x, y, _ = part['position']
        grade = math.radians(-part['rotation'][0])
        return y + (world_x - x) * math.tan(grade) + part['size'][1] / (2 * math.cos(grade))

    for side in (-1, 1):
        previous_top = None
        for role in ('Stringer', 'CapRail'):
            part = parts[f'EastBridge1Side{side}{role}']
            assert part['collidable'] and part['material'] == 'Metal', 'Southern guard must be visible solid metal'
            assert all(math.isclose(actual, expected, abs_tol=1e-6) for actual, expected in
                       zip(part['rotation'], (pitch, yaw, 0))), 'Southern guard lost deck grade'
            x, y, z = part['position']
            width, height, length = part['size']
            lateral = (z - dz) * side
            assert deck['size'][0]/2 - .1 <= lateral + width/2 and 13.8 <= lateral - width/2 <= 14.3, (
                'Southern guard leaves a side gap or narrows the walking lane')
            bottom = (y - dy) * cosine - (x - dx) * sine - height/2 - deck['size'][1]/2
            top = bottom + height
            if role == 'Stringer':
                assert bottom < -.1 and top > 2.25, 'Southern guard does not rise from the deck'
            else:
                # Native side-walk at X195 crossed 2.8 and stopped at 3.7. Check
                # world-vertical height, including the slope, on both approaches.
                for probe_x in (171, 195, 235, 299):
                    rise = upper_surface(part, probe_x) - upper_surface(deck, probe_x)
                    assert rise >= 3.80, 'Southern guard is below the tested stopping height'
                    assert rise <= 3.85 and 5.4 - rise >= 1.55, 'Southern guard reduces beam head clearance'
                assert bottom < previous_top, 'Southern copper cap floats above the guard'
            previous_top = top
            along = (x - dx) * cosine + (y - dy) * sine
            assert abs(along) + abs(length - deck['size'][2])/2 < .5, 'Southern guard leaves an unprotected end'
            left, right, near, far = footprint(part)
            assert left < 171 and right > 299 and near < z < far, 'Pitched guard footprint misses its span'


finish_by_id = {p['id']: p for p in doc['parts']}
def assert_bench_contact(back, slat):
    for axis in range(3):
        inset = (back['size'][axis] + slat['size'][axis])/2 - abs(back['position'][axis] - slat['position'][axis])
        assert inset > .01, f"{back['id']} detached from rear slat"

for i in range(4):
    back = finish_by_id[f'CoastBenchBack{i}']
    slat = finish_by_id[f'CoastBenchSlat{i}_1.3']
    assert_bench_contact(back, slat)
    if '--negative-controls' in sys.argv:
        x, _, z = back['position']
        try:
            assert_bench_contact({**back, 'position': [x, 4, z], 'size': [15, 2, .6]}, slat)
        except AssertionError as exc:
            assert 'detached' in str(exc)
        else:
            raise AssertionError('Floating bench back accepted')
assert_south_guard(finish_by_id)
if '--negative-controls' in sys.argv:
    body = finish_by_id['EastBridge1Side-1Stringer']
    cap = finish_by_id['EastBridge1Side-1CapRail']
    x, y, z = body['position']
    for part, edit, reason in [
        (body, {'collidable': False}, 'must be visible solid'),
        (body, {'position': [x, y, z - 3]}, 'side gap'),
        (body, {'size': [*body['size'][:2], 100]}, 'unprotected end'),
        (cap, {'position': [235, 24 + 2.55, 25.25]}, 'below the tested stopping height'),
        (cap, {'position': [235, 24 + 4.1, 25.25]}, 'reduces beam head clearance'),
    ]:
        try:
            assert_south_guard({**finish_by_id, part['id']: {**part, **edit}})
        except AssertionError as exc:
            assert reason in str(exc), exc
        else:
            raise AssertionError('Southern guard mutation accepted: ' + reason)


def lower_edge(part):
    width, height, _ = part['size']
    roll = math.radians(part['rotation'][2])
    vertical_extent = (abs(math.sin(roll))*width + abs(math.cos(roll))*height)/2
    return part['position'][1] - vertical_extent

def assert_arch_foot(stone, capital):
    yaw, roll = map(math.radians, stone['rotation'][1:])
    width, height, depth = stone['size']
    # At the lowest transverse edge of the stone, confirm both sufficient
    # vertical embedment and contact inside the capital's actual footprint.
    lowest_across = -math.copysign(width/2, math.sin(roll))*math.cos(roll) + height/2*math.sin(roll)
    dx = stone['position'][0] - capital['position'][0]
    dz = stone['position'][2] - capital['position'][2]
    across = dx*math.cos(yaw) - dz*math.sin(yaw) + lowest_across
    radial = dx*math.sin(yaw) + dz*math.cos(yaw)
    relative_yaw = math.radians(capital['rotation'][1]) - yaw
    cap_width, cap_height, cap_depth = capital['size']
    across_limit = (abs(math.cos(relative_yaw))*cap_width + abs(math.sin(relative_yaw))*cap_depth)/2
    radial_limit = (abs(math.sin(relative_yaw))*cap_width + abs(math.cos(relative_yaw))*cap_depth)/2
    radial_overlap = min(radial+depth/2,radial_limit) - max(radial-depth/2,-radial_limit)
    cap_top = capital['position'][1] + cap_height/2
    assert cap_top - lower_edge(stone) >= .18 and abs(across) <= across_limit-.4 and radial_overlap >= 1, \
        f"{stone['id']} lacks a seated arch foot on {capital['id']}"

def assert_west_contact(part, neighbor):
    left, right, near, far = footprint(part)
    other_left, other_right, other_near, other_far = footprint(neighbor)
    height = part['size'][1]
    other_height = neighbor['size'][1]
    y, other_y = part['position'][1], neighbor['position'][1]
    assert min(right,other_right)-max(left,other_left) > .025 and min(far,other_far)-max(near,other_near) > .025 \
        and min(y+height/2,other_y+other_height/2)-max(y-height/2,other_y-other_height/2) > .025, \
        f"{part['id']} loses contact at {neighbor['id']}"
    assert min(abs(left-other_left),abs(right-other_right)) > .035, \
        f"{part['id']} shares a facade plane with {neighbor['id']}"

def assert_stadium_arches(parts):
    expected_sides = {0, 4, 5, 6, 7}
    crowns = {side: [] for side in expected_sides}
    entry = []
    for part in parts.values():
        if match := re.fullmatch(r'StadiumCrown(\d)Stone\d', part['id']):
            side = int(match[1])
            assert side in expected_sides, 'Gallery crown over the raised garden approach'
            crowns[side].append(part)
        if part['id'].startswith('StadiumEntryArchStone'):
            entry.append(part)
    assert len(entry) == 9 and all(len(stones) == 7 for stones in crowns.values()), 'Incomplete coliseum arch'
    for side, stones in crowns.items():
        stones.sort(key=lambda part: part['id'])
        for index, foot in enumerate((stones[0], stones[-1])):
            assert_arch_foot(foot, parts[f'StadiumButtress{side}_{index}Cornice'])
    entry.sort(key=lambda part: part['id'])
    for foot, side in zip((entry[0], entry[-1]), (1,-1)):
        assert_arch_foot(foot, parts[f'StadiumEntry{side}Seat'])
    for side, stones in crowns.items():
        yaw = math.radians(side*45)
        top_tier = next(part for part in base['parts'] if part['id'] == f'ArenaTier4{side}')
        back_edge = (top_tier['position'][0]+330)*math.sin(yaw) + (top_tier['position'][2]-120)*math.cos(yaw)
        back_edge += top_tier['size'][2]/2
        for part in stones:
            x, _, z = part['position']
            assert part['rotation'][:2] == [0, side*45]
            front = (x+330)*math.sin(yaw) + (z-120)*math.cos(yaw) - part['size'][2]/2
            assert front >= back_edge+1.99, 'Gallery crown intrudes into the seat bank'
    gate_head = [parts['StadiumEntryFrieze'], parts['StadiumMarquee'], *entry]
    for stones in [*crowns.values(), entry]:
        assert all(abs(a['size'][2] - b['size'][2]) >= .07 for a, b in zip(stones, stones[1:])), \
            'Adjacent stones share coplanar faces'
    for part in gate_head:
        _, _, near, far = footprint(part)
        if near < 132 and far > 108:
            assert lower_edge(part) >= 24, 'Coliseum entrance loses its head clearance'
    gallery_stones = [stone for stones in crowns.values() for stone in stones]
    west = [part for part in parts.values() if part['id'].startswith('StadiumWest')]
    assert len(west) == 7, 'West loggia and undercroft framing must be complete'
    undercroft = [part for part in west if part['id'].startswith(('StadiumWestSoffit', 'StadiumWestHaunch'))]
    for part in undercroft:
        # Inverted wedges extend down by half their height despite a 180-degree roll.
        assert part['position'][1] - part['size'][1]/2 >= 9.75, 'Undercroft framing intrudes into its walkable opening'
    for part in west:
        if part not in undercroft:
            assert part['position'][1] - part['size'][1]/2 >= 26 and footprint(part)[1] <= -475, \
                'West loggia overhangs the seat walking space'
    soffit = parts['StadiumWestSoffit']
    architrave = parts['StadiumWestArchitrave']
    assert_west_contact(soffit, next(part for part in base['parts'] if part['id'] == 'ArenaTier46'))
    assert_west_contact(architrave, parts['StadiumCrown6Stone3'])
    assert_west_contact(architrave, parts['StadiumWestCornice'])
    for index in range(2):
        assert_west_contact(parts[f'StadiumWestHaunch{index}'], soffit)
        assert_west_contact(parts[f'StadiumWestHaunch{index}'], parts[f'StadiumButtress6_{index}Stem'])
        assert_west_contact(parts[f'StadiumWestSpandrel{index}'], architrave)
    assert all(not part['collidable'] for part in gate_head + gallery_stones + west), \
        'New arch stones may affect collision or combat queries'

stadium_parts = {part['id']: part for part in doc['parts'] if part['id'].startswith('Stadium')}
assert_stadium_arches(stadium_parts)
if '--negative-controls' in sys.argv:
    foot_x, foot_y, foot_z = stadium_parts['StadiumCrown6Stone0']['position']
    for name, edits, error in (
        ('StadiumCrown6Stone3', {'position': [-477, 37.4, 120]}, 'Gallery crown intrudes into the seat bank'),
        ('StadiumEntryFrieze', {'position': [-215, 24, 120]}, 'Coliseum entrance loses its head clearance'),
        ('StadiumCrown0Stone3', {'collidable': True}, 'New arch stones may affect collision or combat queries'),
        ('StadiumCrown0Stone3', {'size': [16, 5.5, 7.9]}, 'Adjacent stones share coplanar faces'),
        ('StadiumWestHaunch0', {'position': [-473.1, 4, 92.1]}, 'Undercroft framing intrudes into its walkable opening'),
        ('StadiumCrown6Stone0', {'position': [foot_x, foot_y+.7, foot_z]}, 'lacks a seated arch foot'),
        ('StadiumWestSoffit', {'position': [-477, 11.87, 120]}, 'StadiumWestSoffit loses contact at ArenaTier46'),
        ('StadiumCrown7Stone3', None, 'Incomplete coliseum arch'),
    ):
        mutated = dict(stadium_parts)
        if edits is None:
            del mutated[name]
        else:
            mutated[name] = {**mutated[name], **edits}
        try:
            assert_stadium_arches(mutated)
        except AssertionError as exc:
            assert error in str(exc), exc
            print('PASS negative control:', error)
        else:
            raise AssertionError('Mutation accepted: '+error)

def assert_planted(planter_parts):
    for index in range(4):
        soil = planter_parts[f'NorthCourtSoil{index}']
        soil_top = soil['position'][1] + soil['size'][1] / 2
        for suffix in 'AB':
            shrub = planter_parts[f'NorthCourtShrub{index}{suffix}']
            x, y, z = shrub['position']
            sx, sy, sz = shrub['size']
            assert shrub['shape'] == 'Ball' and not shrub['collidable']
            assert y - sy/2 <= soil_top - .3 < y, (shrub['id'], 'Foliage lacks soil contact depth')
            # Bound the ellipsoid's cut at soil height, inside the planter bed.
            section = math.sqrt(1 - ((y - soil_top) / (sy / 2)) ** 2)
            assert (abs(x-soil['position'][0]) + sx/2*section < soil['size'][0]/2
                    and abs(z-soil['position'][2]) + sz/2*section < soil['size'][2]/2), 'Foliage base leaves the soil bed'

planter_parts = {part['id']: part for part in doc['parts'] if part['id'].startswith('NorthCourt')}
assert_planted(planter_parts)
if '--negative-controls' in sys.argv:
    name = 'NorthCourtShrub2A'
    shrub = planter_parts[name]
    x, y, z = shrub['position']
    for position, error in (([x, y+1, z], 'Foliage lacks soil contact depth'),
                            ([x-4, y, z], 'Foliage base leaves the soil bed')):
        try:
            assert_planted({**planter_parts, name: {**shrub, 'position': position}})
        except AssertionError as exc:
            assert error in str(exc), exc
            print('PASS negative control:', error)
        else:
            raise AssertionError('Mutation accepted: '+error)

def assert_garden_structures(parts):
    beds = [name.removesuffix('Soil') for name in parts if name.endswith('Soil')]
    assert len(beds)==6
    for bed in beds:
        soil, trunk = parts[bed+'Soil'], parts[bed+'Trunk1']
        side, crown, shrub = (parts[bed+f'Cypress{i}'] for i in range(3))
        soil_top = soil['position'][1] + soil['size'][0]/2
        for foliage in (side, crown, shrub):
            assert foliage['shape']=='Ball' and not foliage['collidable']
        assert shrub['position'][1] - min(shrub['size'])/2 < soil_top-.25, 'Pocket shrub floats above soil'
        assert trunk['position'][1] - trunk['size'][1]/2 < soil_top, 'Pocket trunk floats above soil'
        assert crown['position'][::2]==trunk['position'][::2] and (
            crown['position'][1] - min(crown['size'])/2 < trunk['position'][1] + trunk['size'][1]/2
        ), 'Pocket crown is disconnected from its trunk'
        assert math.dist(side['position'], crown['position']) < (min(side['size']) + min(crown['size']))/2-.25, 'Pocket canopy lobe is detached'
        for part in (side, crown, shrub, trunk):
            assert math.dist(part['position'][::2], soil['position'][::2])+max(part['size'][::2])/2 < soil['size'][1]/2, 'Pocket foliage exceeds the bed footprint'

garden_parts = {part['id']: part for part in doc['parts'] if part['id'].startswith('LandmarkPlazaGarden')}
assert_garden_structures(garden_parts)
if '--negative-controls' in sys.argv:
    for suffix, offset, error in (
        ('Cypress2', (0, 2, 0), 'Pocket shrub floats above soil'),
        ('Cypress0', (-6, 0, 0), 'Pocket canopy lobe is detached'),
    ):
        name = 'LandmarkPlazaGarden-388_-326'+suffix
        part = garden_parts[name]
        lifted = [value+shift for value, shift in zip(part['position'], offset)]
        try:
            assert_garden_structures({**garden_parts, name: {**part, 'position': lifted}})
        except AssertionError as exc:
            assert error in str(exc), exc
            print('PASS negative control:', error)
        else:
            raise AssertionError('Mutation accepted: '+error)
directory = {part['id']: part for part in doc['parts'] if part['id'].startswith(('NorthAcademyMarquee', 'NorthRookieDirection'))}
rookie = directory['NorthRookieDirection']
plaza = directory['NorthAcademyMarquee']
assert rookie['position'][1] - rookie['size'][1] / 2 > plaza['position'][1] + plaza['size'][1] / 2
assert rookie['size'][0] > plaza['size'][0] and rookie['size'][1] > plaza['size'][1]
for suffix in 'LR':
    post = directory['NorthAcademyMarqueePost' + suffix]
    assert post['position'][1] - post['size'][1] / 2 == 31.8
    assert post['position'][1] + post['size'][1] / 2 > rookie['position'][1] - rookie['size'][1] / 2
trail=[part for part in doc['parts'] if part['id'].startswith('NorthRookiePath')]
stones = [part for part in trail if 'Stone' in part['id']]
def garden_path_clearance(bed, stone):
    x, _, z = bed['position']
    cx, _, cz = stone['position']
    width, _, length = stone['size']
    yaw = math.radians(stone['rotation'][1])
    u = (x-cx)*math.cos(yaw) - (z-cz)*math.sin(yaw)
    v = (x-cx)*math.sin(yaw) + (z-cz)*math.cos(yaw)
    return math.hypot(max(0, abs(u)-width/2), max(0, abs(v)-length/2)) - bed['size'][1]/2

for bed_name, bed in garden_parts.items():
    if bed_name.endswith('Stone'):
        assert all(garden_path_clearance(bed, stone)>2 for stone in stones), (bed_name, 'Garden bed covers the training route')
if '--negative-controls' in sys.argv:
    old_bed = {**garden_parts['LandmarkPlazaGarden-388_-326Stone'], 'position': [-388, 32.68, -326]}
    assert any(garden_path_clearance(old_bed, stone)<0 for stone in stones), 'Baseline bed no longer reproduces the route overlap'
    print('PASS negative control: Garden bed covers the training route')
last = max(stones, key=lambda part: int(part['id'].removeprefix('NorthRookiePathStone')))
layout = (R/'src/ReplicatedStorage/Shared/CompactLayout.luau').read_text()
home_x, home_z = map(int, re.search(r'TrainingHomes=\{\{x=(-?\d+),y=-?\d+,z=(-?\d+)\}', layout).groups())
rules = (R/'src/ReplicatedStorage/Shared/TrainingRules.luau').read_text()
radius = int(re.search(r'local Training=\{Radius=(\d+)', rules).group(1))
x, _, z = last['position']
yaw = math.radians(last['rotation'][1])
half_length = last['size'][2] / 2
tip_x, tip_z = x + math.sin(yaw) * half_length, z + math.cos(yaw) * half_length
assert math.hypot(tip_x-home_x, tip_z-home_z) <= radius-10, 'Rookie trail ends before a usable position inside the sparring pad'
assert len(trail)==20 and all(not part['collidable'] and part['size'][1]<=.05 for part in trail)
tier_marks = [part for part in doc['parts'] if part['id'].startswith('NorthTrainingInlay')]
assert len(tier_marks)==9, 'Missing the three training pad inlay sets'
homes = [(int(x),int(z)) for x,z in re.findall(r'\{x=(-?\d+),y=32,z=(-?\d+)\}', layout.split('TrainingHomes=', 1)[1].splitlines()[0])]
assert len(homes)==3
for (x,z),tier in zip(homes,('Rookie','Brawler','Elite')):
    marks = [part for part in tier_marks if part['id'].startswith('NorthTrainingInlay'+tier)]
    assert len(marks)==3 and all(not part['collidable'] for part in marks)
    plate = next(part for part in marks if part['id']=='NorthTrainingInlay'+tier)
    assert plate['rotation']==[0,-90,0] and plate['size'][2]>plate['size'][0], 'Inlay text must read from the south'
    assert plate['position'][0]-x==10.5, 'Training name is back under the centerline avatar'
    for mark in marks:
        left,right,near,far=footprint(mark)
        assert max(math.hypot(px-x,pz-z) for px in (left,right) for pz in (near,far))<radius
        assert far < z-18 and mark['position'][1]-mark['size'][1]/2 >= 32.26-1e-6
        assert mark['position'][1]+mark['size'][1]/2 <= 32.32
previous = next(part for part in stones if part['id']=='NorthRookiePathStone2')
previous_yaw = math.radians(previous['rotation'][1])
previous_north = previous['position'][2] - (
    abs(math.sin(previous_yaw)) * previous['size'][0] + abs(math.cos(previous_yaw)) * previous['size'][2]
) / 2
final_south = z + half_length
assert final_south < previous_north, 'Rookie trail stones overlap at the final seam'
for part in (p for p in trail if 'Stone' in p['id']):
    x,_,z=part['position']
    width,_,length=part['size']
    yaw=math.radians(part['rotation'][1])
    # Cover the entire rotated ribbon with overlapping conservative bounds.
    margin=width/2+length/48
    for i in range(25):
        along=(i/24-.5)*length
        cx,cz=x+math.sin(yaw)*along,z+math.cos(yaw)*along
        assert_clear(part['id'],cx-margin,cx+margin,cz-margin,cz+margin)

roles=set(re.findall(r'\{role="([^"]+)",name=',(S/'CompactCity.luau').read_text()))
workers=(S/'World.luau').read_text().split('local function workerFinish',1)[1].split('local function trainerOutfit',1)[0]
assert len(roles)==7 and all(role+'={{' in workers for role in roles),'Missing Map 10 authored worker role'
assert 'not job.supporting' in (S/'World.luau').read_text()
subprocess.run([sys.executable,str(R/'tools/build_map10_finish.py'),'--check'],check=True)
city_dispatch=(S/'City.luau').read_text().split('function City.Build(',1)[1].split(' rng=',1)[0]
script='''
local vector={}
local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},vector)end}
vector.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
vector.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
vector.__mul=function(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
vector.__index=function(a,key)
 if key=='Magnitude' then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
 if key=='Unit' then return a*(1/a.Magnitude) end
 return vector[key]
end
Vector3.zero=Vector3.new(0,0,0)
Vector3.yAxis=Vector3.new(0,1,0)
local Color3={fromRGB=function(r,g,b)return {R=r,G=g,B=b}end}
local Data=(function()
'''+(S/'Map10FinishGeometry.luau').read_text()+'''
end)()
local BossCatalog=(function()
'''+(R/'src/ReplicatedStorage/Shared/BossCatalog.luau').read_text().split('local Layout=',1)[0]+'''
return Catalog
end)()
local script={Parent={Map10FinishGeometry='data'}}
local game={GetService=function(_,name)assert(name=='ReplicatedStorage');return {Shared={BossCatalog='boss'}}end}
local function require(k)assert(k=='data' or k=='boss');return k=='data' and Data or BossCatalog end
local mt={__mul=function(a)return a end}
local function frame(...)return setmetatable({...},mt)end
local CFrame={new=frame,Angles=frame,fromMatrix=frame}
local ColorSequence={new=frame}
local NumberSequence={new=frame}
local function dimension(...)return {...}end
local Vector2={new=function(x,y)return {X=x,Y=y} end}
local UDim2={fromScale=dimension,fromOffset=dimension};local UDim={new=dimension}
local enum=setmetatable({},{__index=function(_,key)return key end})
local Enum=setmetatable({},{__index=function()return enum end})
local nodes={}
local function getChildren(self)
 local children={}
 for _,node in ipairs(nodes) do if node.Parent==self then table.insert(children,node) end end
 return children
end
local function findFirstChild(self,name)
 for _,node in ipairs(getChildren(self)) do if node.Name==name then return node end end
end
local Instance={new=function(class)
 local o={ClassName=class,GetChildren=getChildren,FindFirstChild=findFirstChild}
 if class=="Part" then o.CFrame=frame() end
 function o:IsA(k)return k==self.ClassName or k=='BasePart' and self.ClassName=='Part'end
 function o:SetAttribute(k,v)self[k]=v end
 table.insert(nodes,o)
 return o
end}
local Finish=(function()
'''+(S/'Map10Finish.luau').read_text()+'''
end)()
local fixed=Instance.new('Part');fixed.Name='IslandCore0';fixed.CanCollide=true
fixed.CanQuery=true;fixed.Material='SmoothPlastic';fixed.Position=Vector3.new(2,4,8)
local islandPhysics={Friction=.3,Elasticity=.5}
fixed.CurrentPhysicalProperties=islandPhysics
local deck=Instance.new('Part');deck.Name='DockMain';deck.CanCollide=true;deck.CanQuery=true
deck.Material='SmoothPlastic'
local deckPhysics={Friction=.5,Elasticity=.2}
deck.CustomPhysicalProperties=deckPhysics
deck.CurrentPhysicalProperties={Friction=.7,Elasticity=.1}
local unaffected=Instance.new('Part');unaffected.Name='Other'
local paving=Instance.new('Part');paving.Name='CoastalWalk';paving.CanCollide=false;paving.CanQuery=false;paving.Material='SmoothPlastic'
local world={GetChildren=getChildren,FindFirstChild=findFirstChild}
fixed.Parent=world;deck.Parent=world;unaffected.Parent=world;paving.Parent=world
local folder=Finish.Build(world)
assert(folder.Parent==world and folder.Name=='Map10Finishing')
assert(fixed.Material=='Sandstone' and deck.Material=='WoodPlanks','Solid terrain skipped its authored surface grade')
assert(fixed.CustomPhysicalProperties==islandPhysics and deck.CustomPhysicalProperties==deckPhysics,
 'Surface grade changed effective collision physics')
assert(fixed.CanCollide and fixed.CanQuery and fixed.Position.Y==4 and deck.CanCollide and deck.CanQuery,
 'Base collision or position changed')
assert(unaffected.Color==nil and unaffected.Material==nil,'Non-map part changed')
assert(paving.Material=='Concrete' and not paving.CanCollide and not paving.CanQuery
 and paving.Color.R==212 and paving.Color.G==207 and paving.Color.B==189,'Coast paving lost its finish or affects physics')
local expected={}
for _,row in ipairs(Data) do expected[row[1]]=row[8]==true end
local count,labels,solids=0,0,0
local deckFaces,pavingAccents=0,0
local expectedInlays={NorthTrainingInlayRookie='ROOKIE',NorthTrainingInlayBrawler='BRAWLER',NorthTrainingInlayElite='ELITE'}
local inlays=0
for _,p in ipairs(nodes)do
 if (p.ClassName=='Part' or p.ClassName=='WedgePart') and p.Parent and (p.Parent.Parent==folder or p.Parent.Name=='OverworldSkyline') then
  assert(expected[p.Name]~=nil and p.CanCollide==expected[p.Name] and p.CanQuery==expected[p.Name],
    'Unexpected movement/query flags for '..p.Name)
  assert(not p.CanTouch and p.Anchored,'Finish must remain anchored without touch events')
  if p.CanCollide then solids+=1 end
  assert(p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0 and p.Material~=nil and (p.ClassName=='WedgePart' or p.Shape~=nil),'Invalid decoration')
  if p.Material=='Neon' then assert(p.CastShadow==false,'Emissive accent casts shadow') end
  if p.Name:match('^CoastDeckSurface') then
   assert(p.Material=='WoodPlanks' and not p.CanCollide and not p.CanQuery and not p.CastShadow,
    'Pier finish must remain visual-only timber')
   local position=p.CFrame[1]
   assert(math.abs(position.Y-p.Size.Y/2-.1)<.00001,'Pier finish leaves the support surface')
   if p.Name=='CoastDeckSurfaceDockMain' then
    assert(position.Z-p.Size.Z/2==438 and position.Z+p.Size.Z/2==594,'Main deck overlaps paving or leaves a gap')
   end
   deckFaces+=1
  elseif p.Name:match('^CoastPaving') then
   assert(not p.CanCollide and not p.CanQuery and not p.CastShadow,'Paving accents must remain visual-only')
   pavingAccents+=1
  end
  count+=1
 elseif p.ClassName=='SurfaceGui' then
  assert(p.AlwaysOnTop==false and p.Parent,'Labels should not reveal through walls')
  if expectedInlays[p.Parent.Name] then
   assert(p.Face==Enum.NormalId.Top,'Training inlay label is not on the top face')
   inlays+=1
  end
  labels+=1
 elseif p.ClassName=='TextLabel' and expectedInlays[p.Parent.Parent.Name] then
  assert(p.Text==expectedInlays[p.Parent.Parent.Name],'Training inlay does not name its pad')
 end
end
assert(count==#Data and count>600 and count<=1100,'Total finishing props outside budget')
assert(deckFaces==5 and pavingAccents==25,'Missing promenade or pier finish')
assert(labels==9 and inlays==3,'Expected three training inlays alongside six world signs')
local entranceSigns={}
for _,n in ipairs(nodes) do
 if n.ClassName=='TextLabel' then
  local prop=n.Parent.Parent.Name
  if prop=='NorthMusicMarquee' or prop=='StadiumMarquee' then
   entranceSigns[prop]=entranceSigns[prop] or {}
   entranceSigns[prop][n.Name or 'LandmarkTitle']=n
  end
 end
end
local function verifyEntrance(prop,title,detail)
 local sign=entranceSigns[prop]
 assert(sign and sign.LandmarkTitle.Text==title,'City marquee disagrees with its map pin')
 assert(sign.EncounterDetail and sign.EncounterDetail.Text==detail,'Arena marquee omits boss and level: '..prop)
 assert(sign.LandmarkTitle.Position[2]+sign.LandmarkTitle.Size[2]<=sign.EncounterDetail.Position[2],
  'Arena marquee title overlaps encounter details')
end
verifyEntrance('NorthMusicMarquee','AMPHITHEATRE','TYPHON · LEVEL 40+')
verifyEntrance('StadiumMarquee','COASTAL ARENA','AURELIA · LEVEL 20+')
assert(solids==82,'Expected the authored collision parts')
print('PASS '..count..' actual finishing props, solid grades preserve collision properties, nine occluded world signs')
local Layout=(function()
'''+(R/'src/ReplicatedStorage/Shared/CompactLayout.luau').read_text()+'''
end)()
local CompactCity=(function()
local game={GetService=function()return {Shared={CompactLayout='layout'}}end}
local function require(k)assert(k=='layout');return Layout end
'''+(S/'CompactCity.luau').read_text()+'''
end)()
local Config={CompactCity=true}
local City={}
function City.Build('''+city_dispatch+'''end
local baseParent,finishedParent={}, {GetChildren=getChildren,FindFirstChild=findFirstChild}
local firstMapNode=#nodes+1
City.Build(baseParent)
local finishedCity=City.Build(finishedParent,true)
Finish.Build(finishedParent)
local skyline=assert(finishedParent:FindFirstChild("OverworldSkyline"),"Missing skyline")
assert(skyline.ClassName=="Model" and skyline.ModelStreamingMode==Enum.ModelStreamingMode.Persistent,"Skyline must persist")
local skylineParts={}
for _,id in {0,1,2,3,6,7,8,9,10,11} do skylineParts["VolcanicRidge"..id]=true end
for _,id in {1,2,3,4,5,7} do
 skylineParts["MusicTier4"..id]=true
 skylineParts["NorthMusicFacade"..id]=true
end
for _,side in {-1,1} do
 for _,feature in {"Foot","Pillar","Flute","Capital","Crown","CrownTrim"} do skylineParts["EastPortal"..feature..side]=true end
 for _,feature in {"Plinth","Stone","Seat"} do skylineParts["StadiumEntry"..side..feature]=true end
end
for i=0,8 do skylineParts["StadiumEntryArchStone"..i]=true end
for i=0,2 do skylineParts["StadiumEntryReed"..i]=true end
for _,label in {"EastShrineMarquee","StadiumEntryFrieze","StadiumMarquee","NorthMusicMarquee","NorthMusicMarqueePostL",
 "NorthMusicMarqueePostR","LandmarkBasalt2Long","LandmarkBasalt8Long","LandmarkBasalt11Long"} do skylineParts[label]=true end
local persistent=skyline:GetChildren()
assert(#persistent==61,"Persistent landmark budget changed")
for _,part in persistent do
 assert(skylineParts[part.Name] and part.Anchored,"Unexpected persistent part: "..part.Name)
 skylineParts[part.Name]=nil
end
assert(next(skylineParts)==nil,"Incomplete persistent hero landmark")
local pool=assert(finishedParent:FindFirstChild("FountainWater"),"Fountain audio anchor moved")
local bowl=assert(finishedParent:FindFirstChild("FountainBowl"))
assert(pool.Material=="Glass" and pool.Transparency==.2 and pool.Reflectance==.12 and not pool.CastShadow
 and not pool.CanCollide and not pool.CanTouch and not pool.CanQuery,"Fountain glass changed the audio anchor or gameplay")
local streams=0
local quadrants={}
for _,arc in bowl:GetChildren() do
 if arc.ClassName~="Beam" then continue end
 streams+=1
 local start,stop=arc.Attachment0,arc.Attachment1
 assert(start.Parent==bowl and stop.Parent==pool,"Detached fountain arc")
 assert(arc.Texture~="" and arc.TextureMode=="Wrap" and arc.TextureSpeed>0,"Fountain current must flow toward the basin")
 local origin,arrival=start.WorldCFrame[1],stop.WorldCFrame[1]
 local axis0,axis1=start.WorldCFrame[2],stop.WorldCFrame[2]
 local from,to=origin-bowl.Position,arrival-pool.Position
 assert(math.abs(from.Y-bowl.Size.X/2)<1e-5 and math.abs(to.Y-pool.Size.X/2)<1e-5
  and math.abs(math.sqrt(from.X^2+from.Z^2)-bowl.Size.Y/2)<.05
  and math.abs(math.sqrt(to.X^2+to.Z^2)-13)<1e-5,"Arc misses the bowl lip or pool surface")
 assert(axis0.Y==0 and axis1.Y<-.9 and axis0.X*to.X+axis0.Z*to.Z>12.9 and arc.CurveSize0>1
  and arc.CurveSize1>4 and arc.Segments==12 and arc.FaceCamera,"Fountain arc tangents or subdivision changed")
 local quadrant=math.sign(to.X)*10+math.sign(to.Z)
 assert(not quadrants[quadrant],"Fountain arcs share an outlet")
 quadrants[quadrant]=true
end
assert(streams==4,"Expected exactly four fountain arcs")
print("PASS 61 existing skyline parts persist without duplicates, and four arcs meet both fountain surfaces")
local standalone,finished={},{}
local pavilionCounts={}
local shelterModel
local shelterParts=0
for index=firstMapNode,#nodes do
 local node=nodes[index]
 local parent=node.Parent
 if parent==skyline and standalone[node.Name] then parent=parent.Parent end
 if parent and parent.Name=='OceanBackdrop' then
  assert(parent.ClassName=='Model' and parent.ModelStreamingMode==Enum.ModelStreamingMode.Persistent,'Water must persist across streaming')
  assert(node.Anchored and not node.CanCollide and not node.CanQuery and not node.CanTouch and not node.CastShadow,'Unexpected ocean part flags')
  parent=parent.Parent
 end
 local pavilion=node.Name and (node.Name:match("^Academy(Pavilion[0-3]).+") or node.Name:match("^North(Pavilion[0-3])"))
 if pavilion and parent~=baseParent then
  assert(parent.Name=="Academy"..pavilion and parent.ClassName=='Model', 'Pavilion streamed separately: '..node.Name)
  assert(parent.ModelStreamingMode==Enum.ModelStreamingMode.Atomic,'Pavilion must be Atomic')
  pavilionCounts[parent]=(pavilionCounts[parent] or 0)+1
  parent=parent.Parent
 end
 if node.Name and (node.Name:match("^DockShelter.+") or node.Name=="CoastDeckSurfaceDockShelterPlatform") and parent~=baseParent then
  assert(parent.Name=="DockShelter" and parent.ClassName=="Model","Dock shelter streamed separately: "..node.Name)
  assert(parent.ModelStreamingMode==Enum.ModelStreamingMode.Atomic,"Dock shelter must be Atomic")
  assert(not shelterModel or shelterModel==parent,"Dock shelter was split across models")
  shelterModel=parent;shelterParts+=1
  parent=parent.Parent
 end
 if parent==baseParent then standalone[node.Name]=node
 elseif parent==finishedParent then finished[node.Name]=node end
end
local pavilionModels=0
for _,count in pairs(pavilionCounts) do assert(count==27,'Pavilion must include eight structural and 19 trim parts');pavilionModels+=1 end
assert(pavilionModels==4,'Expected four independent pavilion models')
assert(shelterParts==10 and shelterModel.Parent==finishedParent,"Dock shelter missing its structure or deck finish")
print('PASS four complete Atomic pavilions, including all 76 trim parts')
local omitted=0
for _,spec in ipairs(Layout.PartSpecs) do
 local id=spec.id
 local speaker=id:match("^Speaker([0-2])(%d%d)$")
 local replaced=id:match("^Crystal%d+$") or id:match("^LavaFissure%d+$") or id:match("^BranchLava%d+$") or speaker
 assert(standalone[id]~=nil,"Base preview lost "..id)
 if replaced then
  assert(not spec.collidable and finished[id]==nil,"Finished Map10 allocated replaced scenery "..id)
  omitted+=1
 else
  local p=assert(finished[id],"Finished Map10 lost "..id)
  assert(p.Position==standalone[id].Position and p.Size==standalone[id].Size and p.CanCollide==standalone[id].CanCollide and p.CanQuery==standalone[id].CanQuery)
 end
end
assert(omitted==26,"Unexpected Map10 replacement count")
local bedCount,flowers,markers=0,0,0
local gardenIds={"Flowerbed228","Flowerbed250","Flowerbed272"}
local bedColors={}
local mar=finishedCity.jobs[1]
assert(mar.name=="Mar Soler" and #mar.stations==3)
local function clearGardenApron(x,z)
 for _,part in pairs(finished) do
  if part.ClassName=="Part" and part.CanCollide
   and part.Position.Y+part.Size.Y/2>32.25 and part.Position.Y-part.Size.Y/2<37.5
   and math.abs(part.Position.X-x)<part.Size.X/2+2 and math.abs(part.Position.Z-z)<part.Size.Z/2+1 then
   error("Garden apron blocked by "..part.Name)
  end
 end
end
for x=-505,-412 do clearGardenApron(x,-126) end
for i=0,2 do
 local soil=assert(finished["Flowers"..i])
 local bed=assert(finished["GardenBed"..i])
 assert(bed.CanCollide and bed.Material==standalone[bed.Name].Material,"Garden collider or surface changed")
 assert(soil.Material=="Ground" and standalone[soil.Name].Material=="SmoothPlastic","Garden still has flat pink slabs")
 local marker=Layout.QuestMarkers[i+1]
 local approach=marker.position
 local station=mar.stations[i+1]
 assert(marker.id==gardenIds[i+1] and marker.bedPosition==bed.Position and approach.X==bed.Position.X
  and approach.Z==bed.Position.Z+bed.Size.Z/2+2 and approach.Y==bed.Position.Y-bed.Size.Y/2+2,
  "Garden prompt is detached from the walk-up side of its bed")
 clearGardenApron(approach.X,approach.Z)
 assert(station.position.X==approach.X+5.5 and station.position.Y==35 and station.position.Z==approach.Z-1
  and station.lookAt.X==bed.Position.X and station.lookAt.Z==bed.Position.Z,"Mar left the open apron or faces away from the bed")
 for _,node in ipairs(nodes) do
  if node.Parent==soil then
   assert(node.Name=="GardenPlantings" and node.ModelStreamingMode==Enum.ModelStreamingMode.Atomic)
   bedCount+=1
   local parts={}
   for _,plant in ipairs(nodes) do
    if plant.Parent==node then
     assert(not plant.CanCollide and not plant.CanQuery and not plant.CanTouch and plant.Anchored,"Garden decor added physical or query surfaces")
     assert(math.abs(plant.Position.X-bed.Position.X)+plant.Size.X/2<=bed.Size.X/2
      and math.abs(plant.Position.Z-bed.Position.Z)+plant.Size.Z/2<=bed.Size.Z/2,"Garden planting hangs outside the bed")
     parts[plant.Name]=plant;flowers+=1
    end
   end
   local color=assert(parts.Petal1_1.Color,"Missing bed petal color")
   local key=tostring(color.R).."/"..tostring(color.G).."/"..tostring(color.B)
   assert(not bedColors[key],"Garden beds share the same dominant flower color")
   bedColors[key]=true
   for j=1,5 do
    local leaves,center=parts["Leaves"..j],parts["Center"..j]
    assert(leaves.Position.Y-leaves.Size.Y/2<=soil.Position.Y+soil.Size.Y/2,"Garden foliage floats above soil")
    for i=1,4 do
     local petal=parts["Petal"..i.."_"..j]
     assert(petal.Position.Y-petal.Size.Y/2<leaves.Position.Y+leaves.Size.Y/2
      and center.Position.Y-center.Size.Y/2<petal.Position.Y+petal.Size.Y/2,"Garden flowers are disconnected")
     assert(math.abs(petal.Position.X-center.Position.X)+math.abs(petal.Position.Z-center.Position.Z)>.45,
      "Garden petal collapsed into center")
    end
   end
  end
 end
end
for _,node in ipairs(nodes) do
 local folder=node.Parent
 if node.QuestAction=="Garden" and folder and folder.Parent==finishedParent then
  assert(node.Transparency==1 and not node.CastShadow,"Garden still shows a gold quest block")
  local original
  for _,other in ipairs(nodes) do
   if other.Name==node.Name and other.Parent and other.Parent.Parent==baseParent then original=other;break end
  end
  assert(original and original.Position==node.Position and not original.Transparency,"Garden prompt moved or altered in base preview")
  local statusCount=0
  for _,status in ipairs(nodes) do
   if status.Parent==node and status.Name=="GardenStatus" then
    statusCount+=1
    assert(status.ClassName=="BillboardGui" and status.Enabled==false and status.MaxDistance==32
     and status.StudsOffsetWorldSpace.Y>3 and status.StudsOffsetWorldSpace.Z<0,"Watering sign blocks the apron or ignores hydration")
    local captionCount=0
    for _,caption in ipairs(nodes) do
     if caption.Parent==status and caption.Name=="Caption" then
      assert(caption.ClassName=="TextLabel" and caption.Text=="","Server supplies per-player garden state")
      captionCount+=1
     end
    end
    assert(captionCount==1)
   end
  end
  assert(statusCount==1,"Garden prompt missing its visible status sign")
  for _,prompt in ipairs(nodes) do
   if prompt.Parent==node and prompt.ClassName=="ProximityPrompt" then
    assert(prompt.ClassName=="ProximityPrompt" and prompt.MaxActivationDistance==10 and prompt.HoldDuration==1.5
     and prompt.ActionText=="Water flowers" and prompt.ObjectText=="Community garden","Garden prompt changed")
    markers+=1
   end
  end
 end
end
assert(bedCount==3 and flowers==102 and markers==3,"Community garden missing foliage, trim or prompt")
print("PASS three garden bed palettes, nonphysical plantings, clear apron, prompt bindings and Mar route")
local cafe=assert(finished.MarketCafe,"Missing market stand")
assert(cafe.ModelStreamingMode=="Atomic","Split market stand")
local pickup,solids,cups=nil,0,0
for _,node in ipairs(nodes) do
 if node.Parent==cafe then
  assert(node.Anchored and not node.CanTouch and node.CanQuery==node.CanCollide,"Unsafe market fixture")
  if node.CanCollide then
   assert(Layout.CafePickup.Z-node.Position.Z-node.Size.Z/2>=3,"Coffee route ends in solid scenery")
   assert(node.Name=="ServiceCounter" or node.Name=="CanopyPost","Unexpected market collision")
   solids+=1
  end
  if node.Name=="Cup" then cups+=1 end
 elseif node.ClassName=="ProximityPrompt" and node.Parent.Name=="CoffeeOrder" and node.Parent.Parent.Parent==finishedParent then
  pickup=node
 end
end
assert(solids==3 and cups==3,"Missing counter, posts or coffee")
assert(pickup and pickup.Parent.Transparency==1 and pickup.Parent.QuestAction=="Pickup" and pickup.Parent.Position==Layout.CafePickup,"Broken coffee anchor")
assert(pickup.ObjectText=="Coffee" and pickup.ActionText=="Pick up" and pickup.UIOffset.Y==104 and pickup.MaxActivationDistance==10 and pickup.HoldDuration==.25,"Coffee prompt conflicts with HUD")
local bottles=0
for _,node in ipairs(nodes) do
 local folder=node.Parent
 if node.QuestAction=="Litter" and folder and folder.Parent==finishedParent then
  local original,visual,prompt
  for _,child in ipairs(nodes) do
   if child.Name==node.Name and child.Parent and child.Parent.Parent==baseParent then original=child end
   if child.Parent==node then
    if child.ClassName=="Model" then visual=child elseif child.ClassName=="ProximityPrompt" then prompt=child end
   end
  end
  assert(original and original.Position==node.Position and not original.Transparency,"Bottle activation moved or base preview changed")
  assert(visual and visual.Name=="BottleVisual" and visual.ModelStreamingMode==Enum.ModelStreamingMode.Atomic
   and node.Transparency==1,"Bottle still has the placeholder block")
  local sections={}
  for _,piece in ipairs(nodes) do
   if piece.Parent==visual then
    assert(piece.Anchored and not piece.CanCollide and not piece.CanQuery and not piece.CanTouch
     and piece.Shape==Enum.PartType.Cylinder,"Bottle art interferes with gameplay")
    sections[piece.Name]=true
   end
  end
  assert(sections.Body and sections.Label and sections.Neck and sections.Cap,"Bottle silhouette is incomplete")
  assert(prompt and prompt.HoldDuration==.25 and prompt.MaxActivationDistance==10
   and prompt.ActionText=="Collect bottle" and not prompt.RequiresLineOfSight,"Bottle prompt behavior changed")
  bottles+=1
 end
end
assert(bottles==6,"Missing beach-cleanup bottles")
print("PASS six bottle props use existing nonphysical markers and collection prompts")
local finishedDrivers=0
for index=firstMapNode,#nodes do
 local node=nodes[index]
 if node.Name and node.Name:match("^NorthAudio[0-2]Driver[0-2]_[0-2]$") then
  assert(node.Parent.Parent.Parent==finishedParent and not node.CanCollide and not node.CanQuery,'Missing decorative finished driver')
  finishedDrivers+=1
 end
end
assert(finishedDrivers==27,"Expected all 27 finished speaker driver layers")
print('PASS 26 replaced props omitted and all 27 finished driver layers retained')
'''
with tempfile.NamedTemporaryFile('w',suffix='.luau',prefix='tmp_map_finish_',dir=R/'tests',delete=False,encoding='utf-8') as f:
    f.write(script)
    path=Path(f.name)
try:
    subprocess.run(['luau', str(path)], cwd=R, check=True)
    if '--negative-controls' in sys.argv:
        for before, after, expected_error in (
            ('skyline.ModelStreamingMode=Enum.ModelStreamingMode.Persistent',
             'skyline.ModelStreamingMode=Enum.ModelStreamingMode.Atomic', 'Skyline must persist'),
            ('for quarter=0,3 do', 'for quarter=0,2 do', 'Expected exactly four fountain arcs'),
            ('flow.Attachment0=start;flow.Attachment1=stop',
             'flow.Attachment0=start;flow.Attachment1=start', 'Detached fountain arc'),
            ('flow.TextureSpeed=2.3', 'flow.TextureSpeed=0', 'Fountain current must flow toward the basin'),
            ('NorthMusicMarquee="typhon"', 'NorthMusicMarquee="aurelia"',
             'Arena marquee omits boss and level: NorthMusicMarquee'),
            ('details,.53,.45', 'details,.4,.45', 'Arena marquee title overlaps encounter details'),
            ('p.Material=material', 'if not p.CanCollide then p.Material=material end',
             'Solid terrain skipped its authored surface grade'),
            ('p.CustomPhysicalProperties=p.CurrentPhysicalProperties', '',
             'Surface grade changed effective collision physics'),
            ('if p.CanCollide and not p.CustomPhysicalProperties then', 'if p.CanCollide then',
             'Surface grade changed effective collision physics'),
            ('{"CoastalWalk","Concrete",Color3.fromRGB(212,207,189)},', '', 'Coast paving lost its finish'),
            ('"CoastDeckSurfaceDockMain",Vector3.new(-220,0.12,516),Vector3.new(32,0.04,156)',
             '"CoastDeckSurfaceDockMain",Vector3.new(-220,0.12,507),Vector3.new(32,0.04,174)',
             'Main deck overlaps paving or leaves a gap'),
            ('mark(p,trainingNames[id],Enum.NormalId.Top)', 'mark(p,trainingNames[id],Enum.NormalId.Front)',
             'Training inlay label is not on the top face'),
            ('NorthTrainingInlayRookie="ROOKIE"', 'NorthTrainingInlayRookie="BRAWLER"',
             'Training inlay does not name its pad'),
            ('model.Name=structure;model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic',
             'model.Name=structure;model.ModelStreamingMode=Enum.ModelStreamingMode.Default', 'Pavilion must be Atomic'),
            ('p.Parent=(structure and structures[structure]) or district',
             'p.Parent=district', 'Pavilion streamed separately: NorthPavilion'),
            (' or (starts(p.Name,"DockShelter") and "DockShelter")',
             '', 'Dock shelter streamed separately: DockShelterPlatform'),
            (' or id=="CoastDeckSurfaceDockShelterPlatform" and "DockShelter"',
             '', 'Dock shelter streamed separately: CoastDeckSurfaceDockShelterPlatform'),
            (' or id:match("^Speaker[0-2]%d%d$")', '', 'Finished Map10 allocated replaced scenery Speaker046'),
            ('marker.Position-V(0,2,6)','marker.Position-V(0,2,0)','Coffee route ends in solid scenery'),
            ('if pickup then marketCafe(parent,p) end','','Missing market stand'),
            ('pr.UIOffset=Vector2.new(0,104)','pr.UIOffset=Vector2.new(0,0)','Coffee prompt conflicts with HUD'),
            ('if bottle then dressBottle(p,index) end', 'if false then dressBottle(p,index) end', 'Bottle still has the placeholder block'),
            ('layer("Leaves",.42', 'layer("Leaves",1.5', 'Garden foliage floats above soil'),
            ('size,V(x+(dx or 0),top+y,z+(dz or 0)),color,false)', 'size,V(x+(dx or 0),top+y,z+(dz or 0)),color,true)', 'Garden decor added physical or query surfaces'),
            ('local petalOffsets={{-1.02,0}', 'local petalOffsets={{0,0}', 'Garden petal collapsed into center'),
            ('p.Transparency=1;p.CastShadow=false\n   placeGardenStatus', 'p.Transparency=0;p.CastShadow=false\n   placeGardenStatus',
             'Garden still shows a gold quest block'),
        ):
            assert script.count(before) == 1, before
            path.write_text(script.replace(before, after), encoding='utf-8')
            mutant = subprocess.run(['luau', str(path)], cwd=R, text=True, capture_output=True)
            assert mutant.returncode and expected_error in mutant.stderr, mutant.stderr
            print('PASS negative control:', expected_error)
finally: path.unlink()
