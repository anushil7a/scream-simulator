"""Execute actual grounding decision lines, not native raycast/physics."""
from pathlib import Path
import subprocess,tempfile
R=Path(__file__).resolve().parents[1];s=(R/'src/ServerScriptService/World.luau').read_text();a=s.index('local heightLimit=');b=s.index(' then',a)
code='''local checks=0
local function test(map,y,gap,want)
 local Config={CityLayout={MapId=map},MapMax={Y=220}}
 local bot={root={Position={Y=y}}}
'''+s[a:b]+''' then assert(want,'unexpected recovery') else assert(not want,'missing recovery') end
 checks+=1
end
for _,y in ipairs({3,19,35,67}) do test('Map10',y,3,false) end
test('Map10',35,99,true);test('Map10',35,1,true);test('Map10',-4,3,true);test('Map10',221,3,true)
test('CompactCity',35,3,true);test('CompactCity',3,3,false)
print('PASS '..checks..' actual grounding decision checks')
'''
bootstrap=(R/'src/ServerScriptService/Bootstrap.server.luau').read_text()
a=bootstrap.index('   local center=Vector3.new(r.Position.X,bot.trainingSurfaceY,r.Position.Z)')
b=bootstrap.index('   c:SetAttribute("TrainingStrikeAt",cueUntil)',a)
code+=r'''
local seen
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z} end}
local Instance={new=function() seen={};return seen end}
local Enum={PartType={Cylinder="Cylinder"},Material={Neon="Neon"}}
local Color3={fromRGB=function(...)return {...} end}
local transform={__mul=function(a)return a end}
local CFrame={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},transform) end,Angles=function()return {}end}
local workspace={GetServerTimeNow=function()return 20 end}
local practice=false
local game={GetService=function(_,name)
 assert(name=="Debris")
 return {AddItem=function(_,part,t)assert(part==seen and t==1.6)end}
end}
local TrainingRules={Windup=1.1,StrikeRadius=4}
local now=0
local function train(ground)
 local r={Position={X=5,Y=(ground or 0)+3,Z=-8}}
 local model={SetAttribute=function(self,key,value) self[key]=value end}
 local bot={trainingSurfaceY=(ground or 0)+.26,model=model}
 local c={SetAttribute=function()end}
'''+bootstrap[a:b]+r'''
 assert(math.abs(seen.CFrame.Y-(ground or 0)-.33)<.0001 and seen.CFrame.X==5 and seen.CFrame.Z==-8,'Dodge warning is buried or misplaced')
 assert(seen.CanCollide==false and seen.CanTouch==false and seen.CanQuery==false,'Training warning interferes with gameplay')
 assert(model.TrainingWindupEnds==bot.strike.cueUntil,'Body and floor warnings disagree on timing')
end
train(nil);train(16);train(32);train(64)
print('PASS active trainer warning on flat and elevated pads')
'''
with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',prefix='tmp_ground_',delete=False) as f:f.write(code);p=Path(f.name)
try:subprocess.run(['luau',str(p)],check=True)
finally:p.unlink()
