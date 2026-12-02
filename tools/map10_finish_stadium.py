"""Finishing stonework for the existing Aurelia bowl and east approach."""
import math

def add(box, disk, line):
    limestone=(226,217,198)
    highlight=(241,233,215)
    shadow_stone=(183,171,151)
    seat_edge=(190,177,155)
    dark=(48,47,43)
    bronze=(155,114,65)
    sides=(0,1,3,4,5,6,7)

    def wall_point(center, side, across, up, outward=0):
        yaw=math.radians(side*45)
        sine,cosine=math.sin(yaw),math.cos(yaw)
        return center[0]+across*cosine+outward*sine,up,center[1]-across*sine+outward*cosine

    def arch(name, center, side, half_span, spring, rise, thickness, depth, count):
        points=[(-half_span*math.cos(i*math.pi/count),spring+rise*math.sin(i*math.pi/count))
                for i in range(count+1)]
        angles=[math.atan2(by-ay,bx-ax) for (ax,ay),(bx,by) in zip(points,points[1:])]
        # Extend the feet into their capitals along the existing slope. Inside
        # the span, cut extensions to meet the outward edge of each neighbor.
        foot_embed=.60
        joints=[foot_embed]+[thickness/2*math.tan((a-b)/2)+.035 for a,b in zip(angles,angles[1:])]+[foot_embed]
        for i,((ax,ay),(bx,by),angle) in enumerate(zip(points,points[1:],angles)):
            shift=(joints[i+1]-joints[i])/2
            across,up=(ax+bx)/2+math.cos(angle)*shift,(ay+by)/2+math.sin(angle)*shift
            color=shadow_stone if i in (0,count-1) else highlight if i==count//2 else limestone
            # Slightly recessed alternating facings avoid coplanar overlaps.
            facing_depth=depth if i==count//2 else depth-.1-(i%2)*.12
            box(f'{name}Stone{i}',wall_point(center,side,across,up),
                (math.hypot(bx-ax,by-ay)+joints[i]+joints[i+1],thickness,facing_depth),color,
                (0,side*45,math.degrees(angle)),'Limestone')

    # The original seat caps retain their exact profile. Pale edging replaces the thin teal bands.
    for seat in range(5):
        r=112+seat*7
        for side in sides:
            width=2*r*math.tan(math.pi/8)-5
            box(f'StadiumTier{seat}_{side}Coping',wall_point((-330,120),side,0,seat*3+3.16+side*.007,r),
                (width,.24,7.2),highlight if seat==4 else seat_edge,(0,side*45,0),'Concrete')

    # The open crowns sit behind the walkable seat backs. Leave out the two
    # approach-side spans where the raised garden reaches the buttresses.
    rises={0:18,4:23,5:18,6:21,7:18}
    for side in sides:
        cx,_,cz=wall_point((-330,120),side,0,0,146)
        center=(cx,cz)
        for i,k in enumerate((-32,32)):
            name=f'StadiumButtress{side}_{i}'
            box(name+'Base',wall_point(center,side,k,.75),(10,1.5,13),shadow_stone,(0,side*45,0),'Concrete')
            box(name+'Stem',wall_point(center,side,k,7.4),(7,13,9),limestone,(0,side*45,0),'Sandstone')
            box(name+'Cornice',wall_point(center,side,k,14.55),(10,1.45,12),highlight,(0,side*45,0),'Concrete')
        if side not in rises:
            continue
        x,_,z=wall_point(center,side,0,0,4)
        crown_center=(x,z)
        arch(f'StadiumCrown{side}',crown_center,side,32,16.4,rises[side],5.5,8,7)
        if side==6:
            # The principal stand carries an entablature. The two recessed
            # spandrels fill its shoulders and leave the arch itself open.
            for i,k in enumerate((-1,1)):
                box(f'StadiumWestSpandrel{i}',(-480,32.9,120+k*19.5),
                    (5.4,13.4,25),shadow_stone,(0,180 if k<0 else 0,180),'Limestone','Wedge')
            box('StadiumWestArchitrave',(-480,39.95,120),(7.1,1.08,65),limestone,material='Limestone')
            box('StadiumWestCornice',(-480,41.12,120),(9.1,1.48,67),highlight,material='Limestone')
            # Existing access below the bank stays open. The soffit projects
            # only at the lip and the haunches spring from the real piers.
            box('StadiumWestSoffit',(-473,11.87,120),(2.18,.7,57.2),shadow_stone,material='Limestone')
            for i,k in enumerate((-1,1)):
                box(f'StadiumWestHaunch{i}',(-473.1,11.07,120+k*27.9),
                    (2.52,2.48,7.2),limestone,(0,180 if k<0 else 0,180),'Limestone','Wedge')
        if side==4:
            for index,reed in enumerate((-3.0,0,3.0)):
                box(f'StadiumCrownReed{index}',wall_point(crown_center,side,reed,38.6,-4.06),
                    (1.2,4 if index==1 else 3,.22),bronze,(0,side*45,0),'Metal')

    # The east arch is a through-gate over the original approach, with the sign set into its head.
    entry=(-215,120)
    for side in (-1,1):
        x,z=entry[0],entry[1]+side*34
        name=f'StadiumEntry{side}'
        box(name+'Plinth',(x,.65,z),(12,1.3,12),dark,material='Slate')
        box(name+'Stone',(x,10,z),(9,19,8),limestone,material='Sandstone')
        box(name+'Seat',(x,19.9,z),(12,1.3,12),highlight,material='Concrete')
    arch('StadiumEntryArch',entry,2,34,21.75,18,6.5,10,9)
    box('StadiumEntryFrieze',(-215,27,120),(8.2,3.4,64),shadow_stone,material='Limestone')
    box('StadiumMarquee',(-210.72,27,120),(34,3.05,.30),dark,(0,-90,0),'Metal')
    for index,reed in enumerate((-3.2,0,3.2)):
        box(f'StadiumEntryReed{index}',(-209.91,39.4,120+reed),(.24,5 if index==1 else 3.65,1.22),
            bronze,material='Metal')
