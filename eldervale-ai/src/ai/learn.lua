-- Small online Naive Bayes classifier. A guess needs a known entity on the map.
-- Only direct in-game observations are training labels. Suggestions never train the model.
local P=Party
local A=P.AI
local M=P.store
local learned=M.examples or {}
M.examples=learned
local seeds={
  hunt={"kill dragons","defeat creatures","hunt beasts","eliminate enemies","slay rats",
    "destroy monsters","clear the cave of wolves","exterminate undead","vanquish the beasts","kill orcs for me"},
  talk={"speak with the keeper","talk to the guard","visit the mayor","ask the captain",
    "report back to me","find the messenger","return to the guard","contact the priest","meet the wizard"},
  interact={"press the red button","activate a shrine","touch the crystal","pull the lever","push the switch","touch the statue","click on the altar","use the pedestal"},
  skip={"give me money","collect and bring items","purchase gold","take the boat","pay the fee",
    "enter the portal","buy or sell items","deliver a package","open the chest","find an item"}
}
local categories={"hunt","talk","interact","skip"}
local function features(text)
  local v={}
  for w in text:lower():gmatch("[a-z]+") do if #w>=3 and #w<=24 and w~="the" and w~="and" then v[w]=true end end
  return v
end
local function hash(s)
  local v=11
  for i=1,#s do v=(v*31+s:byte(i))%2147483647 end
  return tostring(v)
end
function A.teach(kind,line)
  if not seeds[kind] or not line or #line>512 then return end
  local id=hash(line:lower():gsub("%d+","#"))
  for _,row in ipairs(learned) do if row.id==id then return end end
  table.insert(learned,{id=id,v=features(line),k=kind})
  if #learned>96 then table.remove(learned,1) end
end
function A.infer(line)
  local models,words={},{}
  local function fit(k,v)
    local m=models[k]
    for w in pairs(v) do m[w]=(m[w] or 0)+1;m.total=m.total+1;words[w]=true end
  end
  for k,lines in pairs(seeds) do
    models[k]={total=0}
    for _,s in ipairs(lines) do fit(k,features(s)) end
  end
  for _,row in ipairs(learned) do if models[row.k] then fit(row.k,row.v) end end
  local vocabulary=0
  for _ in pairs(words) do vocabulary=vocabulary+1 end
  local v=features(line)
  local top,best,nextScore=nil,-1e9,-1e9
  for _,k in ipairs(categories) do
    local score,m=0,models[k]
    for w in pairs(v) do
      if words[w] then score=score+math.log(((m[w] or 0)+0.35)/(m.total+0.35*vocabulary)) end
    end
    if score>best then top,nextScore,best=k,best,score elseif score>nextScore then nextScore=score end
  end
  if best-nextScore>1.12 and top~="skip" then return top end
end
