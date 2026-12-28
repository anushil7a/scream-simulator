"""Original boss silhouettes, Blender-authored and exported as upload-free runtime geometry.
Run blender --background --python tools/bosses/fidelity.py. Roblox units, Y up, facing -Z.
No external meshes/textures; source reference images stay in the user's vault.
"""
import bpy,bmesh,math,json
from pathlib import Path
from mathutils import Vector,Matrix
from mathutils.geometry import tessellate_polygon
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'build/boss-fidelity';OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
C={'gold':(183,137,61),'edge':(233,191,102),'teal':(24,76,80),'cyan':(66,237,232),'dark':(26,32,39),'stone':(110,116,113),'lightstone':(157,159,141),'amber':(255,172,40),'iron':(65,70,79),'orange':(227,101,26),'silver':(147,179,184),'blue':(37,175,255),'purple':(89,40,137),'navy':(29,25,59),'ivory':(208,213,223),'coral':(193,96,126),'sea':(30,76,80),'skin':(91,102,156)}
C.update({'garnet':(128,34,74),'coat':(22,64,83),'white':(233,237,232),'beak':(244,185,31),'leather':(83,55,35),'face':(227,169,124),'faceShadow':(66,39,48),'crest':(75,102,179)})
# Conductor cloth and bell enamel must stay distinct under Astral lighting.
C.update({'conductorCoat':(126,85,191),'conductorSleeve':(88,98,184),'conductorVest':(105,66,155),
          'conductorBell':(141,72,200),'conductorBellLip':(238,182,88)})
# Runtime and Blender share a material hierarchy; colors are authored in sRGB.
METAL={'gold','edge','silver','iron','conductorBellLip'}
STONE={'stone','lightstone'}
FABRIC={'purple','navy','coat'}
SATIN={'conductorCoat','conductorSleeve','conductorVest'}
def style(c):
 return {'material':'Metal' if c in METAL else 'Slate' if c in STONE else 'Fabric' if c in FABRIC else 'SmoothPlastic','reflectance':.055 if c in METAL else 0}
M={}
for n,c in C.items():
 m=bpy.data.materials.new(n);m.diffuse_color=tuple((v/255)**2.2 for v in c)+(1,);m.use_nodes=True;q=m.node_tree.nodes.get('Principled BSDF');q.inputs['Base Color'].default_value=m.diffuse_color;q.inputs['Roughness'].default_value=.38 if n in ['gold','edge','silver','conductorBellLip'] else .48 if n in SATIN else .65;q.inputs['Metallic'].default_value=.55 if n in METAL else .1
 if n in ['cyan','amber','blue']:q.inputs['Emission Color'].default_value=m.diffuse_color;q.inputs['Emission Strength'].default_value=.65
 if n in STONE or n in FABRIC:
  noise=m.node_tree.nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=32 if n in STONE else 65;noise.inputs['Detail'].default_value=2
  bump=m.node_tree.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.13;bump.inputs['Distance'].default_value=.035
  m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height']);m.node_tree.links.new(bump.outputs['Normal'],q.inputs['Normal'])
 M[n]=m
A=Matrix(((1,0,0),(0,0,1),(0,1,0))) # reflect Z forward; winding corrected below
all_data={};groups={};entries=[];obs=[]
def finish(o,n,c):o.name=n;o.data.materials.append(M[c]);obs.append(o)
def primitive(n,p,s,c,kind='Block',axis=None):
 p=Vector(p);rot=Matrix.Identity(3)
 if axis:
  x=Vector(axis).normalized();z=x.cross(Vector((0,1,0)))
  if z.length<.01:z=x.cross(Vector((0,0,1)))
  z.normalize();y=z.cross(x);rot=Matrix((x,y,z)).transposed()
 entries.append({'name':n,'kind':kind,'position':list(p),'size':s,'rotation':[v for row in rot for v in row],'color':list(C[c]),'glow':c in ['cyan','amber','blue'],**style(c)})
 if kind=='Ball':bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=6,radius=.5)
 elif kind=='Cylinder':
  bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.5,depth=1);o=bpy.context.object;o.rotation_euler[1]=math.pi/2;bpy.ops.object.transform_apply(location=False,rotation=True,scale=False)
 else:bpy.ops.mesh.primitive_cube_add(size=1)
 o=bpy.context.object
 if kind=='Ball':
  for face in o.data.polygons:face.use_smooth=True
 elif kind=='Cylinder':
  for face in o.data.polygons:face.use_smooth=len(face.vertices)==4
 # The axis conversion reflects the Blender basis. Bake its sign into the
 # mesh and reverse the loops so world vertices stay put and normals face out.
 o.data.transform(Matrix.Diagonal(Vector((-1,1,1,1))))
 o.data.flip_normals()
 o.matrix_world=(A@rot@Matrix.Diagonal(Vector((-s[0],s[1],s[2])))).to_4x4();o.location=A@p
 finish(o,n,c)
def box(n,p,s,c):primitive(n,p,s,c)
def ball(n,p,s,c):primitive(n,p,s,c,'Ball')
def cylinder(n,p,r,l,c,axis=(0,0,1)):primitive(n,p,[l,2*r,2*r],c,'Cylinder',axis)
def rod(n,a,b,r,c):
 a,b=Vector(a),Vector(b);cylinder(n,(a+b)/2,r,(b-a).length,c,b-a)
def mesh(n,vs,faces,c):
 # Triangles exported from the authored continuous surface, not disconnected blobs.
 triangles=[]
 for f in faces:
  poly=[Vector(vs[i]) for i in f]
  for tri in tessellate_polygon([poly]):triangles.append([f[v] if isinstance(v,int) else f[poly.index(v)] for v in tri])
 # Shared vertex pools can contain points belonging to another bevel.
 # Only rendered faces should contribute to the server's contact box.
 used=sorted({index for face in triangles for index in face})
 remap={old:new for new,old in enumerate(used)}
 vs=[vs[index] for index in used]
 triangles=[[remap[index] for index in face] for face in triangles]
 entries.append({'name':n,'kind':'Surface','vertices':vs,'triangles':triangles,'color':list(C[c]),'glow':c in ['cyan','amber','blue'],**style(c)})
 me=bpy.data.meshes.new(n);me.from_pydata([A@Vector(v) for v in vs],[],[tuple(reversed(t)) for t in triangles]);me.update()
 # Ring order varies by authored profile. Fix closed Blender solids only.
 # Preserve the winding of open wedge descriptions and exported Luau data.
 bm=bmesh.new()
 bm.from_mesh(me)
 if all(e.is_manifold for e in bm.edges) and bm.calc_volume(signed=True)<0:
  me.flip_normals()
 bm.free()
 o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o);finish(o,n,c)
def panel(n,points,z,depth,c):
 L=len(points);vs=[(x,y,z-depth/2) for x,y in points];mesh(n,vs,[list(range(L))],c)
def profile(n,rings,c):
 # One closed continuous four-sided box-modelled surface with changing silhouette.
 vs=[]
 for x,y,z,w,d in rings:vs += [(x-w,y,z-d),(x+w,y,z-d),(x+w,y,z+d),(x-w,y,z+d)]
 fs=[[3,2,1,0]]
 for k in range(len(rings)-1):
  for j in range(4):a=4*k+j;b=4*k+(j+1)%4;fs.append([a,b,b+4,a+4])
 fs.append([len(vs)-4+i for i in range(4)]);mesh(n,vs,fs,c)
def chamfer_head(n,x,y,z,w,h,d,c):
 # Six-sided carved head volume: beveled front cheeks without adding surface cost.
 vs=[]
 for yy,scale in [(y-h/2,1),(y+h/2,.88)]:
  for xx,zz in [(-.65,-1),(.65,-1),(1,-.3),(1,1),(-1,1),(-1,-.3)]:vs.append((x+xx*w*scale,yy,z+zz*d*scale))
 mesh(n,vs,[list(reversed(range(6))),list(range(6,12))]+[[i,(i+1)%6,(i+1)%6+6,i+6] for i in range(6)],c)
def ring(n,p,r,c,width=.09,N=12):
 x,y,z=p
 for k in range(N):
  a=k*math.tau/N;b=(k+1)*math.tau/N
  rod(n,(x+r*math.cos(a),y+r*math.sin(a),z),(x+r*math.cos(b),y+r*math.sin(b),z),width,c)
def wave(n,x,y,z,w,c='cyan',N=7):
 for k in range(N):box(n,(x+(k-(N-1)/2)*w/N,y,z),(.045,.12+.38*abs(math.sin(k*2.1)),.035),c)
def armor_legs(c,spread=1):
 for side in [-1,1]:
  x=side*spread
  box('Boot',(x,.45,-.3),(1.15,.8,1.6),'dark')
  profile('Greave',[(x,.75,0,.48,.55),(x,2.35,.05,.42,.48),(x,3.05,0,.6,.6)],c)
  ball('Knee',(x,2.8,-.51),(.9,.8,.4),'gold' if c=='teal' else 'iron')
# Fitted costume details. These use the same rest space as the main rig.
# Keep small accents on solid backing and away from the outside of a joint.
def greave_trim(spread,accent):
 for s in (-1,1):
  x=s*spread
  box('BootTrim',(x,.22,-.30),(1.18,.13,1.62),'iron')
  box('BootTrim',(x,.57,-1.105),(.96,.21,.075),accent)
  for side in (-1,1):
   rod('ShinPlate',(x+side*.32,2.30,-.445),(x+side*.11,.92,-.56),.063,accent)
  cylinder('GreaveTrim',(x,2.8,-.70),.23,.085,'dark')
  cylinder('GreaveTrim',(x,2.8,-.755),.13,.045,accent)

def finish_costume(id):
 if id=='metronome':
  greave_trim(1,'edge')
  # Twin winding bows turn the blank case top into a clockwork silhouette.
  cylinder('KeySocket',(0,8.35,0),.34,.16,'teal',(0,1,0))
  rod('WindingKey',(0,8.36,0),(0,8.91,0),.105,'edge')
  for s in (-1,1):
   ring('WindingKey',(s*.36,8.87,0),.34,'gold',.088,10)
   cylinder('ArmInlay',(s*2.12,6.46,-.955),.59,.067,'dark')
   ring('ArmInlay',(s*2.12,6.46,-.99),.625,'edge',.05,10)
   rod('WaistRail',(s*.11,3.07,-.94),(s*1.15,3.32,-.94),.064,'gold')
  cylinder('SpringHousing',(0,3.22,-.95),.24,.15,'edge')
  cylinder('SpringJewel',(0,3.22,-1.055),.14,.065,'cyan')
  # Round timing scale behind the moving hand, tick density increases at noon.
  for k in range(11):
   theta=(k-5)*.193
   u,v=math.sin(theta),math.cos(theta)
   inner=1.14 if k%5 else 1.05
   rod('DialIndex',(u*inner,5.01+v*inner,-.92),(u*1.26,5.01+v*1.26,-.92),.028,'edge')
 elif id=='golem':
  greave_trim(1.05,'iron')
  for s in (-1,1):
   # Copper-traced fractures, driver screws and split stone knuckles.
   rod('SkullFault',(s*.1,7.91,-.49),(s*.31,7.66,-.69),.036,'iron')
   rod('SkullFault',(s*.31,7.66,-.69),(s*.18,7.48,-.715),.031,'iron')
   for j in (-1,0,1):
    x=s*(2.97+j*.26)
    rod('KnuckleTrim',(x,2.63+j*.045,-.943),(x+s*.035,3.09+j*.045,-.943),.036,'stone')
   for j in range(4):
    box('ArmInlay',(s*(1.71+.25*j),5.9,-.887),(.117,.21+.15*((j+1)%4),.041),'orange')
   for y in (7.1,8.15):
    cylinder('EarPilot',(s*1.75,y,-.57),.092,.038,'amber')
   cylinder('ArmInlay',(s*2.715,4.22,-.90),.17,.055,'amber',(s*.16,0,-1))
   for j in range(3):
    box('BootTrim',(s*1.05+.35*(j-1),.61,-1.07),(.29,.53,.31),'stone')
  for j in range(12):
   angle=j*math.tau/12
   cylinder('ChestSubwoofer',(1.262*math.cos(angle),4.95+1.262*math.sin(angle),-1.115),.048,.047,'lightstone')
  cylinder('ChestSubwoofer',(0,4.95,-1.446),.23,.068,'amber')
  box('AmplifierPlate',(0,3.21,-.81),(2.38,.55,.12),'dark')
  for k in range(-4,5):
   box('HeatVent',(k*.23,3.21,-.91),(.13,.315-.03*abs(k),.085),'gold' if not k else 'iron')
 elif id=='ignis':
  greave_trim(.73,'silver')
  for s in (-1,1):
   # Bellows ribs and bright ceramic fins framing the singer's throat.
   for j in range(3):
    rod('Bellows',(s*.27,4.57-j*.23,-.71),(s*.86,4.78-j*.21,-.56),.066,'silver' if j==0 else 'dark')
    rod('GorgetFin',(s*(.22+.13*j),5.84,-.67),(s*(.55+.19*j),6.42-.09*j,-.47),.063,'edge')
    rod('SkirtLine',skirt(s*(.55+j*.14),3.71,-.63),skirt(s*(.86+j*.18),2.05+.11*j,-.63),.044,'iron')
   for j in range(2):
    cylinder('CuffTrim',(s*(2.04-j*.085),3.98+j*.43,-.23+j*.085),.465,.089,'silver',(s*.15,-.8,-.2))
   rod('MaskRidge',(s*.15,6.66,-.61),(s*.55,7.24,-.57),.058,'edge')
   panel('HelmWing',[(s*.54,7.1),(s*.94,7.73),(s*.68,7.63),(s*.39,7.39)],-.16,.08,'orange')
   rod('TuningForkTine',(-3.3+s*.28,.75,-.9),(-3.24+s*.28,.97,-.89),.135,'cyan')
 elif id=='leviathan':
  # A compass rose on the hat, stitched lapels and a scalloped sash.
  cylinder('CompassBezel',(0,8.42,-.74),.29,.09,'edge')
  cylinder('CompassFace',(0,8.42,-.80),.222,.055,'navy')
  panel('CompassNeedle',[(-.12,8.21),(.085,8.6),(.042,8.35)],-.844,.02,'white')
  for s in (-1,1):
   rod('HatQuill',(s*.87,8.29,.26),(s*2.05,9.14,.26),.042,'edge')
   rod('CaptainBraid',(s*.37,4.38,-.85),(s*1.37,6.21,-.81),.044,'edge')
   cylinder('CuffTrim',(s*2.1,3.8,-.2),.635,.064,'edge',(0,1,0))
   cylinder('CuffTrim',(s*2.1,3.54,-.2),.63,.071,'leather',(0,1,0))
   panel('CaptainSash',[(0,3.49),(s*1.15,3.57),(s*1.35,2.49),(s*.88,2.72),(s*.33,2.36)],-.64,.06,'garnet')
   rod('SashBraid',(s*.34,2.42,-.68),(s*.84,2.77,-.68),.039,'edge')
   for i in range(3):
    cylinder('SashStud',(s*(.24+i*.3),3.21,-.69),.063,.08,'edge')
  cylinder('GreaveTrim',(.72,.45,0),.235,.2,'leather',(0,1,0))
  box('BootTrim',(-.72,.56,-.86),(.85,.16,.16),'edge')
 elif id=='conductor':
  # A two-tone tailcoat and crescent collar. Keep all six moving bells separate.
  for s in (-1,1):
   panel('WingCollar',[(s*.18,6.07),(s*.93,6.64),(s*.78,6.04)],-.29,.1,'conductorCoat')
   rod('CollarBraid',(s*.21,6.14,-.36),(s*.91,6.64,-.36),.048,'edge')
   rod('HalfMask',(s*.06,6.84,-.37),(s*.32,6.9,-.35),.046,'edge')
   rod('CuffTrim',(s*1.4,4.98,-.38),(s*1.71,4.55,-.36),.035,'edge')
   cylinder('CuffTrim',(s*1.57,4.71,-.095),.32,.135,'gold',(-s*.85,1.35,.1))
   mesh('VestTail',[(0,3.79,-.435),(s*.57,3.82,-.435),(s*.43,2.7,-.80)],[(0,1,2)],'conductorCoat')
   rod('VestBraid',(0,3.79,-.457),(s*.43,2.7,-.822),.032,'edge')
   box('BootTrim',(s*.43,.22,-.708),(.53,.072,.052),'edge')
  cylinder('CravatPin',(0,5.94,-.63),.15,.09,'gold')
  cylinder('CravatPin',(0,5.94,-.69),.09,.044,'blue')
  box('Cummerbund',(0,3.91,-.46),(1.24,.22,.12),'navy')
 elif id=='aurelia':
  # A three-string lyre repousse on the breastplate. The same blue enamel
  # alternates with sun rays on the shield and returns in the tabard.
  cylinder('LyreMedal',(0,5.26,-.955),.48,.1,'gold')
  cylinder('LyreMedal',(0,5.26,-1.02),.4,.065,'crest')
  for k in (-1,0,1):box('LyreWire',(k*.105,5.23,-1.068),(.035,.34,.025),'white')
  for s in (-1,1):
   rod('LyreBow',(s*.07,5,-1.07),(s*.26,5.15,-1.066),.037,'edge')
   rod('LyreBow',(s*.26,5.15,-1.066),(s*.28,5.49,-1.06),.046,'edge')
   rod('TabardBraid',(s*.49,4.08,-.822),(s*.35,2.18,-.82),.046,'gold')
   rod('TabardBraid',(s*.35,2.18,-.82),(0,1.76,-.82),.046,'gold')
   panel('TabardFlame',[(s*.03,2.08),(s*.24,2.44),(s*.13,3.49)],-.84,.04,'crest')
   rod('CapePiping',(s*1.12,5.6,.73),(s*1.53,2.65,.73),.07,'edge')
   for i in (0,1):
    cylinder('CuffTrim',(s*(1.82+i*.19),4.78-i*.52,-.14-i*.157),.405,.096,'crest',(s*.21,-.56,-.17))
  for i in range(12):
   a=i*math.tau/12
   def at(u,v):return 2.14+u*math.cos(a)-v*math.sin(a),4.66+u*math.sin(a)+v*math.cos(a)
   panel('ShieldSun',[at(.35,-.11),at(.66 if i%2 else .91,0),at(.35,.11)],-.957,.03,'crest' if i%2 else 'gold')
   cylinder('ShieldRivet',(*at(1.041,0),-.862),.047,.079,'edge')
  cylinder('ShieldJewel',(2.14,4.66,-1.13),.174,.1,'cyan')
  cylinder('BeltEnamel',(0,4.17,-.895),.185,.122,'crest')
 elif id=='typhon':
  greave_trim(1.04,'gold')
  for s in (-1,1):
   # Swept cheek planes, layered crest and a fan of brass ribs.
   panel('TremorCheek',[(s*.14,6.7),(s*.49,6.78),(s*.38,6.28),(s*.14,6.14)],-.70,.08,'gold')
   rod('TremorBrow',(s*.04,6.89,-.745),(s*.52,7.08,-.69),.07,'edge')
   rod('TremorEye',(s*.08,6.805,-.712),(s*.364,6.86,-.712),.042,'amber')
   panel('PlumeWing',[(s*.18,7.21),(s*.8,7.83),(s*.98,8.33),(s*.27,7.95)],.04,.15,'garnet')
   rod('PlumeBraid',(s*.25,7.48,-.055),(s*.85,8.15,-.055),.061,'gold')
   for j in range(3):
    rod('ChestFan',(s*.13,4.85+j*.13,-1.03),(s*(.62+j*.21),5.16+.26*j,-1.02),.059,'edge')
   rod('BeltGuard',(s*.1,3.54,-.84),(s*1.18,3.71,-.77),.115,'gold')
   cylinder('CuffTrim',(s*2.42,4.15,-.37),.516,.16,'edge',(s*.43,-.53,-.34))
   # Clock the lugs in the local plane of the outward-tilted drum.
   normal=Vector((s*.52,.33,-.83)).normalized()
   u=normal.cross(Vector((0,1,0))).normalized()
   v=normal.cross(u)
   face=Vector((s*2.07,6.11,-.47))
   for k in range(10):
    a=k*math.tau/10
    spoke=u*math.cos(a)+v*math.sin(a)
    cylinder('DrumLug',face+spoke*.884-normal*.02,.073,.132,'edge',normal)
    cylinder('DrumLug',face+spoke*.62+normal*.069,.034,.038,'gold',normal)
   cylinder('DrumLug',face+normal*.078,.394,.044,'navy',normal)
   cylinder('DrumLug',face+normal*.127,.295,.081,'edge',normal)
   cylinder('DrumLug',face+normal*.181,.16,.053,'garnet',normal)
  cylinder('ChestReverb',(0,4.81,-1.143),.195,.076,'amber')
  cylinder('BeltClasp',(0,3.57,-.94),.302,.13,'edge')

def regalia(id):
 # A player circles these rigs in combat. Continue the silhouette and the
 # identifying instrument around the shoulders, flanks and rear. Front is -Z.
 if id=='metronome':
  # A narrow enamel clock door follows the taper of the brass case. The
  # winding arbor, split hands and escapement all share the fixed body.
  def door(x,y): return (x,y,.815-(y-3.5)*.15/4.4)
  mesh('EnamelDoor',[door(-1.34,3.68),door(1.34,3.68),door(.49,7.8),door(-.49,7.8)],[(0,1,2,3)],'teal')
  for s in (-1,1):
   rod('DoorRail',door(s*1.34,3.68),door(s*.49,7.8),.046,'edge')
   cylinder('ArmInlay',(s*2.12,6.35,.84),.49,.19,'teal')
   cylinder('ArmInlay',(s*2.12,6.35,.96),.23,.08,'edge')
   cylinder('ArmInlay',(s*2.12,6.35,1.014),.125,.04,'cyan')
   # Brass chimes in descending pairs, visibly suspended below the dial.
   for k in range(2):
    x=s*(.71+.25*k);bottom=3.91+.29*k
    rod('Chime',door(x,4.85),(x,bottom,.88),.07,'gold')
    cylinder('ChimeTip',(x,bottom,.88),.108,.105,'edge',(0,1,0))
   rod('ShinPlate',(s*1.12,.95,.54),(s*1.28,2.69,.58),.07,'gold')
   rod('VisorBrow',(s*.18,7.48,-1.11),(s*.58,7.83,-.88),.08,'edge')
   # Swept brass shoulders bracket the winding key from either side.
   mesh('ArmInlay',[(s*1.96,7.13,.02),(s*3.18,7.71,.22),(s*2.89,6.57,.03)],[(0,1,2)],'teal')
   rod('ArmInlay',(s*1.96,7.13,.02),(s*3.18,7.71,.22),.074,'edge')
  cylinder('TimeBezel',(0,5.58,.83),.966,.22,'edge')
  cylinder('TimeDial',(0,5.58,.954),.86,.065,'ivory')
  for i in range(12):
   a=i*math.tau/12;u,v=math.sin(a),math.cos(a)
   rod('HourMark',(u*.82,5.58+v*.82,1.00),(u*(.59 if not i%3 else .69),5.58+v*(.59 if not i%3 else .69),1.00),.035,'dark')
  for x,y in ((.34,5.91),(-.60,5.87)):rod('TimeHand',(0,5.58,1.05),(x,y,1.05),.063,'teal')
  cylinder('TimePivot',(0,5.58,1.076),.132,.13,'gold')
  cylinder('TimePivot',(0,5.58,1.16),.075,.05,'cyan')
  rod('RearWeight',(0,4.72,.86),(0,4.04,.88),.046,'edge')
  cylinder('RearWeight',(0,4.05,.89),.27,.20,'gold')
  cylinder('RearWeight',(0,4.05,1.01),.155,.07,'cyan')
 elif id=='golem':
  # Angled basalt ribs over a backlit power rack. Heavier, broken surfaces
  # around the wrist contrast with the round resonator discs on the front.
  box('ReactorCase',(0,5.10,.86),(1.68,2.06,.31),'iron')
  box('ReactorSlot',(0,5.10,1.02),(1.42,1.84,.06),'dark')
  for i in range(6):
   y=4.43+i*.265
   box('ReactorLouvre',(0,y,1.07),(1.37,.115,.10),'stone')
   box('ReactorCoil',(0,y+.105,1.06),(1.2-abs(2-i)*.14,.068,.046),'amber' if i in (1,4) else 'orange')
  for s in (-1,1):
   for j in range(3):
    y=5.94-j*.65
    rod('HeatPipe',(s*.84,y,.97),(s*1.31,y-.16,.71),.115,'gold')
    rod('HeatPipe',(s*1.31,y-.16,.71),(s*.99,y-.54,.704),.085,'iron')
    box('ArmInlay',(s*(1.81+.29*j),5.98,.69),(.165,.83-.13*j,.115),'iron')
   rod('PowerSpine',(s*.67,4.13,.85),(s*.48,3.43,.79),.14,'stone')
   for y in (7.1,8.15):
    cylinder('EarVent',(s*1.75,y,.63),.36,.10,'dark')
    cylinder('EarVent',(s*1.75,y,.70),.22,.08,'gold')
    rod('EarVent',(s*1.97,y+.2,.77),(s*1.53,y-.2,.77),.056,'lightstone')
   # Faceted basalt jaw and splitting copper vein.
   mesh('JawGuard',[(s*.28,6.36,-.59),(s*.65,6.57,-.63),(s*.83,7.19,-.31),(s*.7,6.94,-.86)],[(0,1,3),(1,2,3)],'stone')
   rod('JawVein',(s*.45,6.54,-.73),(s*.68,6.84,-.84),.034,'orange')
   rod('ArmInlay',(s*2.20,4.68,.72),(s*2.97,4.4,.72),.092,'dark')
   rod('ArmInlay',(s*2.97,4.4,.72),(s*2.81,3.98,.72),.08,'dark')
   rod('ArmInlay',(s*2.97,4.4,.79),(s*2.81,3.98,.79),.037,'amber')
   rod('ShinPlate',(s*1.05,1,.54),(s*1.05,2.5,.54),.091,'iron')
   mesh('ArmInlay',[(s*2.65,5.67,-.58),(s*3.29,6.71,.12),(s*2.78,7.15,.36),(s*2.60,6.32,.68)],[(0,1,2),(0,2,3)],'lightstone')
 elif id=='ignis':
  # A pleated opera mantle, alternating cold blue satin and warm copper.
  # Folded corners turn into fins, rather than planar cards edge-on.
  cylinder('Firebox',(0,5.18,.69),.72,.25,'orange')
  cylinder('Firebox',(0,5.18,.83),.585,.08,'dark')
  cylinder('Combustion',(0,5.18,.90),.28,.08,'cyan')
  for i in range(8):
   a=i*math.tau/8;b=a+.45
   rod('Vane',(.32*math.cos(a),5.18+.32*math.sin(a),.915),(.58*math.cos(b),5.18+.58*math.sin(b),.895),.064,'edge')
  for s in (-1,1):
   for j in range(3):
    x=.14+.31*j;y=3.18+.24*j
    heel=(s*(x+.22),4.62+j*.32,.65)
    rib=(s*(x+.40),y+.40,.884)
    point=(s*(x+.27+.28*j),y-.66,1.175)
    shell=[(s*x,4.46+j*.32,.56),heel,rib,point,(s*x,y+.08,.91)]
    mesh('FurnaceFin',shell,[(0,1,2),(0,2,4),(4,2,3)],'garnet' if j==0 else 'orange')
    rod('FinRidge',heel,rib,.047,'edge')
    rod('FinRidge',rib,point,.032,'edge')
    rod('ArmInlay',(s*(1.14+.34*j),6.08+(.085*j),.70),(s*(1.39+.34*j),5.74+.085*j,.70),.069,'orange')
   rod('FireboxIntake',(s*.53,5.64,.72),(s*.8,6.04,.6),.10,'silver')
   rod('ShinPlate',(s*.74,1.04,.53),(s*.74,2.44,.54),.081,'orange')
   # Copper swept cheek guard on the existing helmet.
   mesh('CinderCheek',[(s*.3,6.44,-.45),(s*.55,6.70,-.48),(s*.8,7.05,-.30),(s*.48,6.93,-.65)],[(0,1,3),(1,2,3)],'gold')
   rod('CinderCheek',(s*.31,6.51,-.49),(s*.48,6.93,-.65),.046,'orange')
   cylinder('ArmInlay',(s*2.05,4.1,.08),.23,.14,'iron')
   cylinder('ArmInlay',(s*2.05,4.1,.17),.138,.066,'amber')
   mesh('ArmInlay',[(s*2.18,4.64,-.30),(s*2.98,5.16,-.22),(s*2.55,3.74,-.31),(s*2.39,4.30,-.51)],[(0,1,3),(1,2,3),(2,3,0)],'garnet')
   rod('ArmInlay',(s*2.18,4.64,-.30),(s*2.98,5.16,-.22),.061,'orange')
 elif id=='leviathan':
  # White admiralty anchor stitched across a dark seaman's collar. The
  # two rear horn drivers move with the matched mouthpieces.
  cylinder('AnchorRing',(0,5.77,.75),.27,.135,'ivory')
  cylinder('AnchorRing',(0,5.77,.83),.135,.06,'coat')
  rod('AnchorStem',(0,5.61,.781),(0,4.37,.781),.077,'ivory')
  rod('AnchorCross',(-.48,5.35,.781),(.48,5.35,.781),.074,'edge')
  for s in (-1,1):
   rod('AnchorFluke',(0,4.37,.781),(s*.68,4.70,.781),.085,'ivory')
   rod('AnchorFluke',(s*.68,4.70,.781),(s*.77,4.97,.781),.071,'ivory')
   rod('RearBraid',(s*.14,4.1,.724),(s*1.41,6.13,.724),.047,'gold')
   cylinder('SirenBack',(s*2.65,6.95,.584),.32,.09,'coat')
   cylinder('SirenBack',(s*2.65,6.95,.64),.176,.07,'cyan')
 elif id=='conductor':
  # A dark eclipse over a split violet mantle, with the two coat hems
  # tracing orbital paths. Keep the silhouette clear of the roaming bells.
  cylinder('EclipseDisc',(0,5.38,.50),.621,.16,'conductorBellLip')
  cylinder('EclipseDisc',(0,5.38,.602),.542,.069,'blue')
  cylinder('EclipseUmbra',(.082,5.43,.654),.462,.063,'navy')
  for s in (-1,1):
   mesh('WingCollar',[(s*.23,5.76,.375),(s*.775,5.81,.36),(s*.98,6.65,.32),(s*.51,6.21,.61)],[(0,1,3),(1,2,3)],'navy')
   rod('WingCollarEdge',(s*.23,5.76,.51),(s*.98,6.65,.32),.056,'edge')
   # Two nested diamonds inlaid into the existing coat plane.
   seam=[tail(s,x,y,.035) for x,y in [(.72,4.94),(1.10,2.61),(.70,1.75),(.48,3.46)]]
   mesh('NightSilk',seam,[(0,1,3),(1,2,3)],'navy')
   for x,y in [(1.10,2.61),(.48,3.46)]:
    rod('StarSeam',tail(s,x,y,.057),tail(s,.70,1.75,.057),.035,'edge')
   diamond=[tail(s,x,y,.065) for x,y in [(.769,3.67),(.91,3.20),(.757,2.66),(.62,3.23)]]
   mesh('EveningStar',diamond,[(0,1,3),(1,2,3)],'conductorBellLip')
   rod('CrownNeedle',(s*.1,7.18,-.26),(s*.47,7.78,-.06),.047,'edge')
   rod('ArmInlay',(s*.90,5.93,.31),(s*1.28,5.32,.19),.045,'conductorBellLip')
   rod('HalfMask',(s*.37,7.12,-.31),(s*.44,6.74,-.26),.077,'navy')
  for i in range(3):
   cylinder('CravatStud',(0,6.12-i*.27,-.615),.048,.05,'navy')
  # A broken solar crown frames the head, well inside the orbiting bells.
  for s in (-1,1):
   chain=[(s*x,y,z) for x,y,z in [(.39,6.28,.38),(.88,6.74,.32),(.96,7.39,.22),(.69,7.94,.19),(.12,8.26,.18)]]
   for a,b in zip(chain,chain[1:]):rod('Corona',a,b,.058,'conductorBellLip')
   mesh('CoronaRay',[chain[2],(s*1.39,7.65,.27),(s*.84,7.15,.28)],[(0,1,2)],'conductorBellLip')
   mesh('CoronaRay',[chain[3],(s*1.03,8.47,.25),(s*.54,8.03,.20)],[(0,1,2)],'conductorBellLip')
  cylinder('CoronaJewel',(0,8.26,.18),.157,.15,'blue')
 elif id=='aurelia':
  # A deeply inset lyre on the rear armour. The long enamel feather
  # inlays belong to the articulated cape, not the planted cuirass.
  mesh('LyreField',[(-.74,5.56,.705),(.74,5.56,.705),(.49,4.42,.575),(.45,4.12,.604),(0,3.73,.642),(-.45,4.12,.604),(-.49,4.42,.575)],[(0,1,2,6),(6,2,3,5),(5,3,4)],'crest')
  for k in range(-2,3):
   rod('LyreString',(k*.115,4.44+.081*abs(k),.622+.009*abs(k)),(k*.115,5.45,.73),.027,'ivory')
  rod('LyreStrut',(-.45,5.45,.733),(.45,5.45,.733),.066,'edge')
  for s in (-1,1):
   rod('LyreBow',(0,4.39,.61),(s*.392,4.67,.645),.071,'edge')
   rod('LyreBow',(s*.392,4.67,.645),(s*.51,5.54,.739),.071,'edge')
   cylinder('LyreBolt',(s*.51,5.54,.728),.086,.156,'gold')
   rod('LyreFieldBraid',(0,3.73,.665),(s*.45,4.12,.632),.047,'edge')
   # Keep the two cape halves independent of the shield and spear.
   panel('CapePiping',[(s*.865,5.34),(s*1.024,5.34),(s*1.36,2.80),(s*.807,2.407)],.799,.016,'crest')
   for j in range(3):
    x=1.20-j*.054;y=3.038+j*.573
    panel('CapePiping',[(s*(x-.324),y+.181),(s*x,y+.483),(s*(x-.082),y)],.829,.016,'edge' if not j else 'ivory')
   # The cheek ridge rolls into each swept wing above the ears.
   mesh('HelmetWing',[(s*.412,6.94,-.399),(s*.59,7.04,-.15),(s*.85,7.42,.13),(s*.48,7.12,-.05)],[(0,1,3),(1,2,3)],'gold')
   rod('HelmetWingBraid',(s*.47,6.98,-.39),(s*.85,7.42,.13),.044,'edge')
   rod('AnthemEye',(s*.13,6.835,-.657),(s*.265,6.861,-.613),.026,'cyan')
   rod('ArmInlay',(s*1.17,5.58,.621),(s*1.62,5.93,.632),.062,'crest')
   cylinder('ArmInlay',(s*1.42,5.79,.701),.123,.124,'gold')
   for j in range(2):
    x=1.67+.26*j
    plume=[(s*(x-.51),5.84,.18),(s*(x+.04),6.66-.25*j,.10),(s*(x+.06),6.04,.16),(s*(x-.18),5.73,.22)]
    mesh('ArmInlay',plume,[(0,1,2),(0,2,3)],'ivory')
    rod('ArmInlay',plume[0],plume[1],.055,'edge')
  for fork in (-1,0,1):
   x=-2.17+fork*.52
   rod('TridentSpine',(x,7.295,-.663),(x,8.23 if not fork else 7.962,-.663),.047,'ivory')
   cylinder('TridentCollar',(x,7.357,-.559),.155,.155,'edge',(0,1,0))
  for j in range(3):
   cylinder('TridentGrip',(-2.17,3.93+j*.226,-.55),.137,.102,'crest',(0,1,0))
 elif id=='typhon':
  # The drums now read as instruments from behind as well. Each brass
  # tension cable spans the barrel, perpendicular to the membrane.
  for s in (-1,1):
   axis=Vector((s*.52,.33,-.83)).normalized()
   u=axis.cross(Vector((0,1,0))).normalized();v=axis.cross(u)
   origin=Vector((s*1.82,5.95,-.06))
   rear=origin-axis*.402
   cylinder('DrumLug',rear,.93,.125,'gold',axis)
   cylinder('DrumLug',rear-axis*.083,.79,.078,'garnet',axis)
   cylinder('DrumLug',rear-axis*.15,.38,.097,'navy',axis)
   cylinder('DrumLug',rear-axis*.226,.24,.129,'edge',axis)
   for k in range(8):
    a=k*math.tau/8
    start=u*math.cos(a)+v*math.sin(a)
    end=u*math.cos(a+.26)+v*math.sin(a+.26)
    rod('DrumLug',origin+start*1.011-axis*.29,origin+end*1.011+axis*.292,.064,'edge')
    cylinder('DrumLug',rear-axis*.15+start*.568,.044,.065,'edge',axis)
   # Hammered raked back plates and a two-tone helmet ridge.
   for j in range(3):
    y=5.44-.575*j;w=1.22-.138*j
    mesh('TremorTasset',[(0,y,.966),(s*w,y+.342,.87),(s*w*.921,y-.09,.91),(0,y-.46,1.019)],[(0,1,2),(0,2,3)],'garnet' if j==0 else 'purple')
    rod('TassetRim',(0,y-.46,1.019),(s*w*.921,y-.09,.91),.063,'gold')
   rod('PlumeRib',(s*.102,7.31,.23),(s*.19,8.20,.09),.069,'gold')
   rod('PlumeRib',(s*.102,7.31,-.23),(s*.19,8.20,-.09),.069,'edge')
   mesh('HelmetFin',[(s*.53,6.35,-.52),(s*.76,6.64,-.23),(s*.95,7.21,-.06),(s*.70,6.78,-.505)],[(0,1,3),(1,2,3)],'gold')
   rod('HelmetFinEdge',(s*.71,6.79,-.53),(s*.95,7.21,-.06),.043,'edge')
   # Fluted striking heads. All rings follow the original excluded mace.
   x=s*3.05
   for side in (-1,1):
    cylinder('MaceHead',(x,2.2,-1.39+.47*side),.321,.19,'gold')
    cylinder('MaceHead',(x,2.2,-1.39+.585*side),.205,.097,'garnet')
    cylinder('MaceHead',(x,2.2,-1.39+.653*side),.088,.066,'amber')
   rod('ShinPlate',(s*.82,1.06,.551),(s*1.14,2.56,.57),.088,'gold')
   mesh('ShinPlate',[(s*.74,2.47,-.49),(s*1.36,2.47,-.49),(s*1.04,1.19,-.58),(s*1.04,2.24,-.75)],[(0,1,3),(1,2,3),(2,0,3)],'garnet')
   rod('ShinPlate',(s*1.04,2.24,-.75),(s*1.04,1.19,-.58),.042,'edge')
  cylinder('SpinalClasp',(0,5.27,1.016),.331,.162,'gold')
  cylinder('SpinalClasp',(0,5.27,1.126),.191,.088,'amber')

def save_group(id):
 global entries,obs
 finish_costume(id)
 regalia(id)
 for obj,entry in zip(obs,entries,strict=True):
  obj['boss_role']=id
  obj['boss_kind']=entry['kind']
 all_data[id]=entries;groups[id]=obs;entries=[];obs=[]
# METRONOME: broad rounded pauldrons, tapered continuous clock case and exposed gear mechanism.
armor_legs('teal')
# Recessed chassis spans the articulated thigh caps through the full kick.
box('ClockworkWaist',(0,3.24,-.08),(2.56,1.06,1.66),'iron')
profile('ClockCase',[(0,3.5,0,1.55,.8),(0,7.9,0,.66,.65),(0,8.35,0,.5,.45)],'gold')
panel('RecessedClockFace',[(-1.32,3.72),(1.32,3.72),(.48,7.9),(-.48,7.9)],-.83,.08,'teal')
for side in [-1,1]:
 rod('ClockFrame',(side*1.5,3.6,-.9),(side*.6,7.95,-.76),.09,'edge')
 ball('RoundPauldron',(side*2.12,6.35,.02),(1.95,1.85,1.8),'gold')
 ball('TealShoulderEnamel',(side*2.12,6.44,-.18),(1.65,1.55,1.55),'teal')
 rod('Arm',(side*2.2,5.8,0),(side*2.85,4,-.15),.56,'teal')
 for y,x in [(5.5,2.3),(4.7,2.58),(4.05,2.8)]:cylinder('ArmBrassBand',(side*x,y,-.09),.61,.15,'gold',(side*.3,1,0))
 wave('ShoulderWave',side*2.12,6.45,-.99,.95);wave('ArmWave',side*2.6,4.8,-.64,.7)
 ball('Gauntlet',(side*2.95,3.55,-.15),(.85,.85,.8),'gold')
 for j in range(3):rod('Finger',(side*2.65+j*.22*side,3.4,-.45),(side*2.65+j*.22*side,2.95,-.48),.1,'teal')
rod('ShoulderAxle',(-2.12,6.35,0),(2.12,6.35,0),.23,'dark')
ball('Helmet',(0,7.1,-.9),(1.05,1.2,.8),'gold');box('Face',(0,7,-1.31),(.8,.7,.06),'teal');box('EyeSlit',(0,7.2,-1.36),(.8,.1,.05),'cyan');wave('MouthWave',0,6.9,-1.36,.6)
for x,y,r in [(0,4.35,.62),(.8,4.05,.35),(-.7,4.7,.32)]:
 cylinder('GearDisk',(x,y,-.98),r,.12,'dark');ring('GearRim',(x,y,-1.07),r,'gold',.085,10)
 for k in range(8):
  a=k*math.tau/8;box('GearTooth',(x+(r+.08)*math.cos(a),y+(r+.08)*math.sin(a),-1.05),(.18,.18,.15),'edge')
 cylinder('GearHub',(x,y,-1.18),r*.28,.31,'edge')
# Seat the hand on a spindle proud of the dial and the cheek inlays.
rod('ClockSpindle',(0,4.35,-.66),(0,4.35,-1.55),.118,'gold')
rod('Pendulum',(0,4.35,-1.49),(.75,6.6,-1.49),.065,'gold')
ball('PendulumTip',(.75,6.6,-1.49),(.3,.4,.12),'cyan')
grip=(-2.93,3.66,-.30)
socket=(-3.32,2.48,-.63)
rod('SickleHandle',grip,socket,.16,'gold')
rod('SickleGrip',(-2.96,3.54,-.34),(-3.16,2.94,-.51),.19,'dark')
rod('SickleFerrule',(-3.25,2.70,-.57),(-3.44,2.30,-.70),.27,'edge')
# A closed bronze hook sweeps outward and forward. Its cyan spine remains
# visible when the shoulder turns side-on.
hook=[
 ((-3.29,2.30),(-3.50,2.67),-.63,.25),
 ((-4.38,1.80),(-4.28,2.44),-1.02,.30),
 ((-5.53,2.29),(-4.99,2.69),-1.53,.21),
 ((-5.42,3.64),(-5.29,3.46),-1.78,.035),
]
blade=[]
for outer,inner,z,half in hook:
 blade.extend([(*outer,z-half),(*inner,z-half),(*inner,z+half),(*outer,z+half)])
blade_faces=[[0,1,2,3]]
for station in range(len(hook)-1):
 start=station*4
 for corner in range(4):
  a=start+corner
  b=start+(corner+1)%4
  blade_faces.append([a,a+4,b+4,b])
blade_faces.append(list(range(len(blade)-1,len(blade)-5,-1)))
mesh('CrescentBlade',blade,blade_faces,'gold')
heel=(-4.38,1.80,-1.02)
bend=(-5.53,2.29,-1.53)
rod('SickleEdge',heel,bend,.10,'cyan')
rod('SickleEdge',bend,(-5.43,3.47,-1.75),.10,'cyan')
ball('SickleEdgeJoint',bend,(.2,.2,.2),'cyan')
# Restrained clock-face engraving and dimensional cheek guard; brightest areas remain visor/blade.
for side in [-1,1]:
 rod('VisorBrow',(side*.05,7.32,-1.38),(side*.42,7.42,-1.33),.055,'edge')
 rod('HelmetCheek',(side*.42,7.18,-1.32),(side*.32,6.7,-1.3),.06,'gold')
 for k in range(4):box('ClockTick',(side*(.65+k*.1),6.15-k*.3,-.94),(.2,.025,.04),'silver')
rod('DialHand',(0,5.15,-1.03),(.32,5.63,-1.03),.035,'edge')
save_group('metronome')
# GOLEM: squat stone legs under a recessed waist, wide speaker shoulders and a carved face.
armor_legs('stone',1.05)
box('StoneWaist',(0,3.2,0),(2.48,.98,1.54),'iron')
profile('StoneChest',[(0,3.45,0,1.05,.65),(0,5.2,0,1.65,.85),(0,6.4,0,1.55,.75)],'stone')
box('ChestGrille',(0,5.2,-.9),(3,.95,.1),'dark')
for r,c,z in [(1.35,'gold',-1.02),(1.17,'dark',-1.13),(.93,'amber',-1.22),(.65,'gold',-1.29),(.4,'dark',-1.36)]:cylinder('ChestSubwoofer',(0,4.95,z),r,.12,c)
profile('Skull',[(0,6.3,-.12,.55,.48),(0,6.8,-.2,.7,.56),(0,7.6,-.12,.8,.57),(0,7.95,0,.58,.42)],'lightstone')
for side in [-1,1]:
 box('EyeSocket',(side*.36,7.25,-.8),(.5,.38,.12),'dark');ball('Eye',(side*.36,7.25,-.89),(.23,.23,.1),'amber')
 rod('Brow',(side*.1,7.48,-.84),(side*.65,7.58,-.8),.13,'stone')
box('Nose',(0,6.98,-.82),(.2,.34,.1),'dark');box('Mouth',(0,6.65,-.73),(1.05,.25,.11),'dark')
for x in [-.4,-.2,0,.2,.4]:box('SkullTooth',(x,6.65,-.8),(.13,.28,.1),'lightstone')
for side in [-1,1]:
 profile('ShoulderCabinet',[(side*2.1,5.4,0,.58,.62),(side*2.1,6.7,0,.78,.72)],'stone');box('ShoulderGrille',(side*2.1,6.15,-.79),(1.2,1.3,.08),'dark')
 rod('ArmPiston',(side*2.1,5.5,0),(side*2.65,3.8,0),.32,'iron')
 # Broad stone housing, narrow inset wrist, and a heavy clenched striking bank.
 palmAxis=(1,side*.18,0)
 primitive('ForearmSpeaker',(side*2.67,4.28,.00),(1.52,1.24,1.42),'stone',axis=palmAxis)
 primitive('ForearmSpeaker',(side*2.69,3.69,.04),(.91,.90,1.03),'iron',axis=palmAxis)
 # Paired broad bevel planes bind the upper speaker housing to the narrower wrist.
 for edge in [-1,1]:
  cheek=[(side*(2.68+edge*.72),4.57,-.71),(side*(2.68+edge*.72),4.63,.55),
         (side*(2.68+edge*.43),3.50,.47),(side*(2.68+edge*.43),3.43,-.48)]
  faces=[(0,1,2),(0,2,3)]
  mesh('ForearmSpeaker',cheek,faces if side*edge==1 else [tuple(reversed(f)) for f in faces],'stone')
 driverAxis=(side*.16,0,-1)
 cylinder('ArmDriver',(side*2.67,4.22,-.68),.618,.21,'gold',driverAxis)
 cylinder('ArmDriver',(side*2.686,4.22,-.775),.544,.103,'dark',driverAxis)
 cylinder('ArmCone',(side*2.699,4.22,-.85),.285,.066,'iron',driverAxis)
 primitive('Fist',(side*2.80,2.94,-.08),(1.42,.90,1.26),'stone',axis=palmAxis)
 primitive('Knuckle',(side*2.97,2.87,-.68),(1.12,.63,.52),'lightstone',axis=palmAxis)
 primitive('Knuckle',(side*3.30,2.97,-.27),(.56,.72,.83),'stone',axis=(1,-side*.21,0))
 # Angled thumb crosses into the inset wrist on the inside of the raised striking bank.
 primitive('Knuckle',(side*2.21,3.22,-.56),(.43,.62,.50),'lightstone',axis=(1,-side*.55,0))
 # A short slide bridges the gap between the two stacked drivers.
 box('SpeakerRail',(side*1.75,7.7,.30),(.44,.45,.39),'iron')
 for y in [7.1,8.15]:
  box('EarSpeaker',(side*1.75,y,.1),(1.05,1,1),'iron');cylinder('EarDriver',(side*1.75,y,-.45),.35,.1,'gold');cylinder('EarCone',(side*1.75,y,-.52),.21,.06,'dark')
box('HeadphoneBand',(0,7.43,.15),(3.28,.58,.42),'iron')
for side in [-1,1]:
 rod('ChestCopperConduit',(side*1.2,6.3,-.84),(side*.85,5.65,-.98),.09,'gold')
 for k in range(4):box('ShoulderGrilleSlat',(side*2.1,5.7+k*.25,-.86),(1.05,.035,.03),'iron')
 rod('SkullCheek',(side*.65,6.9,-.78),(side*.5,6.55,-.76),.1,'stone')
save_group('golem')
# IGNIS: narrow armoured opera knight, flared skirt, pipe shoulders, tuning fork and blue flame crest.
# Bake knee clearance into the resting panel as well as the animated one.
def skirt(x,y,z=-.60):
 pivot=Vector((0,4.1,-.45))
 return tuple(pivot+Matrix.Rotation(.44,3,'X')@(Vector((x,y,z))-pivot))
armor_legs('iron',.73)
cylinder('IgnisGorget',(0,6.19,0),.46,.45,'iron',(0,1,0))
profile('ArmoredTorso',[(0,2.95,0,.85,.55),(0,4.5,0,.85,.6),(0,6.1,0,1.2,.65)],'iron')
for side in [-1,1]:
 mesh('SkirtArmor',[skirt(side*.15,4),skirt(side*1.05,4.3),skirt(side*1.55,2.1),skirt(side*.4,1.55)],[(0,1,2,3)],'orange')
 rod('SkirtTrim',skirt(side*.3,3.8,-.65),skirt(side*.6,1.8,-.65),.09,'silver')
 # Stack the organ chamber and its raked front staff on the same arm assembly.
 shoulder_axis=(1,side*.22,0)
 primitive('ShoulderArmor',(side*1.56,5.92,.02),(1.58,.81,1.38),'iron',axis=shoulder_axis)
 primitive('ShoulderInset',(side*1.60,6.20,.01),(1.53,.25,1.30),'silver',axis=shoulder_axis)
 for k,(base_x,tip_x,height,bore) in enumerate(((1.24,1.32,7.26,.158),(1.56,1.74,7.57,.185),(1.88,2.13,7.89,.22))):
  base=Vector((side*base_x,6.19+.05*k,.03))
  tip=Vector((side*tip_x,height,.14+.05*k))
  axis=(tip-base).normalized()
  rod('OrganPipe',base,tip,bore*.83,'orange')
  cylinder('PipeMouth',tip-axis*.035,bore,.15,'edge',axis)
  cylinder('PipeMouth',tip+axis*.045,bore*.72,.021,'dark',axis)
 rod('UpperArm',(side*1.6,5.6,0),(side*1.95,4.5,-.1),.4,'iron');rod('Gauntlet',(side*1.95,4.5,-.1),(side*2.1,3.7,-.3),.44,'orange')
 primitive('ShoulderMusicStaff',(side*1.57,6.06,-.665),(1.46,.51,.20),'dark',axis=shoulder_axis)
 for k in [-1,0,1]:
  primitive('StaffLine',(side*1.57,6.06+k*.137,-.775),(1.32,.05,.06),'silver',axis=shoulder_axis)
 cylinder('ShoulderNote',(side*1.24,5.96,-.84),.25,.14,'edge')
 cylinder('ShoulderNote',(side*1.24,5.96,-.92),.15,.032,'orange')
profile('VisoredHelm',[(0,6.25,0,.4,.4),(0,7.3,0,.66,.5),(0,7.7,0,.25,.32)],'orange')
panel('FaceMask',[(-.5,7.2),(0,6.45),(.5,7.2),(0,7.45)],-.55,.09,'dark')
for side in [-1,1]:rod('FlameEye',(side*.08,7.1,-.65),(side*.37,7.2,-.64),.06,'cyan')
cylinder('VoiceCore',(0,5.25,-.74),.58,.16,'silver');cylinder('VoiceCoreInset',(0,5.25,-.85),.46,.12,'teal');wave('VoiceWave',0,5.25,-.94,.73)
# The crown fan bridges the helmet and the separately animated central flame.
cylinder('HelmCrestSocket',(0,7.68,-.08),.24,.29,'edge',(0,1,0))
crest=[(-.17,7.65,-.20),(.17,7.65,-.20),(0,7.86,-.30),
       (-.43,8.17,-.03),(0,8.34,-.03),(.43,8.17,-.03)]
mesh('HelmCrestFan',crest,[(0,3,4),(4,5,1)],'gold')
mesh('HelmCrestBlade',crest,[(0,4,2),(2,4,1)],'orange')
panel('AzureFlame',[(-.18,7.96),(-.48,8.18),(-.52,8.46),(-.31,8.38),
                    (-.36,8.66),(-.13,8.94),(-.09,9.24),(.17,9.02),
                    (.19,8.69),(.40,8.82),(.49,8.52),(.33,8.16),(.15,7.96)],-.04,.10,'blue')
for x,y in [(-1.9,7.7),(1.9,7.7)]:
 panel('AzureFlame',[(x-.3,y-.4),(x-.52,y+.1),(x-.12,y+.8),(x+.04,y+.3),(x+.32,y+.6),(x+.4,y-.1),(x+.2,y-.4)],0,.13,'blue')
rod('ForkGrip',(-2.1,3.8,-.3),(-2.8,2.6,-.7),.14,'gold')
for d in [-.28,.28]:rod('TuningForkTine',(-2.7+d,2.8,-.75),(-3.3+d,.75,-.9),.12,'orange')
rod('ForkBridge',(-2.95,2.7,-.75),(-2.4,2.7,-.75),.14,'edge')
rod('MicHandle',(2.1,3.7,-.3),(2.6,3.9,-.6),.13,'gold');ball('MicHead',(2.7,4,-.7),(.5,.5,.5),'amber')
for side in [-1,1]:
 rod('MaskSilverBrow',(side*.04,7.24,-.66),(side*.42,7.38,-.6),.06,'silver')
 rod('BreastplateRib',(side*.28,4.35,-.7),(side*.7,4.85,-.78),.075,'orange')
 rod('BreastplateRib',(side*.48,4.3,-.64),(side*.95,4.95,-.7),.06,'gold')
 cylinder('CuffBand',(side*2.1,3.8,-.28),.45,.13,'silver',(side*.3,1,.2))
 panel('FlameCore',[(side*1.9-.12,7.3),(side*1.9,8),(side*1.9+.18,7.3)],-.12,.03,'cyan')
panel('HelmFlameCore',[(-.09,8.02),(-.33,8.32),(.02,8.96),(.29,8.48),(.10,8.02)],-.14,.03,'cyan')
save_group('ignis')
# SEAGULL SIREN CAPTAIN: stable leviathan save/encounter key; original concept-derived art.
# Broad coat mass, readable hooked bill, tricorn and paired open brass horns first.
profile('CaptainCoat',[(0,2.3,.12,1.5,.65),(0,4.1,0,1.05,.72),(0,6.2,0,1.55,.7)],'coat')
for s in [-1,1]:
 # Cut the rear skirts into two folded tails. Each waist edge is recessed
 # into the body, and each back fold fans out while the center slit opens.
 vs=[(s*x,y,z) for x,y,z in [
  (.12,3.78,.70),(1.20,3.98,.69),(1.96,1.70,1.02),
  (1.05,1.92,1.06),(.51,2.16,.91),(.35,2.52,.83),
  (.77,2.87,1.09)]]
 faces=[[0,1,6],[1,2,6],[2,3,6],[3,4,6],[4,5,6],[5,0,6]]
 mesh('CoatTail',vs,faces if s==1 else [f[::-1] for f in faces],'coat')
 rod('RearCoatSeam',(s*.78,2.90,1.115),(s*1.03,1.97,1.092),.036,'gold')
 rod('CoatPiping',(s*1.5,2.3,-.55),(s*1.05,4.1,-.73),.055,'gold')
 panel('CaptainLapel',[(s*.3,4.35),(s*1.42,6.3),(s*.95,6.45)],-.76,.1,'gold')
 panel('LapelInset',[(s*.49,4.85),(s*1.24,6.18),(s*.99,6.25)],-.79,.1,'coat')
 cylinder('CaptainEpaulette',(s*1.8,6.15,0),.67,.17,'gold',(0,1,0))
 rod('CaptainArm',(s*1.8,5.9,0),(s*2.1,3.65,-.2),.55,'coat')
 cylinder('CaptainCuff',(s*2.1,3.65,-.2),.61,.42,'gold',(0,1,0))
 for j in range(3):rod('CaptainFringe',(s*1.8+(j-1)*.3,6.1,-.48),(s*1.8+(j-1)*.3,5.68,-.48),.075,'edge')
 # Hollow 8-sided flare: bright lip, dark throat, cyan driver (not a filled cone).
 x=s*2.65;y=6.95
 cylinder('SirenBarrel',(x,y,.15),.44,.8,'gold')
 vs=[]
 for z,r in [(-.15,.43),(-1.35,.98)]:
  for k in range(8):a=k*math.tau/8;vs.append((x+r*math.cos(a),y+r*math.sin(a),z))
 mesh('SirenHorn',vs,[[k,(k+1)%8,(k+1)%8+8,k+8] for k in range(8)],'gold')
 ring('SirenLip',(x,y,-1.35),.98,'edge',.065,8)
 cylinder('SirenThroat',(x,y,-.3),.36,.035,'dark')
 cylinder('SirenDriver',(x,y,-.34),.2,.045,'cyan')
 rod('SirenSupport',(s*1.8,6.25,.05),(x,6.85,.2),.16,'gold')
 box('SirenSignal',(x,y+.47,.02),(.36,.055,.4),'cyan')
# Asymmetric grounded footwear: one boot, one peg with brass seabird toes.
box('CaptainBoot',(-.72,.32,-.23),(1.0,.64,1.35),'dark')
rod('CaptainLeg',(-.72,.54,0),(-.72,2.5,0),.36,'coat')
rod('CaptainPeg',(.72,.23,0),(.72,2.5,0),.19,'gold')
for dx in [-.23,0,.23]:rod('CaptainToe',(.72,.15,0),(.72+dx,.15,-.65),.12,'edge')
box('CaptainBelt',(0,3.7,-.79),(2.3,.43,.18),'leather')
box('CaptainBuckle',(0,3.7,-.93),(.6,.55,.12),'gold');box('BuckleInset',(0,3.7,-1.01),(.35,.3,.04),'leather')
# Continuous angular white head, pointed neck bib and yellow hooked bill.
cylinder('FeatherRuff',(0,6.28,0),.49,.48,'white',(0,1,0))
chamfer_head('GullHead',0,7.15,-.02,.86,1.55,.64,'white')
panel('GullRuff',[(-.73,6.92),(-.75,6.14),(-.4,6.28),(-.25,5.88),(0,6.04),(.25,5.88),(.4,6.28),(.75,6.14),(.73,6.92)],-.77,.1,'white')
mesh('HookedBeak',[(-.55,7.18,-.7),(.55,7.18,-.7),(0,7.42,-.96),(0,7.05,-1.5),(0,6.73,-1.28),(-.45,6.95,-.7),(.45,6.95,-.7)],[[0,1,2],[0,2,3],[0,3,4],[0,4,5],[1,6,4],[1,4,3],[1,3,2],[5,4,6],[0,5,6,1]],'beak')
for s in [-1,1]:
 ball('GullEyeSocket',(s*.47,7.52,-.61),(.47,.3,.12),'dark')
 ball('GullEye',(s*.47,7.52,-.69),(.27,.17,.07),'cyan')
 rod('GullBrow',(s*.21,7.65,-.68),(s*.74,7.79,-.59),.1,'white')
# Broad sculpted tricorn with peaked front; distinct from crown/helmet bosses.
cylinder('HatBand',(0,7.97,0),.88,.22,'leather',(0,1,0))
profile('TricornCrown',[(0,7.97,.05,1.08,.68),(0,8.7,.1,.72,.55)],'coat')
hat=[(-1.64,7.95),(-1.4,8.34),(-.72,8.6),(0,9.23),(.72,8.6),(1.4,8.34),(1.64,7.95)]
panel('TricornFront',hat,-.67,.1,'coat')
for a,b in zip(hat,hat[1:]):rod('TricornGold',(a[0],a[1],-.7),(b[0],b[1],-.7),.055,'edge')
for x in [-.42,.42]:
 cylinder('GoggleRim',(x,8.19,-.77),.28,.12,'gold')
 cylinder('GoggleLens',(x,8.19,-.85),.2,.04,'cyan')
# Anchor chest and asymmetric tools, attached to complete arm groups.
rod('AnchorStem',(0,5.74,-.87),(0,4.95,-.87),.075,'silver')
rod('AnchorBar',(-.35,5.53,-.87),(.35,5.53,-.87),.07,'silver')
for s in [-1,1]:rod('AnchorFluke',(0,4.95,-.87),(s*.4,5.2,-.87),.075,'silver')
ball('CaptainHand',(-2.1,3.2,-.2),(.65,.6,.6),'white')
# One local frame runs through palm, leather, guard, fullered ridge and point.
# A diamond section keeps a real edge in profile throughout the broadside.
palm=Vector((-2.1,3.2,-.2))
# Point out from the coat hem so the inner bevel clears the brass piping.
axis=Vector((.50,-.74,-.52)).normalized()
span=Vector((-axis.y,axis.x,0)).normalized()
normal=axis.cross(span)
def steel(t,u=0,v=0):
 return tuple(palm+axis*t+span*u+normal*v)
rod('CutlassGrip',steel(-.25),steel(.52),.105,'leather')
rod('CutlassFerrule',steel(.35),steel(.43),.123,'edge')
rod('CutlassGuard',steel(.49,-.47),steel(.49,.47),.078,'gold')
for s in (-1,1):
 rod('CutlassQuillon',steel(.49,s*.435),steel(.405,s*.545),.065,'edge')
rod('CutlassSocket',steel(.43),steel(.58),.157,'gold')
# The long arris follows the centerline. Both bevels converge to one apex.
vs=[]
for t,w,h in [(.52,.185,.083),(1.86,.156,.083)]:
 vs.extend([steel(t,w),steel(t,0,h),steel(t,-w),steel(t,0,-h)])
vs.append(steel(2.35))
faces=[(3,2,1,0)]
for j in range(4):
 k=(j+1)%4
 faces.extend([(j,k,k+4,j+4),(j+4,k+4,8)])
mesh('CutlassBlade',vs,faces,'silver')
rod('CutlassEdge',steel(.65,0,-.082),steel(1.86,0,-.082),.026,'cyan')
# Seat the hook shank inside its gold cuff.
rod('CaptainHook',(2.1,3.63,-.2),(2.135,3.24,-.2),.13,'gold')
for i in range(7):
 a=math.radians(85+i*38);b=math.radians(85+(i+1)*38)
 rod('CaptainHook',(2.1+.42*math.cos(a),2.85+.42*math.sin(a),-.2),(2.1+.42*math.cos(b),2.85+.42*math.sin(b),-.2),.09,'silver')
# Sparse layered feather contours and hardware, subordinate to the main silhouette.
for side in [-1,1]:
 for j in range(2):
  x=side*(.5+j*.22)
  # Step the overlapping cheek feathers forward, behind the neck ruff.
  panel('CheekFeather',[(x-side*.17,6.95-j*.17),(x+side*(.27+.16*j),7.04-j*.17),(x+side*.1,6.57-j*.17)],-.67-.036*j,.06,'white')
 for y in [4.4,4.8,5.2]:cylinder('CoatButton',(side*.32,y,-.78),.07,.07,'edge')
 panel('HatFeather',[(side*.83,8.47),(side*1.31,9.025),(side*2.25,9.215),(side*1.75,8.61),(side*1.17,8.39)],.32,.06,'garnet' if side<0 else 'white')
save_group('leviathan')
# CONDUCTOR: slim long split coat silhouette, gold lapels/crown, six flared floating bells.
for side in [-1,1]:
 # Tailored trousers and contrasting gaiters replace two almost straight
 # 24-wedge tapers, reserving the silhouette budget for the eclipse mantle.
 x=side*.43
 box('Trouser',(x,2.53,0),(.62,1.94,.70),'navy')
 box('Trouser',(x,.971,0),(.57,1.20,.622),'dark')
 box('GreaveTrim',(x,1.535,0),(.616,.104,.677),'gold')
 box('ShinPlate',(x+side*.125,.978,-.315),(.058,.96,.037),'conductorVest')
 box('Shoe',(x,.25,-.2),(.65,.45,1),'navy')
profile('Waistcoat',[(0,3.3,0,.58,.4),(0,5.7,0,.8,.45),(0,6.25,0,.65,.4)],'conductorVest')
# Slope the tails out from the back waist. Embroidery and edging use the
# same plane to keep them seated while the legs swing underneath.
def tail(side,x,y,offset=0):
 return (side*x,y,.33+(4.7-y)*.24+offset)
for side in [-1,1]:
 mesh('LongSplitCoat',[tail(side,.18,4.7),tail(side,.85,5.8),tail(side,1.3,2.4),tail(side,.65,1.4)],[(0,1,2,3)],'conductorCoat')
 rod('CoatGoldEdge',tail(side,.65,1.4),tail(side,1.3,2.4),.05,'edge')
 rod('CoatGoldEdge',tail(side,1.3,2.4),tail(side,.85,5.8),.05,'edge')
 panel('Lapel',[(side*.1,4.8),(side*.9,6.25),(side*.4,5.9)],-.52,.07,'gold')
 rod('Sleeve',(side*.85,5.85,0),(side*1.7,4.5,-.1),.3,'conductorSleeve');cylinder('Epaulette',(side*.9,5.95,0),.43,.14,'gold',(0,1,0));ball('Glove',(side*1.8,4.3,-.12),(.35,.65,.35),'ivory')
 for j in range(4):rod('EpauletteFringe',(side*.9+(j-1.5)*.15,5.95,-.37),(side*.9+(j-1.5)*.15,5.6,-.37),.04,'edge')
cylinder('CravatBand',(0,6.27,0),.265,.31,'conductorSleeve',(0,1,0))
chamfer_head('CarvedFace',0,6.83,0,.41,1.03,.35,'skin')
rod('Mouth',(-.09,6.53,-.36),(.09,6.53,-.36),.018,'navy')
for side in [-1,1]:rod('Eye',(side*.07,6.94,-.37),(side*.27,7,-.37),.035,'blue')
panel('WhiteCravat',[(-.23,6.25),(.23,6.25),(0,5.4)],-.55,.08,'ivory')
for y in [4.35,4.75,5.1]:ball('Button',(0,y,-.48),(.1,.1,.07),'edge')
for side in [-1,1]:panel('CrownHorn',[(side*.1,7.25),(side*.45,7.3),(side*.7,7.8),(side*.42,8.19),(side*.4,7.8)],-.05,.18,'gold')
ball('CrownGem',(0,7.45,-.43),(.32,.45,.12),'blue')
for idx,(x,y) in enumerate([(-2.05,7.8),(2.05,7.8),(-2.65,6.35),(2.65,6.35),(-2.8,4.9),(2.8,4.9)]):
 # A seven-facet enamel flare opens onto a shadow-dark underside. Spend
 # the saved wedge pairs on the sunburst, away from the moving bell rims.
 vs=[]
 N=7
 for yy,r in [(y-.43,.5),(y+.4,.23)]:
  for k in range(N):a=k*math.tau/N-math.pi*.5;vs.append((x+r*math.cos(a),yy,.3+r*math.sin(a)))
 fs=[[k,(k+1)%N,(k+1)%N+N,k+N] for k in range(N)]
 mesh('OrbitBell'+str(idx),vs,fs,'conductorBell');cylinder('BellGoldLip',(x,y-.45,.3),.53,.09,'conductorBellLip',(0,1,0));cylinder('BellDarkInterior',(x,y-.51,.3),.4,.04,'navy',(0,1,0));ball('Clapper',(x,y-.62,.3),(.18,.23,.18),'gold');ball('BellCrown',(x,y+.45,.3),(.4,.2,.35),'conductorBellLip')
 rod('BellRune',(x-.13,y+.1,-.05),(x+.12,y-.15,-.05),.04,'edge')
for side in [-1,1]:
 rod('LapelPiping',(side*.1,4.8,-.58),(side*.9,6.25,-.58),.035,'edge')
 rod('FaceBrow',(side*.05,7.06,-.38),(side*.3,7.15,-.37),.045,'navy')
 cylinder('GloveCuff',(side*1.73,4.45,-.12),.22,.15,'edge',(side*.5,1,0))
 for k in range(3):rod('GloveFinger',(side*1.82+(k-1)*.075,4.18,-.15),(side*1.85+(k-1)*.075,3.96,-.18),.035,'ivory')
 rod('CoatEmbroideredSeam',tail(side,.4,3.7,.018),tail(side,.65,2.2,.018),.03,'gold')
# A conducting baton projects forward from the right glove. Four native
# primitives keep it legible without adding wedges to the animated rig.
baton_grip=Vector((1.80,4.28,-.14))
baton_axis=Vector((.52,.36,-2.36)).normalized()
rod('BatonGrip',baton_grip-baton_axis*.27,baton_grip+baton_axis*.32,.145,'dark')
cylinder('BatonCollar',baton_grip+baton_axis*.32,.17,.18,'edge',baton_axis)
rod('BatonShaft',baton_grip+baton_axis*.35,baton_grip+baton_axis*2.17,.095,'ivory')
ball('BatonTip',baton_grip+baton_axis*2.18,(.24,.24,.24),'blue')
save_group('conductor')
# AURELIA: polished greaves, layered ivory and gold, a lyre crest, trident and shield.
for side in (-1,1):
 x=side*.73
 # Retain the sole contact and ankle overlap under a sloping armored toe.
 box('Boot',(x,.16,-.3),(1.15,.22,1.6),'dark')
 box('Boot',(x,.55,-.045),(.96,.60,1.09),'dark')
 box('Boot',(x,.355,-.754),(.92,.24,.43),'dark')
 box('Boot',(x,.33,-.93),(.84,.18,.32),'gold')
 # Align the cap's thin axis to the sloped surface normal.
 primitive('Boot',(x,.49,-.77),(.24,.56,.90),'gold','Block',(0,1,-.44))
 # The dark undersuit tapers from the original knee envelope to the existing boot.
 shell=[]
 for y,w,front,rear in ((.75,.40,-.44,.48),(3.05,.60,-.52,.60)):
  shell.extend((x+side*u*w,y,z) for u,z in (
   (-.65,front),(.65,front),(1,front+.19),(1,rear),(-1,rear),(-1,front+.19)))
 shell_faces=[[0,1,2,3,4,5],[11,10,9,8,7,6]]
 shell_faces.extend([i,i+6,(i+1)%6+6,(i+1)%6] for i in range(6))
 mesh('Greave',shell,[face if side>0 else face[::-1] for face in shell_faces],'dark')
 # Two bent ivory faces share a raised shin ridge, with the bronze bevel meeting them
 # edge-to-edge instead of placing another outline or intersecting layer on top.
 inset=[]
 for y,mid,w,z,point in ((.87,-.03,.19,-.54,.08),(2.57,.055,.38,-.655,.075)):
  inset.extend(((x+side*(mid-w),y,z),(x+side*mid,y+point,z-.075),(x+side*(mid+w),y,z)))
 inset_faces=[[0,3,4,1],[1,4,5,2]]
 mesh('Greave',inset,[face if side>0 else face[::-1] for face in inset_faces],'ivory')
 # Each warm bevel is one broad triangle, narrowing into the lower plate.
 gold_ring=inset+[(x+side*(.055+u*.465),2.54,-.395) for u in (-1,1)]
 bevel_faces=[[0,6,3],[2,5,7]]
 mesh('Greave',gold_ring,[face if side>0 else face[::-1] for face in bevel_faces],'gold')
 ball('Knee',(x,2.8,-.53),(.83,.71,.48),'gold')
 ball('Knee',(x,2.81,-.73),(.64,.52,.13),'ivory')
profile('AnthemCuirass',[(0,3.12,0,.83,.68),(0,4.42,0,.67,.56),(0,5.56,0,1.12,.69),(0,6.1,0,.81,.53)],'gold')
ball('SilverBreastplate',(0,5.24,-.58),(1.72,1.52,.74),'white')
panel('IvoryTabard',[(-.55,4.18),(.55,4.18),(.4,2.14),(0,1.68),(-.4,2.14)],-.76,.08,'ivory')
cylinder('BeltMedallion',(0,4.17,-.77),.31,.16,'edge')
# A domed crown and swept cheek plates frame a warm, sculpted face.
# The gorget overlaps the cuirass and helmet shell, set back from the exposed jaw.
cylinder('Gorget',(0,6.23,.06),.36,.36,'dark',(0,1,0))
cylinder('GorgetRim',(0,6.10,.06),.435,.14,'gold',(0,1,0))
ball('GoldCorinthianHelm',(0,6.69,.06),(1.10,1.24,1.07),'gold')
mesh('FacePlate',[
 (-.41,7.04,-.51),(0,7.09,-.56),(.41,7.04,-.51),
 (-.34,6.58,-.52),(.34,6.58,-.52),
 (-.18,6.24,-.53),(0,6.18,-.56),(.18,6.24,-.53),
 (0,6.61,-.70),(0,6.45,-.58),
],[(0,1,8),(1,2,8),(0,8,3),(8,2,4),(3,8,9,5),(8,4,7,9),(5,9,7,6)],'face')
mesh('HelmBrow',[
 (-.52,6.95,-.45),(-.29,7.22,-.48),(0,7.33,-.41),(.29,7.22,-.48),
 (.52,6.95,-.45),(0,6.99,-.62),
],[(0,1,5),(1,2,5),(2,3,5),(3,4,5)],'edge')
for side in [-1,1]:
 cheek=[(side*.52,6.95,-.45),(side*.38,6.94,-.56),
        (side*.19,6.23,-.56),(side*.49,6.53,-.19)]
 faces=[(0,1,2),(0,2,3)]
 mesh('HelmCheek',cheek, faces if side==-1 else [tuple(reversed(f)) for f in faces],'gold')
 eye=[(side*.085,6.83,-.662),(side*.345,6.955,-.570),(side*.22,6.765,-.626)]
 mesh('RecessedEye',eye,[tuple(range(3)) if side==1 else (2,1,0)],'faceShadow')
panel('LowerLip',[(-.10,6.408),(.10,6.408),(0,6.366)],-.573,.016,'faceShadow')
# A forked crest follows the crown backwards, with bright cyan at the swept tips.
mesh('CrestSpine',[
 (-.14,7.22,.07),(0,7.51,.06),(0,8.28,.72),
 (.19,8.52,1.13),(.04,7.77,.87),(.14,7.06,.47),
],[(0,1,4),(1,2,4),(2,3,4),(0,4,5)],'crest')
for side in [-1,1]:
 plume=[(side*.22,7.16,.24),(side*.39,7.55,.26),
        (side*.72,8.10,.83),(side*.60,7.59,.82)]
 faces=[(0,1,3),(1,2,3)]
 mesh('CrestFlare',plume,faces if side==1 else [tuple(reversed(f)) for f in faces],'crest')
 tip=[(side*.42,7.60,.26),(side*.72,8.103,.826),(side*.62,7.80,.70)]
 mesh('CrestEdge',tip,[(0,1,2) if side==1 else (2,1,0)],'cyan')
mesh('CrestEdge',[(0,8.28,.714),(.19,8.52,1.124),(.10,7.98,.94)],[(0,1,2)],'cyan')
for side in [-1,1]:
 x=side
 ball('GoldPauldron',(x*1.39,5.8,.01),(1.42,.95,1.36),'edge')
 ball('IvoryPauldron',(x*1.39,5.89,-.07),(1.12,.67,1.14),'ivory')
 rod('Arm',(x*1.45,5.6,.02),(x*2.03,4.13,-.28),.32,'dark')
 rod('GildedBracer',(x*1.82,4.78,-.14),(x*2.03,4.22,-.31),.38,'gold')
 panel('IvoryCape',[(x*.73,5.69),(x*1.14,5.62),(x*1.56,2.64),(x*.67,2.05)],.82,.1,'ivory')
 rod('Lyre',(x*.57,5.43,.66),(x*1.54,6.74,.72),.11,'gold')
 ball('LyreFinial',(x*1.54,6.74,.72),(.37,.37,.31),'edge')
 for string in range(3):
  u=string*.16;rod('LyreString',(x*(.55+u),5.52,.72),(x*(1.05+u),6.45-u,.72),.025,'cyan')
cylinder('RoundShieldRim',(2.14,4.66,-.71),1.12,.24,'gold')
cylinder('RoundShieldFace',(2.14,4.66,-.86),.98,.14,'ivory')
cylinder('ShieldBoss',(2.14,4.66,-1),.32,.19,'gold')
ring('ShieldInlay',(2.14,4.66,-.95),.74,'edge',.05)
rod('TridentShaft',(-2.17,.86,-.55),(-2.17,7.34,-.55),.09,'gold')
for side in [-1,0,1]:
 x=-2.17+side*.52;tip=8.62 if side==0 else 8.2
 rod('TridentBranch',(-2.17,7.02,-.55),(x,7.35,-.55),.085,'gold')
 panel('TridentBlade',[(x-.19,7.34),(x+.19,7.34),(x,tip)],-.566,.1,'blue')
save_group('aurelia')

# TYPHON: heavier steel plates, drum pauldrons, magenta plume and twin maces.
armor_legs('iron',1.04)
cylinder('TremorGorget',(0,6.17,0),.48,.34,'iron',(0,1,0))
box('TremorBelt',(0,3.58,-.69),(1.92,.23,.32),'iron')
profile('TremorCuirass',[(0,2.95,0,1.21,.74),(0,4.22,0,1.04,.83),(0,5.56,0,1.68,.91),(0,6.16,0,1.26,.72)],'iron')
panel('TremorChest',[(-1.12,5.83),(1.12,5.83),(.67,4.79),(0,4.39),(-.67,4.79)],-.95,.08,'purple')
cylinder('TremorMedallion',(0,4.81,-1.02),.35,.18,'gold')
chamfer_head('TremorHelmet',0,6.78,0,.74,1.21,.66,'iron')
box('TremorVisor',(0,6.84,-.67),(.74,.13,.05),'garnet')
panel('TremorPlume',[(-.31,7.31),(-.26,8.24),(.31,8.38),(.42,7.77),(.24,7.31)],.03,.11,'garnet')
for side in [-1,1]:
 x=side
 rod('UpperArm',(x*1.59,5.5,0),(x*2.2,4.45,-.16),.51,'iron')
 rod('TremorGauntlet',(x*2.2,4.45,-.16),(x*2.63,3.92,-.5),.48,'dark')
 cylinder('ShoulderDrum',(x*1.82,5.95,-.06),1.02,.71,'dark',(x*.52,.33,-.83))
 cylinder('DrumGoldRim',(x*2.02,6.08,-.39),.98,.14,'gold',(x*.52,.33,-.83))
 cylinder('DrumSkin',(x*2.07,6.11,-.47),.8,.13,'purple',(x*.52,.33,-.83))
 rod('MaceShaft',(x*2.42,4.11,-.48),(x*3.05,2.2,-1.39),.13,'gold')
 ball('MaceHead',(x*3.05,2.2,-1.39),(1.08,1.08,1.08),'iron')
 for spike in range(6):
  angle=spike*math.tau/6;u,v=math.cos(angle),math.sin(angle);xx=x*3.05;yy=2.2
  panel('MaceSpikes',[(xx+.43*u-.12*v,yy+.43*v+.12*u),(xx+.43*u+.12*v,yy+.43*v-.12*u),(xx+.75*u,yy+.75*v)],-1.5,.1,'garnet')
 # Keep the lower edge clear of the knee even at rest with motion reduced.
 for fringe in range(3):
  direction=(0,math.cos(.35),math.sin(.35))
  center=Vector((x*(.2+fringe*.3),3.6,-.76))-Vector(direction)*.54
  primitive('ArmoredFringe',tuple(center),(1.15-fringe*.17,.19,.21),'garnet',axis=direction)
save_group('typhon')
# Export immutable authored primitive + surface data. Exact same geometry goes to Roblox.
def lua(v):
 if isinstance(v,str):return json.dumps(v)
 if isinstance(v,bool):return str(v).lower()
 if isinstance(v,(int,float)):return str(round(v,5))
 if isinstance(v,dict):return '{'+','.join('['+lua(k)+']='+lua(x) for k,x in v.items())+'}'
 return '{'+','.join(lua(x) for x in v)+'}'
(ROOT/'src/ReplicatedStorage/Shared/BossVisualData.luau').write_text('-- Generated by Blender tools/bosses/fidelity.py. Original geometry, no asset IDs.\nreturn '+lua(all_data)+'\n')
report={}
for id,data in all_data.items():
 cost=sum(2*len(e['triangles']) if e['kind']=='Surface' else 1 for e in data)
 assert cost<=(435 if id=='leviathan' else 450),(id,cost)
 report[id]={'objects':len(data),'maximumNativeParts':cost,'continuousSurfaces':sum(e['kind']=='Surface' for e in data)}
(OUT/'manifest.json').write_text(json.dumps(report,indent=2))
# Render actual Blender authored geometry, front three-quarter and black silhouettes.
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=48;scene.cycles.use_denoising=False;scene.render.threads_mode='FIXED';scene.render.threads=3
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=bpy.data.worlds.new('World');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.16,.2,.25,1)
for p,power,size in [((0,-11,13),2000,9),((8,5,12),1800,8),((-8,0,8),1000,8)]:
 bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.rotation_euler=(Vector((0,0,4))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(11,-24,12));camera=bpy.context.object;camera.rotation_euler=(Vector((0,0,4.3))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=11;scene.camera=camera
scene.render.resolution_x=700;scene.render.resolution_y=760;scene.render.resolution_percentage=100
import os
only=os.environ.get('BOSS_RENDER_ONLY')
for id,objects in groups.items():
 if only and id not in only.split(','):continue
 for group,oo in groups.items():
  for o in oo:o.hide_render=group!=id;o.hide_set(group!=id)
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(id+'.blend')))
 scene.render.filepath=str(OUT/(id+'.png'));bpy.ops.render.render(write_still=True)
 # Front silhouette: verify continuous mass and recognizable weapon/coil/coat outline.
 saved=camera.matrix_world.copy();camera.location=(0,-30,4.4);camera.rotation_euler=(Vector((0,0,4.4))-camera.location).to_track_quat('-Z','Y').to_euler()
 black=bpy.data.materials.get('Silhouette') or bpy.data.materials.new('Silhouette');black.diffuse_color=(0,0,0,1);black.use_nodes=True;black.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(0,0,0,1)
 scene.view_layers[0].material_override=black;scene.render.filepath=str(OUT/(id+'_silhouette.png'));bpy.ops.render.render(write_still=True);scene.view_layers[0].material_override=None;camera.matrix_world=saved
if only:
 print('BOSS_FIDELITY',json.dumps(report));raise SystemExit(0)
for oo in groups.values():
 for o in oo:o.hide_render=False;o.hide_set(False)
for i,(id,oo) in enumerate(groups.items()):
 for o in oo:o.location.x+=(i-(len(groups)-1)/2)*9
camera.location=(12,-45,15);camera.rotation_euler=(Vector((0,0,4))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.ortho_scale=9*len(groups)+6
scene.render.resolution_x=1900;scene.render.resolution_y=600;scene.render.filepath=str(OUT/'lineup.png');bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'BossFidelity.blend'));bpy.ops.render.render(write_still=True)
print('BOSS_FIDELITY',json.dumps(report))
