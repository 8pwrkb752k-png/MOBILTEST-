-- F1 PIT CREW REDESIGN
-- Replacement for the earlier GeneratedPitCrew script.
-- Place in ServerScriptService. Expects Workspace.PlayerPitBoxes and each
-- player's pitbox Model to have OwnerUserId = player.UserId (or a recognizable name).
-- Pitbox should contain a BasePart named ServicePad, Floor, PitFloor, Base, or Platform.
-- The car must be parked inside the pitbox with its driver still seated.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CFG = {
    PitStopDuration = 4.5,
    MaxStartSpeed = 2.5,
    PitSpeedLimit = 45,
    TyreWearPerMinute = 1.8,
    SuitColor = Color3.fromRGB(238, 239, 235),
    DarkColor = Color3.fromRGB(24, 29, 36),
    TeamColor = Color3.fromRGB(190, 25, 35),
    HelmetColor = Color3.fromRGB(225, 25, 35),
}

local pitboxes = Workspace:FindFirstChild("PlayerPitBoxes")
if not pitboxes then
    pitboxes = Instance.new("Folder")
    pitboxes.Name = "PlayerPitBoxes"
    pitboxes.Parent = Workspace
end

local crewRoot = Workspace:FindFirstChild("F1PitCrewGenerated")
if crewRoot then crewRoot:Destroy() end
crewRoot = Instance.new("Folder")
crewRoot.Name = "F1PitCrewGenerated"
crewRoot.Parent = Workspace

local function findPitbox(plr)
    for _, m in ipairs(pitboxes:GetChildren()) do
        if m:IsA("Model") then
            if m:GetAttribute("OwnerUserId") == plr.UserId
                or m.Name == plr.Name
                or m.Name == "PitBox_" .. plr.UserId
                or string.find(m.Name, tostring(plr.UserId), 1, true) then
                return m
            end
        end
    end
end

local function findPart(model, names)
    for _, n in ipairs(names) do
        local p = model:FindFirstChild(n, true)
        if p and p:IsA("BasePart") then return p end
    end
end

local function part(parent, name, size, color, cf, material, shape)
    local p = Instance.new("Part")
    p.Name, p.Size, p.Color, p.CFrame = name, size, color, cf
    p.Material = material or Enum.Material.SmoothPlastic
    p.Shape = shape or Enum.PartType.Block
    p.Anchored = true
    p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function weld(part0, part1, c0, c1)
    local m = Instance.new("Motor6D")
    m.Part0, m.Part1, m.C0, m.C1 = part0, part1, c0, c1
    m.Parent = part0
    return m
end

-- Lightweight R6-style crew rig with Motor6D joints for visible working poses.
local function makeCrew(parent, name, homeCF)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent

    local root = part(model, "HumanoidRootPart", Vector3.new(1, 1, 1),
        CFG.DarkColor, homeCF, Enum.Material.SmoothPlastic)
    root.Transparency = 1
    local torso = part(model, "Torso", Vector3.new(1.15, 1.45, 0.62),
        CFG.SuitColor, homeCF, Enum.Material.Fabric)
    local head = part(model, "Head", Vector3.new(0.8, 0.8, 0.8),
        Color3.fromRGB(190, 155, 125), homeCF, Enum.Material.SmoothPlastic)
    local la = part(model, "Left Arm", Vector3.new(0.38, 1.25, 0.42),
        CFG.SuitColor, homeCF, Enum.Material.Fabric)
    local ra = part(model, "Right Arm", Vector3.new(0.38, 1.25, 0.42),
        CFG.SuitColor, homeCF, Enum.Material.Fabric)
    local ll = part(model, "Left Leg", Vector3.new(0.45, 1.15, 0.48),
        CFG.DarkColor, homeCF, Enum.Material.Fabric)
    local rl = part(model, "Right Leg", Vector3.new(0.45, 1.15, 0.48),
        CFG.DarkColor, homeCF, Enum.Material.Fabric)

    model.PrimaryPart = root
    local neck = weld(torso, head, CFrame.new(0, 0.82, 0), CFrame.new(0, -0.42, 0))
    local lShoulder = weld(torso, la, CFrame.new(-0.77, 0.48, 0), CFrame.new(0, 0.52, 0))
    local rShoulder = weld(torso, ra, CFrame.new(0.77, 0.48, 0), CFrame.new(0, 0.52, 0))
    local lHip = weld(torso, ll, CFrame.new(-0.29, -0.75, 0), CFrame.new(0, 0.5, 0))
    local rHip = weld(torso, rl, CFrame.new(0.29, -0.75, 0), CFrame.new(0, 0.5, 0))
    local rootJoint = weld(root, torso, CFrame.new(), CFrame.new())

    -- Team helmet, dark visor, shoulder patches and chest stripe.
    local helmet = part(model, "Helmet", Vector3.new(0.9, 0.42, 0.9),
        CFG.HelmetColor, homeCF, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
    local visor = part(model, "Visor", Vector3.new(0.72, 0.2, 0.12),
        Color3.fromRGB(22, 28, 34), homeCF, Enum.Material.Glass)
    local chest = part(model, "TeamChestStripe", Vector3.new(1.17, 0.18, 0.64),
        CFG.TeamColor, homeCF, Enum.Material.SmoothPlastic)
    local helmetWeld = weld(head, helmet, CFrame.new(0, 0.28, 0), CFrame.new())
    local visorWeld = weld(head, visor, CFrame.new(0, 0.02, -0.38), CFrame.new())
    local chestWeld = weld(torso, chest, CFrame.new(0, 0.22, -0.01), CFrame.new())

    -- Keep the rig fixed in place; joints are animated by the server.
    for _, bp in ipairs(model:GetDescendants()) do
        if bp:IsA("BasePart") then
            bp.Anchored = (bp == root)
            bp.Massless = true
        end
    end

    return {
        Model = model, Root = root, Home = homeCF,
        Joints = {Root=rootJoint, Neck=neck, LeftArm=lShoulder, RightArm=rShoulder,
            LeftHip=lHip, RightHip=rHip},
        BaseC0 = {Root=rootJoint.C0, Neck=neck.C0, LA=lShoulder.C0, RA=rShoulder.C0,
            LH=lHip.C0, RH=rHip.C0},
    }
end

local function tweenJoint(joint, c0, duration)
    TweenService:Create(joint, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {C0=c0}):Play()
end

local function poseCrew(data, action)
    local j, b = data.Joints, data.BaseC0
    if action == "work" then
        tweenJoint(j.Root, b.Root * CFrame.new(0, -0.18, 0) * CFrame.Angles(math.rad(12), 0, 0), 0.22)
        tweenJoint(j.Neck, b.Neck * CFrame.Angles(math.rad(-12), 0, 0), 0.22)
        tweenJoint(j.LeftArm, b.LA * CFrame.Angles(math.rad(-75), 0, math.rad(-20)), 0.18)
        tweenJoint(j.RightArm, b.RA * CFrame.Angles(math.rad(-75), 0, math.rad(20)), 0.18)
        tweenJoint(j.LeftHip, b.LH * CFrame.Angles(math.rad(18), 0, 0), 0.22)
        tweenJoint(j.RightHip, b.RH * CFrame.Angles(math.rad(18), 0, 0), 0.22)
    elseif action == "jack" then
        tweenJoint(j.LeftArm, b.LA * CFrame.Angles(math.rad(-130), 0, math.rad(-25)), 0.18)
        tweenJoint(j.RightArm, b.RA * CFrame.Angles(math.rad(-130), 0, math.rad(25)), 0.18)
        tweenJoint(j.Root, b.Root * CFrame.new(0, -0.12, 0), 0.2)
    elseif action == "signal" then
        tweenJoint(j.LeftArm, b.LA * CFrame.Angles(math.rad(-165), 0, math.rad(-15)), 0.18)
        tweenJoint(j.RightArm, b.RA * CFrame.Angles(math.rad(-165), 0, math.rad(15)), 0.18)
    else
        for key, joint in pairs(j) do
            local baseKey = ({Root="Root", Neck="Neck", LeftArm="LA", RightArm="RA",
                LeftHip="LH", RightHip="RH"})[key]
            if baseKey then tweenJoint(joint, b[baseKey], 0.25) end
        end
    end
end

local function moveRig(data, target, duration)
    local start = data.Root.CFrame
    local tw = TweenService:Create(data.Root, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame=target})
    tw:Play()
    tw.Completed:Wait()
    data.Home = target
end

local function createEquipment(folder, baseCF)
    local equipment = Instance.new("Folder")
    equipment.Name = "PitEquipment"
    equipment.Parent = folder

    -- Four compact wheel-gun props, a pair of trolley jacks and a release light.
    local guns = {}
    for i = 1, 4 do
        local g = part(equipment, "WheelGun_" .. i, Vector3.new(0.28, 0.28, 1.15),
            CFG.DarkColor, baseCF, Enum.Material.Metal)
        local grip = part(equipment, "GunGrip_" .. i, Vector3.new(0.2, 0.5, 0.22),
            CFG.TeamColor, baseCF, Enum.Material.Metal)
        local tip = part(equipment, "GunSocket_" .. i, Vector3.new(0.34, 0.34, 0.25),
            Color3.fromRGB(130, 135, 140), baseCF, Enum.Material.Metal)
        guns[i] = {g, grip, tip}
    end
    for i = 1, 2 do
        part(equipment, "TrolleyJack_" .. i, Vector3.new(1.1, 0.35, 2.4),
            Color3.fromRGB(190, 25, 25), baseCF * CFrame.new(i == 1 and -3 or 3, 0, 0), Enum.Material.Metal)
    end
    local release = part(equipment, "ReleaseLight", Vector3.new(0.45, 3.8, 0.45),
        Color3.fromRGB(210, 25, 25), baseCF * CFrame.new(0, 1.9, 7), Enum.Material.Neon)
    part(equipment, "ReleaseArm", Vector3.new(2.4, 0.25, 0.25),
        Color3.fromRGB(240, 240, 240), release.CFrame * CFrame.new(0, 0.5, 0), Enum.Material.Metal)
    return equipment
end

local function getCarWheelPositions(car)
    local cf, size = car:GetBoundingBox()
    -- Approximate wheel positions relative to the vehicle bounding box.
    local x = math.max(size.X * 0.43, 3)
    local z = math.max(size.Z * 0.31, 3)
    local y = -size.Y * 0.18
    return {
        cf * CFrame.new(-x, y, -z),
        cf * CFrame.new(x, y, -z),
        cf * CFrame.new(-x, y, z),
        cf * CFrame.new(x, y, z),
    }
end

local function createPitForPlayer(plr, box)
    box:SetAttribute("OwnerUserId", plr.UserId)
    local anchor = findPart(box, {"ServicePad", "Floor", "PitFloor", "Base", "Platform"})
    if not anchor then
        warn("[F1 Pit] Add a BasePart named ServicePad or Floor to " .. box:GetFullName())
        return
    end

    local old = crewRoot:FindFirstChild("Crew_" .. plr.UserId)
    if old then old:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "Crew_" .. plr.UserId
    folder.Parent = crewRoot

    local base = anchor.CFrame
    local topY = anchor.Position.Y + anchor.Size.Y/2 + 3.1
    local function mark(x,z)
        local pos = (base * CFrame.new(x, 0, z)).Position
        pos = Vector3.new(pos.X, topY, pos.Z)
        return CFrame.lookAt(pos, anchor.Position + Vector3.new(0, 2, 0))
    end

    -- Crew positions: four wheel gun operators, two jack operators, two rear/side crew.
    local homes = {
        mark(-7,-4), mark(7,-4), mark(-7,4), mark(7,4),
        mark(-3,10), mark(3,10), mark(-8,10), mark(8,10)
    }
    local roles = {"Front-left wheel gun","Front-right wheel gun","Rear-left wheel gun",
        "Rear-right wheel gun","Front jack","Rear jack","Left-side support","Release marshal"}
    local crew = {}
    for i=1,8 do
        local data = makeCrew(folder, roles[i], homes[i])
        table.insert(crew, data)
    end
    createEquipment(folder, base * CFrame.new(0, 1, 13))

    local promptPart = findPart(box, {"PitStopPromptPart"})
    if not promptPart then
        promptPart = part(box, "PitStopPromptPart", Vector3.new(2,1,2),
            Color3.fromRGB(255,180,0), anchor.CFrame * CFrame.new(0,2,0), Enum.Material.Neon)
        promptPart.Transparency = 1
    end
    local prompt = promptPart:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
    prompt.ActionText = "PIT"
    prompt.ObjectText = "Pit Crew"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0.4
    prompt.MaxActivationDistance = 14
    prompt.RequiresLineOfSight = false
    prompt.Parent = promptPart

    local busy = false
    prompt.Triggered:Connect(function(triggeringPlayer)
        if busy or triggeringPlayer ~= plr then return end
        local character = plr.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        local seat = hum and hum.SeatPart
        if not seat or not seat:IsA("VehicleSeat") then return end
        local car = seat:FindFirstAncestorOfClass("Model")
        if not car or seat.AssemblyLinearVelocity.Magnitude > CFG.MaxStartSpeed then
            prompt.ActionText = "STOP IN YOUR BOX"
            task.delay(1.5, function() if prompt.Parent then prompt.ActionText="PIT" end end)
            return
        end
        local localSeat = anchor.CFrame:PointToObjectSpace(seat.Position)
        if math.abs(localSeat.X) > anchor.Size.X/2 + 10 or math.abs(localSeat.Z) > anchor.Size.Z/2 + 14 then
            return
        end

        busy = true
        prompt.Enabled = false
        car:SetAttribute("PitStopInProgress", true)

        local wheelCFs = getCarWheelPositions(car)
        local approaches = {}
        for i=1,4 do
            local pos = wheelCFs[i].Position + Vector3.new(0, 1.1, 0)
            approaches[i] = CFrame.lookAt(pos, car:GetPivot().Position)
        end

        -- Wheel operators run to their corners; jack operators move to nose/tail.
        for i=1,4 do
            task.spawn(function()
                moveRig(crew[i], approaches[i], 0.65)
                poseCrew(crew[i], "work")
            end)
        end
        task.spawn(function()
            moveRig(crew[5], CFrame.lookAt((car:GetPivot()*CFrame.new(0,1,-(car:GetExtentsSize().Z/2+2))).Position, car:GetPivot().Position), 0.65)
            poseCrew(crew[5], "jack")
        end)
        task.spawn(function()
            moveRig(crew[6], CFrame.lookAt((car:GetPivot()*CFrame.new(0,1,(car:GetExtentsSize().Z/2+2))).Position, car:GetPivot().Position), 0.65)
            poseCrew(crew[6], "jack")
        end)
        task.spawn(function()
            moveRig(crew[7], CFrame.lookAt((car:GetPivot()*CFrame.new(-car:GetExtentsSize().X/2-2,1,0)).Position, car:GetPivot().Position), 0.65)
            poseCrew(crew[7], "work")
        end)
        moveRig(crew[8], homes[8] * CFrame.new(0,0,-1), 0.65)
        poseCrew(crew[8], "signal")

        -- Quick repeated arm motion mimics wheel-gun operation during the service.
        local stopAt = os.clock() + CFG.PitStopDuration
        while os.clock() < stopAt do
            for i=1,4 do
                if crew[i] then
                    poseCrew(crew[i], "work")
                    task.wait(0.12)
                    poseCrew(crew[i], "rest")
                end
            end
            task.wait(0.12)
        end

        for _, attr in ipairs({"TyreWear","FrontLeftWear","FrontRightWear","RearLeftWear","RearRightWear"}) do
            car:SetAttribute(attr, 100)
        end
        car:SetAttribute("TyreSet", (car:GetAttribute("TyreSet") or 0) + 1)

        -- Crew withdraw to their painted marks before the driver is released.
        for i=1,#crew do
            task.spawn(function()
                poseCrew(crew[i], "rest")
                moveRig(crew[i], homes[i], 0.7)
            end)
        end
        task.wait(0.8)
        car:SetAttribute("PitStopInProgress", false)
        prompt.Enabled = true
        prompt.ActionText = "PIT"
        busy = false
    end)
end

local function setupPlayer(plr)
    task.spawn(function()
        local endTime = os.clock()+30
        local box
        repeat
            box = findPitbox(plr)
            if box then break end
            task.wait(0.5)
        until os.clock()>endTime or plr.Parent~=Players
        if box and plr.Parent==Players then createPitForPlayer(plr,box) end
    end)
end

local road = Workspace:FindFirstChild("PitLaneRoad")
local wearTick = 0
RunService.Heartbeat:Connect(function(dt)
    wearTick += dt
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local seat = hum and hum.SeatPart
        if seat and seat:IsA("VehicleSeat") then
            local car = seat:FindFirstAncestorOfClass("Model")
            if car then
                if car:GetAttribute("TyreWear")==nil then car:SetAttribute("TyreWear",100) end
                if wearTick>=1 and not car:GetAttribute("PitStopInProgress") then
                    local speed = seat.AssemblyLinearVelocity.Magnitude
                    if speed>8 then
                        local wear = CFG.TyreWearPerMinute/60 * math.clamp(speed/50,0.5,2.5)
                        car:SetAttribute("TyreWear",math.max(0,(car:GetAttribute("TyreWear") or 100)-wear))
                    end
                end
                if road and road:IsA("BasePart") then
                    local lp=road.CFrame:PointToObjectSpace(seat.Position)
                    local half=road.Size/2
                    if math.abs(lp.X)<=half.X and math.abs(lp.Y)<=half.Y+5 and math.abs(lp.Z)<=half.Z then
                        local v=seat.AssemblyLinearVelocity
                        local h=Vector3.new(v.X,0,v.Z)
                        if h.Magnitude>CFG.PitSpeedLimit then
                            local cap=h.Unit*CFG.PitSpeedLimit
                            seat.AssemblyLinearVelocity=Vector3.new(cap.X,v.Y,cap.Z)
                        end
                    end
                end
            end
        end
    end
    if wearTick>=1 then wearTick=0 end
end)

Players.PlayerAdded:Connect(setupPlayer)
for _,plr in ipairs(Players:GetPlayers()) do setupPlayer(plr) end
Players.PlayerRemoving:Connect(function(plr)
    local f=crewRoot:FindFirstChild("Crew_"..plr.UserId)
    if f then f:Destroy() end
end)

print("[F1 Pit] Redesigned pit crew loaded.")
