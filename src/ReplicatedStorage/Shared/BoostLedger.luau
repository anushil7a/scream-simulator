-- Pure purchase transactions; receipt IDs are never evicted. Fail closed at cap.
local Ledger={Duration=1800,ReceiptLimit=8000,MaxExpiry=100000000000}
local function integer(n,maximum)
 return type(n)=="number" and n>=0 and n<=maximum and n==math.floor(n)
end
local function identifier(id)
 return type(id)=="string" and #id>0 and #id<=128 and utf8.len(id)~=nil
end
-- nil is a new key. Sparse legacy sections are valid, but never repair a
-- present field by dropping history, guessing its meaning or clamping value.
function Ledger.Normalize(raw)
 local d={inventory={xp=0,coins=0},ends={xp=0,coins=0},receipts={},operations={}}
 if raw==nil then return d end
 if type(raw)~="table" or next(raw)==nil then return nil end
 for section,entries in pairs(raw) do
  if not d[section] or type(entries)~="table" then return nil end
  for key,value in pairs(entries) do
   if section=="receipts" then
    if not identifier(key) or value~=true then return nil end
   elseif section=="operations" then
    if not identifier(key) or not integer(value,Ledger.MaxExpiry) then return nil end
   elseif (key~="xp" and key~="coins") or not integer(value,section=="inventory" and 1000000 or Ledger.MaxExpiry) then
    return nil
   end
   d[section][key]=value
  end
 end
 return d
end
function Ledger.Grant(raw,receipt,kind)
 local d=Ledger.Normalize(raw)
 if not d then return nil,"incompatible" end
 if not identifier(receipt) or d.inventory[kind]==nil then return nil,"invalid" end
 if d.receipts[receipt] then return d,"duplicate" end
 local count=0;for _ in pairs(d.receipts) do count+=1 end
 if count>=Ledger.ReceiptLimit or d.inventory[kind]>=1000000 then return nil,"capacity" end
 d.receipts[receipt]=true;d.inventory[kind]+=1
 return d,"granted"
end
-- New purchases activate in the same atomic write that records their receipt.
-- Legacy inventory/receipts remain untouched; replay never restarts an expired boost.
function Ledger.GrantActive(raw,receipt,kind,now)
 local d=Ledger.Normalize(raw)
 if not d then return nil,"incompatible" end
 if not identifier(receipt) or d.inventory[kind]==nil then return nil,"invalid" end
 if d.receipts[receipt] then return d,"duplicate" end
 if type(now)~="number" or now~=now or now<0 or now>Ledger.MaxExpiry-Ledger.Duration then return nil,"invalid" end
 local count=0;for _ in pairs(d.receipts) do count+=1 end
 local ends=math.max(math.floor(now),d.ends[kind])+Ledger.Duration
 if count>=Ledger.ReceiptLimit or ends>Ledger.MaxExpiry then return nil,"capacity" end
 d.receipts[receipt]=true;d.ends[kind]=ends
 return d,"activated"
end
function Ledger.Activate(raw,kind,operation,started,now)
 local d=Ledger.Normalize(raw)
 if not d then return nil,"incompatible" end
 if d.inventory[kind]==nil or not identifier(operation) or not integer(now,Ledger.MaxExpiry)
  or not integer(started,Ledger.MaxExpiry) or now-started>60 or now<started then return nil,"invalid" end
 if d.operations[operation] then return d,"duplicate" end
 for id,expires in pairs(d.operations) do if now>=expires then d.operations[id]=nil end end
 if d.inventory[kind]<1 then return nil,"empty" end
 -- A saved token must always buy its
 -- full duration, including when layered on a long-running boost.
 local expires=math.max(now,d.ends[kind])+Ledger.Duration
 if expires>Ledger.MaxExpiry then return nil,"capacity" end
 d.inventory[kind]-=1;d.ends[kind]=expires
 d.operations[operation]=now+120
 return d,"activated"
end
function Ledger.Multiplier(d,kind,now)
 return d and d.ends and type(d.ends[kind])=="number" and now<d.ends[kind] and 2 or 1
end
return Ledger
