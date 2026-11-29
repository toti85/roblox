-- OOLEGEND HUB v0.3 - client-side prototype, no lock/permission bypass.
-- Public server ranking is by occupancy/ping, not Brainrot wealth.
local Players = game:GetService('Players')
local Http = game:GetService('HttpService')
local Teleport = game:GetService('TeleportService')
local PPS = game:GetService('ProximityPromptService')
local UIS = game:GetService('UserInputService')
local p = Players.LocalPlayer
if not p then return end
local pg = p:WaitForChild('PlayerGui')
local old = pg:FindFirstChild('OOLEGEND_HUB'); if old then old:Destroy() end
local gui = Instance.new('ScreenGui'); gui.Name='OOLEGEND_HUB'; gui.ResetOnSpawn=false; gui.Parent=pg
local green=Color3.fromRGB(90,240,142); local bg=Color3.fromRGB(20,24,27)
local function make(kind,parent,props)
 local o=Instance.new(kind); for k,v in pairs(props or {}) do o[k]=v end; o.Parent=parent; return o
end
local panel=make('Frame',gui,{Size=UDim2.new(0.88,0,0.78,0),Position=UDim2.fromScale(.06,.1),BackgroundColor3=bg,ClipsDescendants=true})
make('UISizeConstraint',panel,{MaxSize=Vector2.new(530,560),MinSize=Vector2.new(240,48)})
make('UICorner',panel,{CornerRadius=UDim.new(0,12)})
local head=make('TextLabel',panel,{Size=UDim2.new(1,-100,0,42),Position=UDim2.fromOffset(10,0),Text='OOLEGEND HUB / v0.3',TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,TextColor3=green,TextSize=18,Font=Enum.Font.GothamBold})
local function button(parent,txt,sz,pos)
 local b=make('TextButton',parent,{Size=sz,Position=pos or UDim2.new(),Text=txt,BackgroundColor3=Color3.fromRGB(40,48,52),TextColor3=green,TextSize=14,Font=Enum.Font.GothamBold,TextWrapped=true}); make('UICorner',b,{CornerRadius=UDim.new(0,6)}); return b
end
local mini=button(panel,'—',UDim2.fromOffset(40,30),UDim2.new(1,-90,0,6))
local close=button(panel,'X',UDim2.fromOffset(40,30),UDim2.new(1,-44,0,6))
local scroll=make('ScrollingFrame',panel,{Position=UDim2.fromOffset(10,48),Size=UDim2.new(1,-20,1,-58),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=5})
make('UIListLayout',scroll,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
local alive=true; local conns={}; local function connect(s,f) local c=s:Connect(f); table.insert(conns,c); return c end
local function row(t,f) local b=button(scroll,t,UDim2.new(1,-7,0,34)); connect(b.Activated,f); return b end
local status=make('TextLabel',scroll,{Size=UDim2.new(1,-7,0,48),BackgroundTransparency=1,Text='Ready. Scan visible replicated labels.',TextColor3=green,TextWrapped=true,TextSize=14,Font=Enum.Font.Gotham})
local filter=make('TextBox',scroll,{Size=UDim2.new(1,-7,0,34),Text='',PlaceholderText='Filter name / rarity (optional)',ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(40,48,52),TextColor3=Color3.new(1,1,1),PlaceholderColor3=Color3.fromRGB(160,170,170),TextSize=14})
local output=make('TextLabel',scroll,{Size=UDim2.new(1,-10,0,80),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,Text='Results appear here.',TextColor3=Color3.new(1,1,1),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.Code,TextSize=13,LayoutOrder=1000})
local function msg(t) if alive then status.Text=t end end
local function show(t) if alive then output.Text=t end end
local function matches(t) return filter.Text=='' or string.find(string.lower(t),string.lower(filter.Text),1,true)~=nil end
local scale={K=1e3,M=1e6,B=1e9,T=1e12,Q=1e15}
local function rate(t)
 t=t:gsub(',',''); local n,s=t:match('%$?%s*(%d+%.?%d*)%s*([KkMmBbTtQq]?)%s*/%s*[sS]')
 return n and tonumber(n)*(scale[s:upper()] or 1) or nil
end
local function scan()
 local groups={}; local results={}
 for _,x in ipairs(workspace:GetDescendants()) do
  if x:IsA('TextLabel') and x.Visible then
   local board=x:FindFirstAncestorWhichIsA('BillboardGui') or x:FindFirstAncestorWhichIsA('SurfaceGui')
   if board and board.Enabled then local g=groups[board] or {}; groups[board]=g; if #x.Text>0 and #x.Text<150 then table.insert(g,x.Text) end end
  end
 end
 for _,g in pairs(groups) do
  local t=table.concat(g,' | '); local v=rate(t)
  if v and matches(t) then table.insert(results,{value=v,text=t}) end
 end
 table.sort(results,function(a,b)return a.value>b.value end)
 return results
end
local function displayScan(best)
 local r=scan(); local lines={}; for i=1,math.min(#r,best and 1 or 30) do table.insert(lines,i..'. '..r[i].text) end
 show(#lines>0 and table.concat(lines,'\n') or 'No matching $/s labels. The game may use different UI or unloaded objects.')
 msg('Visible matching income labels: '..#r..' (not a verified inventory).')
end
row('Scan Brainrot income labels',function() displayScan(false) end)
row('Show highest visible income',function() displayScan(true) end)
local auto=false; local ab
ab=row('Auto scan: OFF',function() auto=not auto; ab.Text='Auto scan: '..(auto and 'ON' or 'OFF') end)
row('Server details',function() show('Place: '..game.PlaceId..'\nJob: '..game.JobId..'\nPlayers: '..#Players:GetPlayers()..'/'..Players.MaxPlayers) end)
local servers={}; local visited={[game.JobId]=true}; local busy=false; local mode=1; local modes={'Low ping','Most players','Fewest players'}
local mb; mb=row('Sort servers: '..modes[mode],function() mode=mode%#modes+1; mb.Text='Sort servers: '..modes[mode] end)
local function sorted()
 table.sort(servers,function(a,b)
  if mode==2 then return a.playing>b.playing elseif mode==3 then return a.playing<b.playing end
  return (a.ping or math.huge)<(b.ping or math.huge)
 end)
end
local function fetch()
 local requestFn=(type(request)=='function' and request) or (type(http_request)=='function' and http_request) or (type(syn)=='table' and syn.request)
 if type(requestFn)~='function' then error('HTTP request is unavailable in this runtime') end
 local all={}; local seen={}; local cursor=nil
 for i=1,3 do
  local url='https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100'..(cursor and '&cursor='..Http:UrlEncode(cursor) or '')
  local res=requestFn({Url=url,Method='GET'}); if (res.StatusCode or res.Status)~=200 then error('HTTP '..tostring(res.StatusCode or res.Status)) end
  local data=Http:JSONDecode(res.Body); for _,s in ipairs(data.data or {}) do if type(s.id)=='string' and not seen[s.id] and not visited[s.id] and type(s.playing)=='number' and type(s.maxPlayers)=='number' and s.playing<s.maxPlayers then seen[s.id]=true; table.insert(all,s) end end
  cursor=data.nextPageCursor; if not cursor or cursor=='' then break end; task.wait(.5)
 end
 servers=all; sorted()
end
local function serverList(join)
 if busy then return end; busy=true; msg('Fetching public servers...')
 local ok,err=pcall(fetch); busy=false
 if not alive then return end
 if not ok then msg('Server API error: '..tostring(err)); return end
 local lines={}; for i=1,math.min(15,#servers) do local s=servers[i]; table.insert(lines,i..'. '..s.playing..'/'..s.maxPlayers..' | ping '..tostring(s.ping or '?')..' | '..s.id) end
 show(#lines>0 and table.concat(lines,'\n') or 'No open servers in returned pages.'); msg(#servers..' public candidates; rank: '..modes[mode])
 if join and servers[1] then local s=servers[1]; visited[s.id]=true; local success,e=pcall(function() Teleport:TeleportToPlaceInstance(game.PlaceId,s.id,p) end); if not success then msg('Teleport failed: '..tostring(e)) end end
end
row('Find public servers',function() serverList(false) end)
row('Join top public server',function() serverList(true) end)
row('Rejoin current place',function() local ok,e=pcall(function() Teleport:Teleport(game.PlaceId,p) end); if not ok then msg(tostring(e)) end end)
local visible={}
connect(PPS.PromptShown,function(prompt) visible[prompt]=true end)
connect(PPS.PromptHidden,function(prompt) visible[prompt]=nil end)
local function label(prompt) return (prompt.ActionText or '')..' | '..(prompt.ObjectText or '') end
row('Show nearby interaction prompts',function() local lines={}; for prompt in pairs(visible) do if prompt.Parent and prompt.Enabled and matches(label(prompt)) then table.insert(lines,label(prompt)) end end; show(#lines>0 and table.concat(lines,'\n') or 'No matching shown prompts. Walk near an object.') end)
-- Use normal prompt methods only; no forced remote calls or lock bypass.
local opening=false; local ob; ob=row('Auto open nearby: OFF',function() opening=not opening; ob.Text='Auto open nearby: '..(opening and 'ON' or 'OFF') end)
local interacting=false
local function interact(prompt)
 if interacting or not alive or not visible[prompt] or not prompt.Enabled then return end
 interacting=true
 local ok,e=pcall(function() prompt:InputHoldBegin(); task.wait(math.max(0.1,prompt.HoldDuration+0.1)); prompt:InputHoldEnd() end)
 interacting=false
 if not ok then msg('Interaction unavailable: '..tostring(e)) end
 return ok
end
row('Interact with nearest shown steal prompt',function()
 local char=p.Character; local root=char and char:FindFirstChild('HumanoidRootPart'); if not root then return end
 local best,dist=nil,math.huge
 for prompt in pairs(visible) do if prompt.Parent and prompt.Enabled and prompt.ActionText:lower():find('steal',1,true) and matches(label(prompt)) then local par=prompt.Parent; local pos=par:IsA('Attachment') and par.WorldPosition or par:IsA('BasePart') and par.Position or par:IsA('Model') and par:GetPivot().Position; if pos then local d=(pos-root.Position).Magnitude; if d<dist and d<=prompt.MaxActivationDistance then best,dist=prompt,d end end end end
 if best then interact(best) else msg('No eligible nearby steal prompt. Move closer normally.') end
end)
local autoSteal=false; local sb
local PFS=game:GetService('PathfindingService')
local travel=false; local tb
local autoReturn=false; local returnButton; local savedBase=nil; local savedRoot=nil; local savedJob=nil
local cooldown=setmetatable({}, {__mode='k'})
local function characterParts()
 local ch=p.Character; return ch and ch:FindFirstChild('HumanoidRootPart'), ch and ch:FindFirstChildOfClass('Humanoid')
end
-- Save the player's actual standing position; never infer ownership from other bases.
local function returnToBase()
 local root,h=characterParts()
 if not savedBase or savedJob~=game.JobId then msg('Stand at your base and save its position first.'); return false end
 if not root or not h or h.Health<=0 then msg('Character unavailable.'); return false end
 -- Client-side movement can be rejected by the game server. No remote calls.
 -- Require a clear straight route; do not pass through walls or barriers.
 local displacement=savedRoot-root.Position
 if displacement.Magnitude<1 then return true end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={p.Character}
 params.RespectCanCollide=true
 for _,offset in ipairs({Vector3.zero,Vector3.new(0,2,0),Vector3.new(0,-1,0),Vector3.new(1,0,0),Vector3.new(-1,0,0)}) do
  if workspace:Raycast(root.Position+offset,displacement,params) then msg('Return blocked by an obstacle; walk back normally.'); return false end
 end
 local ok,err=pcall(function() p.Character:PivotTo(savedBase) end)
 if not ok then msg('Teleport error: '..tostring(err)); return false end
 task.wait(.4)
 local current=characterParts()
 if not current or (current.Position-savedRoot).Magnitude>6 then msg('Teleport was not confirmed locally.'); return false end
 msg('Returned locally; server acceptance is not verified.')
 return true
end
row('Save my base position',function()
 local root,h=characterParts()
 if root and h and h.Health>0 then savedBase=p.Character:GetPivot(); savedRoot=root.Position; savedJob=game.JobId; msg('Base position saved for this server.') else msg('Character unavailable.') end
end)
row('Teleport to saved base',function() if not interacting then returnToBase() else msg('Wait for interaction to finish.') end end)
returnButton=row('Auto return after steal attempt: OFF',function()
 autoReturn=not autoReturn
 returnButton.Text='Auto return after steal attempt: '..(autoReturn and 'ON' or 'OFF')
 if autoReturn and not savedBase then msg('Save your base position first.') end
end)
local function attemptSteal(prompt)
 local ok=interact(prompt)
 if ok and autoReturn and autoSteal and alive then returnToBase() end
 return ok
end
tb=row('Auto walk to best target: OFF',function() travel=not travel; tb.Text='Auto walk to best target: '..(travel and 'ON' or 'OFF'); if not travel then local root,h=characterParts(); if h and root then h:MoveTo(root.Position) end end end)
sb=row('Auto best nearby steal: OFF',function() autoSteal=not autoSteal; sb.Text='Auto best nearby steal: '..(autoSteal and 'ON' or 'OFF') end)
local function bestVisibleSteal()
 local char=p.Character; local root=char and char:FindFirstChild('HumanoidRootPart'); if not root then return nil end
 local best,bestRate=nil,-1
 for prompt in pairs(visible) do
  if prompt.Parent and prompt.Enabled and prompt.ActionText:lower():find('steal',1,true) then
   local par=prompt.Parent; local pos=par:IsA('Attachment') and par.WorldPosition or par:IsA('BasePart') and par.Position or par:IsA('Model') and par:GetPivot().Position
   local model=prompt:FindFirstAncestorWhichIsA('Model')
   if pos and model and (pos-root.Position).Magnitude<=prompt.MaxActivationDistance then
    local labels={label(prompt)}; local income=nil; local count=0
    for _,x in ipairs(model:GetDescendants()) do
     if x:IsA('TextLabel') and x.Visible and x:FindFirstAncestorWhichIsA('BillboardGui') then
      count=count+1; if count>30 then income=nil; break end
      table.insert(labels,x.Text); local v=rate(x.Text); if v then income=math.max(income or 0,v) end
     end
    end
    if income and income>bestRate and matches(table.concat(labels,' | ')) then best,bestRate=prompt,income end
   end
  end
 end
 return best
end
-- Search loaded objects and use ordinary navigation only.
local function promptPosition(prompt)
 local par=prompt.Parent
 if not par then return nil end
 if par:IsA('Attachment') then return par.WorldPosition end
 if par:IsA('BasePart') then return par.Position end
 if par:IsA('Model') then return par:GetPivot().Position end
end
local function loadedTargets()
 local root=characterParts(); local out={}
 if not root then return out end
 for _,prompt in ipairs(workspace:GetDescendants()) do
  if prompt:IsA('ProximityPrompt') and prompt.Enabled and prompt.ActionText:lower():find('steal',1,true) and (cooldown[prompt] or 0)<=os.clock() then
   local pos=promptPosition(prompt)
   local model=prompt:FindFirstAncestorWhichIsA('Model')
   if pos and model then
    local labels={label(prompt)}; local income=nil; local count=0
    for _,x in ipairs(model:GetDescendants()) do
     if x:IsA('TextLabel') and x.Visible and x:FindFirstAncestorWhichIsA('BillboardGui') then
      count=count+1; if count>30 then income=nil; break end
      table.insert(labels,x.Text)
      local v=rate(x.Text); if v then income=math.max(income or 0,v) end
     end
    end
    local name=table.concat(labels,' | ')
    if income and matches(name) then table.insert(out,{prompt=prompt,value=income,name=name,distance=(pos-root.Position).Magnitude}) end
   end
  end
 end
 table.sort(out,function(a,b) if a.value==b.value then return a.distance<b.distance end return a.value>b.value end)
 return out
end
row('Scan loaded steal targets',function()
 local list=loadedTargets(); local lines={}
 for i=1,math.min(20,#list) do local t=list[i]; table.insert(lines,i..'. '..t.name..' | '..math.floor(t.distance)..' studs') end
 show(#lines>0 and table.concat(lines,'\n') or 'No loaded matching steal targets.')
 msg('Loaded targets: '..#list..' (not a map-wide guarantee)')
end)
local function approach(prompt)
 local root,h=characterParts()
 local target=promptPosition(prompt)
 if not root or not h or not target or h.Health<=0 then return false end
 local function active() return alive and travel and autoSteal and prompt.Parent and prompt.Enabled and p.Character==h.Parent and h.Health>0 end
 local function reached()
  local current=promptPosition(prompt)
  return active() and current and visible[prompt] and (root.Position-current).Magnitude<=prompt.MaxActivationDistance
 end
 if reached() then return true end
 local path=PFS:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true})
 local delta=root.Position-target
 local offset=delta.Magnitude>0.01 and delta.Unit*math.max(1,prompt.MaxActivationDistance*0.5) or Vector3.zero
 local ok=pcall(function() path:ComputeAsync(root.Position,target+offset) end)
 if not ok or path.Status~=Enum.PathStatus.Success then return false end
 local began=os.clock()
 for _,waypoint in ipairs(path:GetWaypoints()) do
  if not active() or os.clock()-began>25 or reached() then break end
  if waypoint.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
  h:MoveTo(waypoint.Position)
  local deadline=os.clock()+3
  repeat task.wait(.1) until not active() or reached() or (root.Position-waypoint.Position).Magnitude<3 or os.clock()>deadline
  if reached() or (root.Position-waypoint.Position).Magnitude>=3 then break end
 end
 if root.Parent and h.Parent then h:MoveTo(root.Position) end
 return reached()
end
row('Clear filter and results',function() filter.Text=''; show('Results cleared.') end)
local expanded=panel.Size; local hidden=false
connect(mini.Activated,function() hidden=not hidden; scroll.Visible=not hidden; panel.Size=hidden and UDim2.new(.88,0,0,48) or expanded end)
connect(close.Activated,function() alive=false; for _,c in ipairs(conns) do c:Disconnect() end; gui:Destroy() end)
local dragging=false; local start,base
connect(head.InputBegan,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true; start=i.Position; base=panel.Position end end)
connect(UIS.InputChanged,function(i) if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then local d=i.Position-start; panel.Position=UDim2.new(base.X.Scale,base.X.Offset+d.X,base.Y.Scale,base.Y.Offset+d.Y) end end)
connect(UIS.InputEnded,function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
task.spawn(function() while alive do if auto then pcall(displayScan,false) end; task.wait(5) end end)
task.spawn(function() while alive do if opening then for prompt in pairs(visible) do if prompt.Parent and prompt.Enabled and prompt.ActionText:lower()=='open' and matches(label(prompt)) then interact(prompt); break end end end; task.wait(2) end end)

task.spawn(function()
 while alive do
  if autoSteal and not interacting then
   local ok,err=pcall(function()
    if travel then
     local target=loadedTargets()[1]
     if target then
      msg('Walking to: '..target.name)
      if approach(target.prompt) then
       local attempted=attemptSteal(target.prompt)
       cooldown[target.prompt]=os.clock()+12
       if not autoReturn then msg(attempted and ('Interaction attempted: '..target.name) or 'Interaction not completed.') end
      else
       cooldown[target.prompt]=os.clock()+20
       msg('Target unavailable; trying another.')
      end
     else msg('No loaded matching steal targets.') end
    else
     local prompt=bestVisibleSteal()
     if prompt then attemptSteal(prompt) end
    end
   end)
   if not ok then msg('Auto target error: '..tostring(err)) end
  end
  task.wait(3)
 end
end)
