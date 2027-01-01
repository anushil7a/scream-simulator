"""Actual contact renderer, frozen-base differential and pool lifecycle; no native/GPU claim."""
from pathlib import Path
import argparse
import subprocess
import tempfile
import beam_silhouette as support

ROOT = Path(__file__).resolve().parents[1]
VISUAL = ROOT / 'src/StarterPlayer/StarterPlayerScripts/BeamVisuals.luau'
# Published Map 10 renderer contains the milestone silhouettes and contact curve.
BASE = '0f0ddbe2c8aa788cdb4499d77fa17a62f855fe83'
ENV = """
local clock=20;local os={clock=function()return clock end}
local function typeof(v)return getmetatable(v)==V and 'Vector3' or type(v)end
"""


def fixture(source, checks):
    previous = support.CHECKS
    support.CHECKS = ''
    try:
        body = support.fixture(source)
    finally:
        support.CHECKS = previous
    anchor = "local StyleSource=require('../src/ReplicatedStorage/Shared/BeamStyle')"
    assert body.count(anchor) == 1
    return body.replace(anchor, ENV + anchor) + checks


CHECKS = r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local function near(a,b)return math.abs(a-b)<.000001 end
local function vector(a,b)return a and b and a.X==b.X and a.Y==b.Y and a.Z==b.Z end
local function equal(a,b)
 if a==b then return true end
 if type(a)~='table' then return a==b end
 if a.X~=nil then return vector(a,b) end
 if a.R~=nil then return a.R==b.R and a.G==b.G and a.B==b.B end
 return (not a.Position and not b.Position or vector(a.Position,b.Position)) and (not a.Target and not b.Target or vector(a.Target,b.Target)) and vector(a.RightVector,b.RightVector) and vector(a.UpVector,b.UpVector)
end
local function unchanged(a,b,highSpec,lensAlpha,motif,age)
 check(#a==#b,'Original beam geometry count changed')
 for i,p in ipairs(a)do
  local collarEnd=highSpec and 5+highSpec.rings*10 or 0
  local ribbonEnd=highSpec and collarEnd+highSpec.strands*12 or 0
  local support=highSpec and i>15 and i<=collarEnd
  local ribbon=highSpec and i>collarEnd and i<=ribbonEnd
  local spark=highSpec and i>ribbonEnd
  local ringEnd=motif and 5+motif.rings*10 or 0
  local strandEnd=motif and ringEnd+motif.strands*12 or 0
  local subduedRing=motif and motif.tier>=4 and motif.tier<=7 and i>5 and i<=ringEnd
  local arc=motif and motif.tier>=4 and motif.tier<=9 and i>ringEnd and i<=strandEnd
  local bolt=motif and motif.tier>=4 and i>strandEnd and i<=strandEnd+motif.sparks
  for _,key in ipairs({'Name','Anchored','CanCollide','CanTouch','CanQuery','CastShadow','Material','TopSurface','BottomSurface','Shape','Size','CFrame','Color','Transparency','Parent'})do
   local styled=highSpec and i<=2 and key=='Transparency' or (support or ribbon or spark) and (key=='Material' or key=='Transparency') or (support or ribbon) and key=='Color'
   if lensAlpha and i==4 and key=='Transparency' then
    check(b[i].Transparency==lensAlpha,lensAlpha==.86 and 'Confirmed hit did not fade the endpoint lens' or 'Idle termination lens obscures the target')
   elseif lensAlpha and i==4 and key=='Size' then
    local diameter=math.min(b[3].Size.Y/.25*.32,7*.17,40*.06)
    check(near(b[i].Size.Y,diameter) and near(b[i].Size.Z,diameter) and near(b[i].Size.X,math.min(40*.12,diameter*3)),'Unexpected endpoint lens size')
   elseif lensAlpha and i==4 and key=='CFrame' then
    check(equal(p.CFrame.Target,b[i].CFrame.Target) and near(b[i].CFrame.Position.Z,b[i].CFrame.Target.Z-b[i].Size.X*.5),'Endpoint lens was moved off the beam')
   elseif motif and i>5 and i<=ringEnd and key=='Transparency' then
    local travel=((age or .6)*(.6+motif.tier*.025)+math.ceil((i-5)/10)/motif.rings)%1
    local base=(subduedRing or support) and .6+travel*.25 or .26+travel*.32
    check(near(b[i].Transparency,1-(1-base)*math.sqrt(math.sin(travel*math.pi))),'Collar fade changed')
   elseif subduedRing and (key=='Color' or key=='Transparency' or key=='Material' or key=='Size' or key=='CFrame') then
    check(b[i].Material==Enum.Material.SmoothPlastic and b[i].Size.Y==.1 and b[i].Size.Z==.1 and b[i].Transparency>=.6,'Mid-tier collar regained bright outer envelope')
   elseif arc and (key=='Color' or key=='Transparency' or key=='Size' or key=='CFrame') then
    check(b[i].Size.Y>0 and b[i].Size.Y<=.37 and b[i].Size.Y==b[i].Size.Z and b[i].Transparency>=.10 and b[i].Transparency<=.39,'Lightning exceeded stroke budget')
   elseif arc and motif.tier==6 and key=='Material' then
    check(p.Material==Enum.Material.Neon and b[i].Material==Enum.Material.SmoothPlastic,'Solar strand material changed outside its intended transition')
   elseif bolt and (key=='CFrame' or key=='Size' or key=='Transparency') then
    local tip=(i-strandEnd)%2==0
    local maximum=(.08+motif.tier*.006)*(tip and .66 or 1)
    check(near(b[i].Transparency,(motif.tier>=8 and .55 or .3)+(tip and .1 or 0)),'Branch fade lost')
    check(b[i].Size.Y>=maximum*.699 and b[i].Size.Y<=maximum+.0001 and near(b[i].Size.Z,b[i].Size.Y),'Branch thickness changed')
   elseif motif and i>=6 and i<=5+motif.rings*10+motif.strands*12 and key=='Size' and not support then
    if ribbon and highSpec.tier==10 then
     check(b[i].Size.Y==b[i].Size.Z and b[i].Size.Y>=.19 and b[i].Size.Y<=.42,'Galactic rail outside its thickness budget')
    else
     check(near(p.Size.Y,b[i].Size.Y) and near(p.Size.Z,b[i].Size.Z),'Original collar or strand thickness changed')
    end
   elseif motif and i>=6 and i<=5+motif.rings*10+motif.strands*12 and (key=='CFrame' or key=='Size') then
    -- Motifs change only the endpoints and segment lengths. The tier oracle checks the exact shape.
   elseif support and key=='Size' then check(p.Size.X==b[i].Size.X,'Original supporting collar length changed')
   elseif not styled then check(equal(p[key],b[i][key]),'Original beam property changed: '..i..' '..key)end
  end
 end
end
local function create(level,reduced,width)
 local r=Visuals.Create();Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,width or 7,color,level or 100,reduced or false);return r
end
local function spokes(parts,anchor,count,extent,inner,backingThickness,coreThickness)
 check(#parts==count*2,'Contact stroke count changed')
 for i=1,count do
  local angle=(i-.5)*math.pi*2/count;local x,y=math.cos(angle),math.sin(angle)
  for layer=1,2 do
   local p=parts[(i-1)*2+layer];local finish=p.CFrame.Target;local start=p.CFrame.Position*2-finish
   local depth=layer==1 and .7 or .82;local thickness=layer==1 and (backingThickness or .18) or (coreThickness or .1)
   check(near(p.Size.Y,thickness) and near(p.Size.Z,thickness),'Contact stroke thickness mismatch')
   check(near(start.X-anchor.X,x*inner) and near(start.Y-anchor.Y,y*inner),'Contact stroke lost open center')
   check(near(finish.X-anchor.X,x*extent) and near(finish.Y-anchor.Y,y*extent),'Contact stroke not radial/outward')
   check(inner>0 and extent>inner and near(p.Size.X,extent-inner),'Contact stroke collapsed or crossed center')
   check(near(start.Z,anchor.Z-depth) and near(finish.Z,anchor.Z-depth),'Contact stroke left target front plane')
   -- Modeled torso half-depth only; actual visibility is a separate native check.
   check(math.min(anchor.Z-start.Z,anchor.Z-finish.Z)-thickness*.5>.5,'Contact stroke buried in half-stud target depth')
  end
 end
end
-- Compare ordinary/distance rendering against the historical oracle.
-- Quiet geometry has its own silhouette oracle; compare before/after contact here.
for _,level in ipairs({1,9,10,19,20,29,30,39,40,49,50,59,60,69,70,79,80,89,90,99,100})do
 for _,tint in ipairs({color,Color3.fromRGB(35,150,105),Color3.fromRGB(85,60,225)})do
  for _,mode in ipairs({{false,0},{true,0},{false,111},{false,181}})do
   local old=Baseline.Create();local r=create(level)
   Baseline.Update(old,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
   Visuals.Update(r,Vector3.zero,Vector3.zAxis,40,7,tint,level,false)
   local time=clock+.6;local viewer=vec(0,0,mode[2])
   local highSpec=level>=80 and not mode[1] and mode[2]==0 and StyleSource.Detail(level,false,0) or nil
   Baseline.Animate(old,time,viewer,mode[1]);Visuals.Animate(r,time,viewer,mode[1])
   local regular=not mode[1] and mode[2]==0
   local motif=regular and StyleSource.Detail(level,false,0) or nil
   local reference=old.parts
   local sonicDetail=motif and (motif.waveSegments or motif.forkSegments)
   if sonicDetail then
    -- Only decoration changed in this mode. Keep the five original shaft pieces
    -- under the frozen oracle and verify the new waves stay put after contact.
    unchanged(table.move(reference,1,5,1,{}),table.move(r.parts,1,5,1,{}),nil,.58,nil)
    motif=nil
   end
   if mode[1] or sonicDetail then
    reference={}
    for i,part in ipairs(r.parts)do reference[i]=table.clone(part) end
   end
   unchanged(reference,r.parts,highSpec,regular and .58,motif);check(#r.contact.parts==0,'Endpoint alone produced contact')
   local decor={}
   for i=6,#r.parts do decor[i]=table.clone(r.parts[i]) end
   check(Visuals.Contact(r,vec(2,1,24),time,level),'Valid contact rejected')
   Visuals.Animate(r,time,viewer,mode[1]);unchanged(reference,r.parts,highSpec,regular and .86,motif)
   for i=6,#r.parts do
    for _,key in ipairs({'CFrame','Size','Color','Transparency','Material'}) do
     check(equal(decor[i][key],r.parts[i][key]),'Contact displaced or recolored the beam decoration')
    end
   end
   check(#r.contact.parts==(mode[2]>180 and 0 or (mode[1] or mode[2]>110) and 8 or 16),'Contact complexity changed')
   Baseline.Destroy(old);Visuals.Destroy(r)
  end
 end
end
Baseline.Clear();Visuals.Clear()
-- A discharge must change its bend over time. Rotation of a rigid spoke cannot
-- change the elbow's depth and distance to the shaft in beam-local space.
for _,level in ipairs({40,50,60,70,80,90,100}) do
 local spec=StyleSource.Detail(level,false,0)
 local first=6+spec.rings*10+spec.strands*12
 local r=create(level)
 Visuals.Update(r,Vector3.zero,Vector3.zAxis,30,5,color,level,false)
 local samples={}
 for step=0,30 do
  Visuals.Animate(r,r.born+step/30,Vector3.zero,false)
  if level==50 then
   local rays={}
   for ray=0,2 do
    local elbow=r.parts[first+ray*2].CFrame.Target
    local tip=r.parts[first+ray*2+1].CFrame.Target
    rays[ray+1]=vec(elbow.X,elbow.Y,0).Unit
    check(tip.Z>30*.8 and tip.Z<30*.9 and near(tip.Z,r.parts[first+1].CFrame.Target.Z),
     'Supernova rays must meet at one depth before the endpoint')
   end
   check((rays[1]+rays[2]+rays[3]).Magnitude<.001,'Supernova rays lost their three-way radial spread')
  elseif level==70 then
   local centers={}
   for pair=0,1 do
    local left=r.parts[first+pair*4].CFrame.Target
    local right=r.parts[first+pair*4+2].CFrame.Target
    check(near(left.Z,right.Z) and near(left.X,-right.X) and near(left.Y,-right.Y),
     'Prism pulse lost its opposing pair')
    centers[pair+1]=left.Z
   end
   check(centers[2]-centers[1]>30*.15,'Prism pulse pairs merged in flight')
  end
  for slot=first,first+spec.sparks-1,2 do
   local a,b=r.parts[slot],r.parts[slot+1]
   local foot=a.CFrame.Position*2-a.CFrame.Target
   local joint=a.CFrame.Target
   local tip=b.CFrame.Target
   local radius=math.sqrt(joint.X^2+joint.Y^2)
   check((b.CFrame.Position*2-tip-joint).Magnitude<.00001 and foot.Z<joint.Z and joint.Z<tip.Z,'Branch legs lost their common moving elbow')
   check(radius<=r.artWidth*.225+.00001 and radius>math.sqrt(foot.X^2+foot.Y^2) and radius>math.sqrt(tip.X^2+tip.Y^2)
    and tip.Z<=30 and foot.Z>=0,'Branch escaped its near-shaft envelope')
   local sample=samples[slot]
   if not sample then sample={radius,radius,joint.Z-foot.Z,joint.Z-foot.Z,a.Size.Y,a.Size.Y};samples[slot]=sample end
   sample[1]=math.min(sample[1],radius);sample[2]=math.max(sample[2],radius)
   sample[5]=math.min(sample[5],a.Size.Y);sample[6]=math.max(sample[6],a.Size.Y)
   sample[3]=math.min(sample[3],joint.Z-foot.Z);sample[4]=math.max(sample[4],joint.Z-foot.Z)
  end
 end
 for _,s in pairs(samples) do
  check(s[2]-s[1]>.12 and s[4]-s[3]>.12,'Lightning just rotates or slides a fixed branch')
  check(s[6]-s[5]>.005,"Branch stroke stayed static")
 end
 Visuals.Destroy(r)
end
Visuals.Clear()
local uninitialized=Visuals.Create();check(not Visuals.Contact(uninitialized,Vector3.zero,clock),'Uninitialized contact accepted');Visuals.Destroy(uninitialized)
local r=create();local anchor=vec(2,1,24)
for _,bad in ipairs({'bad',{},vec(0/0,0,0),vec(0,math.huge,0),vec(0,0,-math.huge),vec(math.huge,0,0),vec(0,0/0,0),vec(0,0,0/0),vec(181,0,0)})do
 check(not Visuals.Contact(r,bad,clock),'Malformed/out-of-range position accepted')
end
check(not Visuals.Contact(r,nil,clock),'Missing position accepted')
for _,bad in ipairs({'bad',0/0,math.huge,-math.huge})do check(not Visuals.Contact(r,anchor,bad),'Invalid contact clock accepted')end
check(not Visuals.Contact(r,anchor,nil),'Missing contact clock accepted')
check(not r.contactPosition and not r.nextContact and #r.contact.parts==0,'Rejected input mutated contact')
check(Visuals.Contact(r,anchor,clock,7),'Initial contact rejected')
Visuals.Animate(r,clock,Vector3.zero,false)
check(#r.contact.parts==16 and r.contactPosition==anchor,'Regular contact missing')
local function sameColor(a,b)return a and b and near(a.R,b.R) and near(a.G,b.G) and near(a.B,b.B) end
local white=Color3.fromRGB(245,252,255)
local backing,core=r.contact.parts[1],r.contact.parts[2]
check(backing.Material==Enum.Material.SmoothPlastic and core.Material==Enum.Material.Neon and near(backing.Size.Y,.2) and near(core.Size.Y,.12),'Contact hierarchy changed')
spokes(r.contact.parts,anchor,8,1.65,1.65*.52,.2,.12)
check(near(backing.Transparency,.1) and near(core.Transparency,.05),'Contact initial alpha changed')
check(sameColor(core.Color,color:Lerp(white,.75)),'Contact onset hot core missing')
for _,p in ipairs(r.contact.parts)do check(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch and not p.CastShadow,'Contact gained physics')end
local ending=clock+.28;local nextContact=clock+.4
for _,offset in ipairs({-.1,.01,.15,.279})do
 check(not Visuals.Contact(r,vec(4,3,30),clock+offset,8),'Rate limit accepted repeated/backward contact')
 check(r.contactBorn==clock and r.nextContact==nextContact and r.contactPosition==anchor,'Repeated contact extended/replaced pulse')
end
Visuals.Animate(r,clock+.14,Vector3.zero,false)
local midEase=1-.5^3;local midExtent=1.65+midEase*.75;local midInner=midExtent*(.52+midEase*.24)
spokes(r.contact.parts,anchor,8,midExtent,midInner,.16,.085)
check(near(r.contact.parts[1].Transparency,.1+.25*.82) and near(r.contact.parts[2].Transparency,.05+.25*.9),'Contact decay alpha mismatch')
check(sameColor(r.contact.parts[2].Color,color:Lerp(white,.2+.55*.25)),'Contact core failed to cool toward beam tint')
Visuals.Animate(r,ending-.000001,Vector3.zero,false);check(#r.contact.parts==16,'Contact expired early')
check(r.contact.parts[1].Size.Y<.13 and r.contact.parts[2].Size.Y<.06 and r.contact.parts[1].Transparency>.9 and r.contact.parts[2].Transparency>.94,'Contact tail did not taper/fade')
Visuals.Animate(r,ending,Vector3.zero,false);check(#r.contact.parts==0 and not r.contactPosition,'Contact TTL boundary retained pulse')
check(not Visuals.Contact(r,anchor,nextContact-.000001),'Contact cooldown ended early')
check(Visuals.Contact(r,anchor,nextContact,9),'Contact cooldown boundary rejected')
Visuals.Animate(r,nextContact,Vector3.zero,false,false);check(#r.contact.parts==0 and not r.contactPosition,'Blocked contact retained')
Visuals.Animate(r,nextContact+.01,Vector3.zero,false,true);check(#r.contact.parts==0,'Unblock replayed contact')
Visuals.Destroy(r);check(not Visuals.Contact(r,anchor,clock+1),'Destroyed rig accepted contact');Visuals.Destroy(r)
-- Quiet/far/OS comfort stay static; rig updates cannot drag a target-anchored cue.
for _,mode in ipairs({{true,0,false,false},{false,111,false,false},{false,0,true,false},{false,0,false,true}})do
 r=create(100,mode[4]);check(Visuals.Contact(r,anchor,clock,11),'Quiet contact rejected')
 local viewer=vec(0,0,mode[2]);Visuals.Animate(r,clock,viewer,mode[1],true,mode[3])
 check(#r.contact.parts==8,'Quiet/far contact budget changed')
 spokes(r.contact.parts,anchor,4,1.8,1.8*.72,.18,.1)
 local before={};for i,p in ipairs(r.contact.parts)do before[i]={Size=p.Size,CFrame=p.CFrame,Transparency=p.Transparency,Color=p.Color}end
 Visuals.Update(r,vec(2,3,4),Vector3.yAxis,20,7,color,100,mode[4])
 if mode[2]>0 then viewer=vec(2,3,mode[2]+4) end
 Visuals.Animate(r,clock+.15,viewer,mode[1],true,mode[3])
 for i,p in ipairs(r.contact.parts)do
  check(equal(before[i].Size,p.Size) and equal(before[i].CFrame,p.CFrame) and equal(before[i].Color,p.Color) and before[i].Transparency==p.Transparency,'Quiet contact moved/flashed after aim update')
 end
 Visuals.Animate(r,clock+.28,viewer,mode[1],true,mode[3]);check(#r.contact.parts==0,'Quiet TTL retained')
 Visuals.Destroy(r)
end
r=create();check(Visuals.Contact(r,anchor,clock,12),'Switch contact rejected');Visuals.Animate(r,clock,Vector3.zero,false)
Visuals.Animate(r,clock+.05,Vector3.zero,true);check(#r.contact.parts==8,'Reduced switch retained regular strokes')
Visuals.Animate(r,clock+.1,vec(0,0,181),false);check(#r.parts==0 and #r.contact.parts==0,'Cull retained core/contact parts')
Visuals.Animate(r,clock+.15,Vector3.zero,false);check(#r.contact.parts==0 and not r.contactPosition,'Cull replayed old contact')
Visuals.Destroy(r);Visuals.Clear()
local edge=create();check(Visuals.Contact(edge,vec(180,0,0),clock),'Draw-distance contact boundary rejected');Visuals.Destroy(edge);Visuals.Clear()
-- Rendering pressure preserves the independent core, detail and confirmed-hit budgets.
local rigs={}
local function audit(coreCount)
 local seen={};local active,detail,contact=0,0,0
 for _,rig in ipairs(rigs)do
  check(#rig.parts>=coreCount,'Contact pressure starved beam core')
  detail+=math.max(0,#rig.parts-coreCount);contact+=#rig.contact.parts
  for _,parts in ipairs({rig.parts,rig.contact.parts})do for _,p in ipairs(parts)do
   check(not seen[p] and not p.dead and p.Parent==workspace,'Duplicate/stale contact pool part');seen[p]=true;active+=1
   check(p.Material==Enum.Material.Neon or p.Material==Enum.Material.SmoothPlastic,'Pooled material uninitialized')
  end end
 end
 local allocated,cached=Visuals.Budget()
 check(allocated<=512 and allocated==made-dead and active+cached==allocated,'Contact pool cap/accounting leaked')
 check(detail<=376 and contact<=16,'Detail/contact exceeded reserved allowances')
 return active,detail,contact
end
for i=1,24 do rigs[i]=create();check(Visuals.Contact(rigs[i],anchor,clock,i),'Crowded contact rejected');Visuals.Animate(rigs[i],clock,Vector3.zero,false)end
local peak=Visuals.Budget();local active,detail,contact=audit(5)
check(peak==512 and active==512 and detail==376 and contact==16,'Confirmed hit reserve unavailable under full detail pressure')
local extra=create();Visuals.Animate(extra,clock,Vector3.zero,false)
check(#extra.parts==0 and Visuals.Budget()==512,'Global contact pool cap exceeded');Visuals.Destroy(extra)
for cycle=1,4 do
 clock+=.5
 for _,rig in ipairs(rigs)do check(Visuals.Contact(rig,anchor,clock),'Reused crowded contact rejected');Visuals.Animate(rig,clock,Vector3.zero,true)end
 audit(4)
 for _,rig in ipairs(rigs)do Visuals.Animate(rig,clock+.02,vec(0,0,111),false)end;audit(4)
 for _,rig in ipairs(rigs)do Visuals.Animate(rig,clock+.04,vec(0,0,181),false)end
 local n,cached=Visuals.Budget();check(n==cached and n==peak,'Culled contact pool leaked/grew')
 for _,rig in ipairs(rigs)do Visuals.Animate(rig,clock+.06,Vector3.zero,false)end
 active,detail,contact=audit(5);check(active==496 and detail==376 and contact==0,'Released detail did not return or culled contact replayed')
end
for _,rig in ipairs(rigs)do Visuals.Destroy(rig)end
local n,cached=Visuals.Budget();check(n==cached,'Destroy orphaned contact parts')
Visuals.Clear();check(Visuals.Budget()==0 and made==dead,'Clear leaked contact parts');Visuals.Clear()
print('PASS',checks,'actual contact/base-property/pool checks; vector and orientation doubles, no native rendering')
'''


def run(source, baseline, expected=None):
    baseline = baseline.replace('require(game:GetService("ReplicatedStorage").Shared.BeamStyle)', 'StyleSource')
    body = fixture(source, '\nlocal Baseline=(function()\n' + baseline + '\nend)()\n' + CHECKS)
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', suffix='.luau', prefix='tmp_contact_', dir=ROOT / 'tests', delete=False) as f:
        path = Path(f.name)
        f.write(body)
    try:
        result = subprocess.run(['luau', str(path)], cwd=ROOT, capture_output=True, text=True, timeout=30)
    finally:
        path.unlink()
    output = result.stdout + result.stderr
    if expected:
        assert result.returncode and expected in output, output
        print('PASS control:', expected)
    else:
        assert result.returncode == 0, output
        print(output.strip())


def tier_dimensions(baseline):
    # Keep the frozen contact oracle and change only its shaft dimensions for the new tier rule.
    old_radius = 'width*(.24+tier*.012)*Style.WidthScale(rig.level,quiet or distance>Style.FarDistance)'
    assert baseline.count(old_radius) == baseline.count('radius*(detailed and .10 or .28)') == 1
    baseline = baseline.replace(old_radius, '1.25*1.3^tier*((quiet or distance>Style.FarDistance) and .25 or .4)')
    baseline = baseline.replace('radius*(detailed and .10 or .28)', 'radius*(detailed and .25 or .28)')
    return baseline


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--negative-controls', action='store_true')
    args = parser.parse_args()
    source = VISUAL.read_text(encoding='utf-8-sig')
    baseline = subprocess.check_output(['git', 'show', BASE + ':src/StarterPlayer/StarterPlayerScripts/BeamVisuals.luau'], cwd=ROOT, text=True)
    style = subprocess.check_output(['git', 'show', BASE + ':src/ReplicatedStorage/Shared/BeamStyle.luau'], cwd=ROOT, text=True)
    baseline = 'local StyleSource=(function()\n' + style + '\nend)()\n' + baseline
    baseline = tier_dimensions(baseline)
    run(source, baseline)
    if args.negative_controls:
        cases = [
            ('(.85+.15*math.sin(drift+.8))','.85','Branch stroke stayed static'),
            ('drift=age*5.2+bolt*2.4', 'drift=bolt*2.4', 'Lightning just rotates or slides a fixed branch'),
            ('bolt*2*math.pi/bolts', 'bolt*math.pi/bolts', 'Supernova rays lost their three-way radial spread'),
            ('(bolt-1)*math.pi+pair*math.pi*.5', '(bolt-1)*math.pi*.5+pair*math.pi*.5', 'Prism pulse lost its opposing pair'),
            ('width*(.17+.055*math.sin(drift+.8))', 'width*(.55+.10*math.sin(drift+.8))', 'Branch escaped its near-shaft envelope'),
            ('line(rig,elbow,tip,weight*.66,color,alpha+.1,material)', 'line(rig,foot,tip,weight*.66,color,alpha+.1,material)', 'Branch legs lost their common moving elbow'),
            ('detailed and 1.35 or 1.65', 'detailed and 1.36 or 1.65', 'Original beam property changed'),
            ('now<(rig.nextContact or -math.huge)', 'false', 'Rate limit accepted'),
            ('now>=rig.contactBorn+.28', 'now>rig.contactBorn+.28', 'Contact TTL boundary'),
            ('n~=n or math.abs(n)==math.huge', 'math.abs(n)==math.huge', 'Malformed/out-of-range position accepted'),
            ('contactAllowed==false', 'false', 'Blocked contact retained'),
            ('local quiet=reduced or rig.reduced or contactReduced', 'local quiet=reduced or rig.reduced', 'Quiet/far contact budget'),
            ('local contactDir=rig.contactDirection', 'local contactDir=dir', 'Quiet contact moved/flashed'),
            ('local coreLimit,contactLimit=24*5,16', 'local coreLimit,contactLimit=24*5,0', 'Contact complexity changed'),
            ('detail=Style.MaxParts-coreLimit-contactLimit', 'detail=Style.MaxParts-coreLimit', 'Contact pressure starved beam core'),
            ('partKind[part]=nil;inUse[kind]-=1', 'partKind[part]=nil', 'Contact complexity changed'),
            ('suppressSecondary and .95 or rig.contactPosition and .86 or .58', 'suppressSecondary and .95 or .58', 'Confirmed hit did not fade the endpoint lens'),
            ('for _,part in ipairs(rig.contact.parts) do release(part) end', 'for _,part in ipairs(rig.contact.parts) do end', 'Contact complexity changed'),
            ('local from=center+radial*inner;local to=center+radial*extent', 'local from=center;local to=center+radial*extent', 'Contact stroke lost open center'),
            ('local to=center+radial*extent', 'local to=center-radial*extent', 'Contact stroke not radial/outward'),
            ('rig.contactPosition-contactDir*.7', 'rig.contactPosition-contactDir*.4', 'Contact stroke left target front plane'),
            ('local ease=1-(1-progress)^3', 'local ease=progress', 'Contact stroke lost open center'),
            ('color:Lerp(white,quietContact and .3 or .2+.55*heat)', 'color:Lerp(white,.3)', 'Contact onset hot core missing'),
            ('quietContact and .18 or .2-.08*progress', '.18', 'Contact hierarchy changed'),
            ('quietContact and .1 or .12-.07*progress', '.1', 'Contact hierarchy changed'),
            ('local fade=progress*progress', 'local fade=progress', 'Contact decay alpha mismatch'),
            ('quietContact and .15 or .1+fade*.82', '.1+fade*.82', 'Quiet contact moved/flashed after aim update'),
        ]
        for old, new, expected in cases:
            assert source.count(old) == 1, old
            run(source.replace(old, new), baseline, expected)


if __name__ == '__main__':
    main()
