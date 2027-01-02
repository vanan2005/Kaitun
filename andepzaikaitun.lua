-- +dsc thienhuynhngoc+
local runningAndepzai = getgenv().Andepzai
if runningAndepzai and runningAndepzai.executed and runningAndepzai.JobId == game.JobId then
  warn("[Andepzai Hub] Already running in this server. Rejoin before loading an updated build.")
  return
end
getgenv().Key = "NO_KEY_NEEDED"
getgenv().__ANDEPZAI_SCRIPT_ROUTE = "kaigod"
Config = {
    Name = "Kaitun",
    MaxLevel = 3000,
    SecretQuest = true, AutoHopSecretHint = false, SecretBuyGear = false,
    -- Tùy chọn độc lập, có thể đổi trước khi chạy qua getgenv().AndepzaiOptions.
    CollectDrops = true, Yama = true, Tushita = true,
    AllowTrevorFruit = false,
    CompleteSeaQuestlineBeforeTravel = true,
    -- Provenance: supplied Andepzai base's existing Sea 1/Sea 2 travel gates.
    SeaQuestLevelCaps = {[1] = 700, [2] = 1500},
    IconFile = "Andepzai_1000383129.png",
    IconUrl = "https://raw.githubusercontent.com/vanan2005/Kaitun/main/1000383129.png",
    Team = "Pirates",
    -- Provenance: RealKid artifact Stats tab and Fn_statsSetings handlers.
    SelectStats = {Melee = true, Defense = true, Sword = true, Gun = true, ["Demon Fruit"] = true},
    -- Provenance: RealKid artifact Stats Value default.
    AutoStats = true, BananaStats = true,
    AutoSwanGlasses = false, AutoLeiAccessory = false, AutoTwinHooks = false,
    -- RealKid source: Auto_SwanGG, AutoKilo, TwinHook.
    HuntGoals = {
      {key="AutoSwanGlasses",item="Swan Glasses",boss="Don Swan",sea=2},
      {key="AutoLeiAccessory",item="Lei",boss="Kilo Admiral",sea=3},
      {key="AutoTwinHooks",item="Twin Hooks",boss="Captain Elephant",sea=3},
    },
    StatPointBatch = 1,
    TaskFailureRetrySeconds = 3,
    DropAttemptTimeoutSeconds = 90,
    DropRetrySeconds = 60,
    FastTween = true,
    AutoHop = false,
    HopWhenIdle = false,
    FpsBoost = true,
    FpsCap = 60,
    BlockAcc = true,
    BlackScreen = false,
  ["Buy Haki"] = {
    Skyjump = true,
    Buso = true,
    Soru = true,
    Observation = true
  },
    CursedDualKatana = false,
    SoulGuitar = false,
    FarmBoneForx2EXP = false,
    WebhookEnabled = false,
    WebhookUrl = "",
    WebhookIntervalMinutes = 5
}

do
  local options = getgenv().AndepzaiOptions
  if type(options) == "table" then
    for _, key in ipairs({"SecretQuest", "AutoHopSecretHint", "SecretBuyGear", "CollectDrops", "Yama", "Tushita", "CursedDualKatana", "SoulGuitar", "AllowTrevorFruit", "AutoHop", "HopWhenIdle", "FpsBoost", "AutoStats", "AutoSwanGlasses", "AutoLeiAccessory", "AutoTwinHooks"}) do
      if type(options[key]) == "boolean" then Config[key] = options[key] end
    end
    if type(options.BananaStats)=="boolean" then Config.BananaStats=options.BananaStats
    elseif options.SelectStats or options.StatPointBatch then Config.BananaStats=false end
    if type(options.SelectStats)=="table" then
      for stat in pairs(Config.SelectStats) do Config.SelectStats[stat]=options.SelectStats[stat]==true end
    end
    if table.find({1,5,10,25,50},options.StatPointBatch) then Config.StatPointBatch=options.StatPointBatch end
  end
end
-- Safe initialization & Environment Polyfills
repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
repeat task.wait() until LocalPlayer:FindFirstChild("PlayerGui")

local isfolder = isfolder or function() return false end
local makefolder = makefolder or function() end
local isfile = isfile or function() return false end
local readfile = readfile or function() return "" end
local writefile = writefile or function() end
local setfpscap = setfpscap or function() end
local realSignal = firesignal
local firesignal = realSignal or function() end
local getconnections = getconnections or function() return {} end
local gethui = gethui or function()
  local ok, res = pcall(function() return game:GetService("CoreGui") end)
  if ok and res then return res end
  return LocalPlayer:FindFirstChild("PlayerGui")
end

-- Secret Quest. RealKidHub routes 115629–115881, WorldTeleporter 23325–23790.
-- Moment handlers adapted from the supplied Zen Hub BF Main, lines 7159–12747.
-- BananaKaitunFullSource_updated, MeleesController 11717–11747 and CDK Refresh.
local Progression = {goal=350, blades={"Yama","Tushita"}}
function Progression.number(value)
    local n=tonumber(value)
    if n and n>=0 and n<math.huge and n%1==0 then return n end
end
function Progression.merge(items,row)
    if type(row)~="table" or type(row.Name)~="string" then return end
    local item=items[row.Name]
    if not item then items[row.Name]=table.clone(row) return end
    for _,key in ipairs({"Mastery","Count","Amount"}) do
        local n=Progression.number(row[key])
        if n then item[key]=n end
    end
    if row.Type=="Sword" then item.Type="Sword" end
end
function Progression.tool(player,name)
    if not player then return end
    for _,container in ipairs({player.Character or false,player:FindFirstChild("Backpack") or false}) do
        local tool=container and container:FindFirstChild(name)
        if tool and tool:IsA("Tool") then return tool end
    end
end
function Progression.read(storage,player,name)
    local row=storage and storage.Backpack and storage.Backpack[name]
    local tool=Progression.tool(player,name)
    local level=tool and tool:FindFirstChild("Level")
    local live=level and Progression.number(level.Value)
    local saved=row and Progression.number(row.Mastery)
    local mastery=live or saved
    if live and row then row.Mastery=live end
    return mastery, (tool~=nil or row~=nil)
end
function Progression.nextBlade(storage,player,config)
    if not storage.HuntInventoryReady or storage.Backpack["Cursed Dual Katana"] then return end
    local pending
    for _,name in ipairs(Progression.blades) do
        if config[name] then
            local mastery,owned=Progression.read(storage,player,name)
            if owned and (not mastery or mastery<Progression.goal) then
                if mastery then return {name,mastery,Progression.goal} end
                pending=pending or {name,nil,Progression.goal}
            end
        end
    end
    return pending
end
function Progression.ready(storage,player)
    for _,name in ipairs(Progression.blades) do
        local mastery=Progression.read(storage,player,name)
        if not mastery or mastery<Progression.goal then return false end
    end
    return true
end
function Progression.weapon(storage,taskName,raid)
    local blade=storage.ForceToUseSword
    if not raid and taskName=="LevelFarm" and blade and blade[2] and blade[2]<blade[3] and Config[blade[1]] then
        return blade[1]
    end
    return "Melee"
end
function Progression.describe(storage,player,name)
    local mastery,owned=Progression.read(storage,player,name)
    if mastery then return ("Mastery %d / %d"):format(mastery,Progression.goal) end
    if owned then return "Đã có • Chờ mastery" end
    if not storage or not storage.HuntInventoryReady then return "Chờ dữ liệu túi đồ" end
    return name=="Yama" and "Sea 3 • 30 Elite" or "Sea 3 • Mở cửa và tìm Longma"
end
function Progression.equipped(player,name)
    if name=="Melee" then return true end
    local tool=player.Character and player.Character:FindFirstChildOfClass("Tool")
    return tool~=nil and tool.Name==name and Config[name]==true
end
Progression.itemKeys={"CollectDrops","AutoSwanGlasses","AutoLeiAccessory","AutoTwinHooks","Yama","Tushita","CursedDualKatana","SoulGuitar"}
function Progression.allItems()
    for _,key in ipairs(Progression.itemKeys) do
        if not Config[key] then return false end
    end
    return true
end
function Progression.toggleItems()
    if Progression.allItems() and Progression.previous then
        for key,value in pairs(Progression.previous) do Config[key]=value end
        Progression.previous=nil
        return
    end
    local enable=not Progression.allItems()
    Progression.previous=enable and {} or nil
    for _,key in ipairs(Progression.itemKeys) do
        if enable then Progression.previous[key]=Config[key]==true end
        Config[key]=enable
    end
end
function Progression.styleNote(storage,prices,sea)
    if storage and ((storage.MeleesOwned or {}).Godhuman or (storage.Backpack or {}).Godhuman or
        (storage.Tools or {}).Godhuman or (tonumber((storage.Melees or {}).Godhuman) or 0)>0) then return "Đã có Godhuman" end
    local styles=Progression.styles and Progression.styles[sea]
    if not storage or not styles or not prices or not storage.MeleesLiveScanDone then return "Chờ dữ liệu võ" end
    for _,name in ipairs(styles) do
        local mastery=Progression.number((storage.Melees or {})[name])
        local price=prices[name]
        if not (storage.MeleesOwned or {})[name] and not (mastery and mastery>0) then
            return "Võ tiếp theo • "..name
        end
        if not mastery or not price then return name.." • Chờ mastery" end
        if mastery<price.NextLevelRequirement then return name.." • "..mastery.."/"..price.NextLevelRequirement end
    end
    return sea==3 and "Đã luyện xong chuỗi Godhuman" or "Đã đủ mastery ở Sea "..sea
end

-- kaigod.lua.txt 4904–4929. Never request more than the remaining capacity.
function Progression.statPlan(stats,level,cap,available,chosen)
    local function read(name)
        local node=stats:FindFirstChild(name)
        local value=node and node:FindFirstChild("Level")
        return value and Progression.number(value.Value)
    end
    if not cap or cap<1 or not available or available<1 then return end
    local name=chosen
    if not name then
        local melee,defense=read("Melee"),read("Defense")
        if not level or level<1 or not melee or not defense then return end
        if defense<cap and (defense<level/80 or cap-melee<100) then name="Defense"
        elseif melee<cap then name="Melee"
        else name="Sword" end
    end
    local value=read(name)
    if value and value<cap then return name,math.min(cap-value,available) end
end

-- Kaitunmax.txt 20571–20601. Merge only complete, validated quantity snapshots.
function Progression.snapshot(service,definitions)
    local keys=service.KEYS
    local rows=service:GetItems(keys.QUANTITY)
    if type(rows)~="table" then return end
    local out,seen={},{}
    local count=0
    for _,item in pairs(rows) do
        count+=1
        if count>8192 then return end
        local amount=Progression.number(item.Value)
        if not amount or not item.ItemId then return end
        if amount==0 then continue end
        if item.NetworkedUID~=nil then
            local key=tostring(item.ItemId)..":"..tostring(item.NetworkedUID)
            if seen[key] then continue end
            seen[key]=true
        end
        local cfg=definitions.match(item.ItemId):unwrap()
        local display=cfg.Display
        local storage=cfg.Index and cfg.Index.StorageKey
        local name=(display.Category=="Blox Fruit" and storage) or display.Name or storage
        if type(name)~="string" or name=="" then return end
        local entry=out[name] or {Name=name,Type=display.Category,Count=0,ItemId=item.ItemId}
        entry.Count+=amount
        entry.Amount=entry.Count
        if keys.MASTERY and (display.Category=="Sword" or name=="Yama" or name=="Tushita") then
            local ok,value=pcall(service.ReadItem,service,keys.MASTERY,item.ItemId,item.NetworkedUID)
            local mastery=ok and Progression.number(value)
            if mastery then entry.Mastery=math.max(entry.Mastery or 0,mastery) end
        end
        out[name]=entry
    end
    if next(out) then return out end
end
function Progression.readItems(storage)
    local ok,result=pcall(function()
        local svc=require(storage.ItemReplicationService)
        return Progression.snapshot(svc,require(storage.ItemConfig))
    end)
    if ok then return result end
end

local function createSecretEngine(localPlayer, FastAttack)
    local ReplicatedStorage=game:GetService("ReplicatedStorage")
    local VirtualInputManager=game:GetService("VirtualInputManager")
    local CommF=ReplicatedStorage.Remotes.CommF_
    local Net=require(ReplicatedStorage.Modules.Net)
    local Settings={["Select Weapon"]="Melee"}
    local connections={}
    local alive=true
    local deadline, owner=0,nil
    local function track(connection)
        connections[connection]=true
        return connection
    end
    local function enabled()
        return alive and Config.SecretQuest and not _G.Stop and SeaIndex==1
    end
    local function guard()
        if not enabled() or owner~=localPlayer.Character or os.clock()>deadline then error("Secret Quest: dừng lượt",0) end
    end
    local function getCharacter()
        local c=localPlayer.Character
        return c,c and c:FindFirstChild("HumanoidRootPart"),c and c:FindFirstChildOfClass("Humanoid")
    end
    local function equipTool(tool)
        local c,_,hum=getCharacter()
        if tool and hum and tool.Parent~=c then hum:EquipTool(tool) end
        return tool
    end
    local function StopTweenNow() TweenController.Stop(false) end
    local function ToTarget(cf)
        guard()
        if typeof(cf)=="Vector3" then cf=CFrame.new(cf) end
        if typeof(cf)=="CFrame" then TweenController.Create(cf) end
    end
    local function HiddenGetDescendantsCached(root)
        return root and root:GetDescendants() or {}
    end
    local function FormatMagnetTime(t) return ("%ds"):format(math.floor(t)) end
    local nextBagRead,bag=0,nil
    local function GetInventoryItems()
        if os.clock()>=nextBagRead then
            nextBagRead=os.clock()+5
            bag=Progression.readItems(ReplicatedStorage)
        end
        local result={}
        if bag then
            for _,row in pairs(bag) do table.insert(result,table.clone(row)) end
            return result
        end
        for k,v in pairs(ScriptStorage.Backpack or {}) do
            if type(v)=="table" and (not v.Name or v.Name==k) then
                local row=table.clone(v)
                row.Name=row.Name or k
                table.insert(result,row)
            end
        end
        return result
    end
    local function clickTarget(mob)
        guard()
        if not mob then
            local tool=owner:FindFirstChildOfClass("Tool")
            if tool then tool:Activate() end
            return
        end
        if mob.Parent~=workspace:FindFirstChild("Enemies") or not CombatController.GetAliveMob(mob) then return end
        FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Melee")
        guard()
        FastAttack:Attack(mob,mob.Name)
    end
    local AimHiddenCannon,AttackHiddenSpot,AutoHiddenDialogue,BuildHiddenSnowman,BuyHiddenFishingGear,ClaimHiddenReward
    local CountFishingBait,CountHiddenMaterial,CreateBossQuest,DetectRod,EnsureHiddenFruit,EquipHiddenWeapon
    local FaceHiddenTarget,FarmHiddenMaterial,FindAwakenedBoss,FindHiddenBoss,FindHiddenEnemy,FindHiddenEnemyMatch
    local FindHiddenEnemyNear,FindHiddenNpc,FindHiddenPromptNear,FindHiddenRaidShip,FindHiddenWaterSpot,FindTaggedPartIn
    local FindTaggedPartNear,FireHiddenCannon,GatherChefIngredients,GetCannonAimState,GetChargedClouds,GetHiddenBossHour
    local GetHiddenDialogueKey,GetHiddenFarmCFrame,GetHiddenFishCount,GetHiddenFruitM1,GetHiddenIsland,GetHiddenMoment
    local GetHiddenQuestDefinition,GetHiddenRaidHint,GetHiddenState,GetNpcPosition,GetPrisonLocation,GoToFisherman
    local HiddenAnnounceDriven,HiddenAnnouncements,HiddenDialogueAvoid,HiddenDialoguePriority,HiddenDodge,HiddenEvent
    local HiddenGoTo,HiddenGoToIsland,HiddenHold,HiddenMaterialMobs,HiddenModules,HiddenMove
    local HiddenNotify,HiddenQuests,HiddenRelease,HiddenRemoteChecks,HiddenSettle,HitChargedCloud
    local HitHiddenPart,HitHiddenTriggers,HoistHiddenFlag,HoldHiddenPrompt,IsHiddenBoss,IsHiddenBossHinted
    local IsHiddenDodging,IsHiddenEnemyMine,IsHiddenTarget,IsHiddenTaskLockValid,KillHiddenEnemy,LeaveHiddenCannon
    local ListHiddenRaidShips,ListenHiddenMoment,ListenHiddenRaidChat,LockHiddenTask,NameWeapon,NotifyHiddenFruitM1
    local OnHiddenEnemyAnimation,OnHiddenEnemySkill,PickHiddenDialogue,PlayHiddenBellTune,PrepareHiddenChef,RunChefsKiss
    local RunFishingCycle,RunHiddenDialogue,RunHiddenFishing,RunHiddenLookout,RunHiddenTempleIntel,RunMagmaOreCave
    local SetCannonAim,SetHiddenStep,ShootHiddenCannon,ShootHiddenGunAt,StopHiddenDodge,TalkFishermanDialogue
    local TalkHiddenNpc,TalkHiddenQuestNpc,TriggerHiddenDodge,TweenHoldUntil,UnlockHiddenTask,UseHiddenSkillAt
    local WatchHiddenEnemy
    local routes={
        {path="Sea1/Colosseum/Legendary Creator Statues",point=Vector3.new(-1345.0699462890625, 12.479999542236328, -2916.699951171875)},
        {path="Sea1/Colosseum/Crowd Favorite",point=Vector3.new(-1345.0699462890625, 12.479999542236328, -2916.699951171875)},
        {path="Sea1/Colosseum/King's Apprentice",point=Vector3.new(-1841.969970703125, 92.26000213623047, -3341.4599609375)},
        {path="Sea1/Desert/Archaeologist's Tablet",point=Vector3.new(869.77001953125, 5.900000095367432, 4454.1201171875)},
        {path="Sea1/Desert/Rescue Hasan",point=Vector3.new(1298.06005859375, 20.18000030517578, 4450.64990234375)},
        {path="Sea1/Desert/Prickly Harvest",point=Vector3.new(869.77001953125, 5.900000095367432, 4454.1201171875)},
        {path="Sea1/Magma Village/Evil Slimes",point=Vector3.new(-5309.4599609375, 18.469999313354492, 8487.2802734375)},
        {path="Sea1/Magma Village/Magma Ore Extraction",point=Vector3.new(-5309.4599609375, 18.469999313354492, 8487.2802734375)},
        {path="Sea1/Magma Village/One Last Eruption",point=Vector3.new(-5309.4599609375, 18.469999313354492, 8487.2802734375)},
        {path="Sea1/Jungle/Zipline Repair",point=Vector3.new(-1235.52001953125, 11.470000267028809, -308.6199951171875)},
        {path="Sea1/Jungle/The Thieving Monkey",point=Vector3.new(-1682.1199951171875, 50.06999969482422, 175.14999389648438)},
        {path="Sea1/Jungle/Banana Tree",point=Vector3.new(-1682.1199951171875, 50.06999969482422, 175.14999389648438)},
        {path="Sea1/SkyArea2/The Tyrant Awakens",point=Vector3.new(-7866.1298828125, 5576.43017578125, -546.75)},
        {path="Sea1/SkyArea2/Echoes Through the Clouds",point=Vector3.new(-7389.5, 5605, 339)},
        {path="Sea1/SkyArea2/Temple Intel",point=Vector3.new(-7389.5, 5605, 339)},
        {path="Sea1/Underwater City/Fishman Karate",point=Vector3.new(61709.12890625, 52.18000030517578, 1067.9599609375)},
        {path="Sea1/Underwater City/Beyond the Bubble",point=Vector3.new(61404.76953125, 25.219999313354492, 1628.8599853515625)},
        {path="Sea1/Underwater City/Pearl of the Deep",point=Vector3.new(61404.76953125, 25.219999313354492, 1628.8599853515625)},
        {path="Sea1/Sky/Electric Fighting Teacher",point=Vector3.new(-4631.240234375, 13.460000038146973, -355.3599853515625)},
        {path="Sea1/Sky/Unexpected Guest",point=Vector3.new(-4808.77001953125, 721.3300170898438, -2668.820068359375)},
        {path="Sea1/Sky/The Clown's Jewels",point=Vector3.new(-4808.77001953125, 721.3300170898438, -2668.820068359375)},
        {path="Sea1/Fountain/Fountain Pipe Repair",point=Vector3.new(5256.22021484375, 76.08999633789062, 4088.06005859375)},
        {path="Sea1/Fountain/Sewer Gangs",point=Vector3.new(5626.81005859375, 85.19000244140625, 3880.14990234375)},
        {path="Sea1/Fountain/Fountain Wire Repair",point=Vector3.new(5256.22021484375, 76.08999633789062, 4088.06005859375)},
        {path="Sea1/Frozen Village/Breaking the Ice",point=Vector3.new(1395.4200439453125, 78.02999877929688, -1305.219970703125)},
        {path="Sea1/Frozen Village/Snowman",point=Vector3.new(1395.4200439453125, 78.02999877929688, -1305.219970703125)},
        {path="Sea1/Frozen Village/Frozen Defense",point=Vector3.new(1395.4200439453125, 78.02999877929688, -1305.219970703125)},
        {path="Sea1/Prison/Don Megalo",point=Vector3.new(5201.2001953125, 19.549999237060547, 735.9299926757812)},
        {path="Sea1/Prison/Escape from Alcatraz",point=Vector3.new(5201.2001953125, 19.549999237060547, 735.9299926757812)},
        {path="Sea1/Prison/Lever Jailbreak",point=Vector3.new(5201.2001953125, 19.549999237060547, 735.9299926757812)},
        {path="Sea1/Pirate Village/Chef's Kiss",point=Vector3.new(-1151.81005859375, 17.299999237060547, 3861.56005859375)},
        {path="Sea1/Pirate Village/Tavern Brawl",point=Vector3.new(-1151.81005859375, 17.299999237060547, 3861.56005859375)},
        {path="Sea1/Pirate Village/Windmill Maintenance",point=Vector3.new(-1151.81005859375, 17.299999237060547, 3861.56005859375)},
        {path="Sea1/Marine Fortress/Battle Plans",point=Vector3.new(-4828.47998046875, 235.6999969482422, 3844.6201171875)},
        {path="Sea1/Marine Fortress/Fortress Flagpole",point=Vector3.new(-4828.47998046875, 235.6999969482422, 3844.6201171875)},
        {path="Sea1/Marine Fortress/Fortress Under Fire",point=Vector3.new(-4828.47998046875, 235.6999969482422, 3844.6201171875)},
        {path="Sea1/Middle Town/Early Access",point=Vector3.new(-1044.5, 26, 1683)},
        {path="Sea1/Middle Town/Lookout",point=Vector3.new(-703.1699829101562, 9.550000190734863, 1575.18994140625)},
        {path="Sea1/Middle Town/X Marks The Spot",point=Vector3.new(-703.1699829101562, 9.550000190734863, 1575.18994140625)},
    }
NameWeapon = function(kind, returnTool)
    local activeFruit = ""
    if kind == "Blox Fruit" then pcall(function() activeFruit = tostring(localPlayer.Data.DevilFruit.Value) end) end

    local function normalizeToolName(value)
        return string.lower((tostring(value or ""):gsub("[%s%-]+", "")))
    end

    local function matches(tool)
        if not tool:IsA("Tool") then
            return false
        end
        if kind ~= "Blox Fruit" then
            return tool.ToolTip == kind
        end
        if tool:FindFirstChild("EatRemote") then
            return false
        end
        if tool.ToolTip == "Blox Fruit" then
            return true
        end
        local toolName = normalizeToolName(tool.Name)
        local fruitName = normalizeToolName(activeFruit)
        return activeFruit ~= "" and (toolName == fruitName or fruitName:sub(1, #toolName) == toolName or toolName:sub(1, #fruitName) == fruitName)
    end

    local function scan(container)
        if not container then
            return nil
        end
        for _, tool in ipairs(container:GetChildren()) do
            if matches(tool) then
                return tool
            end
        end
    end
    local tool = scan(localPlayer.Character) or scan(localPlayer:FindFirstChild("Backpack"))
    if tool then
        return returnTool and tool or tool.Name
    end
    return nil
end
DetectRod = function()
    local c = localPlayer.Character
    local rodData = c and c:FindFirstChild("FishingRodData", true)
    if rodData then
        return rodData.Parent
    end
    for _,tool in ipairs(localPlayer.Backpack:GetChildren()) do
        if tool:FindFirstChild("FishingRodData") then
            return tool
        end
    end
end

local FishingRequest = ReplicatedStorage:FindFirstChild("FishReplicated") and ReplicatedStorage.FishReplicated:FindFirstChild("FishingRequest")
local FishingRemote
pcall(function() FishingRemote = Net and Net:RemoteEvent("FishingRemote", true) end)
local fishingListenerInstalled = false
RunFishingCycle = function()
    local c, hrp = getCharacter()
    local rod = DetectRod()
    if not rod or not FishingRequest then
        return
    end
    if rod.Parent == localPlayer.Backpack then equipTool(rod); task.wait(0.4); return end
    local state = rod:GetAttribute("ServerState")
    if not fishingListenerInstalled and FishingRemote then
        fishingListenerInstalled = true
        track(FishingRemote.OnClientEvent:Connect(function(plr, action)
            if plr == localPlayer and action == "SpawnFishOnBob" and enabled() then
                task.spawn(function()
                    task.wait(0.2)
                    pcall(function() FishingRequest:InvokeServer("Catching", true, {fastBite=true}) end)
                    task.wait(1.7)
                    pcall(function() FishingRequest:InvokeServer("Catch",1,1,1) end)
                    pcall(function() FishingRequest:InvokeServer("Catch",1,0,1) end)
                end)
            end
        end))
    end
    if not state or state == "ReeledIn" then
        pcall(function() FishingRequest:InvokeServer("StartCasting") end)
        task.wait(0.35)
        local water = HiddenEvent and HiddenEvent.fishWater or (hrp.Position + hrp.CFrame.LookVector * 60)
        pcall(function() FishingRequest:InvokeServer("CastLineAtLocation", water, 98, true) end)
    elseif state == "Biting" then
        pcall(function() FishingRequest:InvokeServer("Catching", true, {fastBite=true}) end)
    end
end
    -- Secret quest task engine
HiddenEvent = {
        progress = {},
        checked = 0,
        current = nil,
        step = "Idle",
        handlers = {},
        skipped = {},
        lastNotify = {},
    }

    HiddenNotify = function(text) SetTask("SideTask",tostring(text)) end
    SetHiddenStep = function(text)
      HiddenEvent.step = tostring(text)
      SetTask("MainTask", ("Secret %d/40 • %s • %s"):format(HiddenEvent.done or 0,HiddenEvent.current or "Sea 1",HiddenEvent.step))
    end
    HiddenModules = setmetatable({}, { __index = function(arg, arg2)
        local handlers = {
            Controller = function()
                return require(ReplicatedStorage.Controllers.BonusMomentsController)
            end,
            Guide = function()
                return require(ReplicatedStorage.BonusMomentsGuide)
            end,
            Map = function()
                return require(ReplicatedStorage.Definitions.Map)
            end,
            NpcList = function()
                return require(ReplicatedStorage.NPCManager.NPCList)
            end,
            Dialogues = function()
                return require(ReplicatedStorage.DialoguesList)
            end,
            RegisterAttack = function()
                return ReplicatedStorage.Modules.Net:WaitForChild("RE/RegisterAttack", 5)
            end,
            RegisterHit = function()
                return require(ReplicatedStorage.Modules.Net):RemoteEvent("RegisterHit", true)
            end,
        }

        local v6 = handlers[arg2] and handlers[arg2]()
        rawset(arg, arg2, v6)
        return v6
    end })

    GetHiddenIsland = function(arg)
        HiddenEvent.islands = HiddenEvent.islands or {}

        if HiddenEvent.islands[arg] == nil then
            local v6 = HiddenModules.Map.findCurrentMap()
            local v7 = pairs
            local islands = v6 and v6.Islands or {}

            for _, island in v7(islands) do
                if island.Index.Key == arg then
                    HiddenEvent.islands[arg] = island
                end
            end
        end

        return HiddenEvent.islands[arg]
    end

    GetHiddenMoment = function(arg)
        return HiddenModules.Controller:GetLoadedMoments()[arg]
    end

    GetHiddenQuestDefinition = function(name)
        for _, quest in ipairs(HiddenQuests or {}) do
            if quest.Name == name then
                return quest
            end
        end
        return nil
    end

    IsHiddenTaskLockValid = function(progress)
        local name = HiddenEvent.taskLock
        if not name then
            return false
        end

        local quest = GetHiddenQuestDefinition(name)
        if not quest then
            HiddenEvent.taskLock = nil
            HiddenEvent.taskLockSince = nil
            return false
        end

        local key = "Sea1/" .. quest.Island .. "/" .. quest.Name
        if progress and progress[key] == true then
            HiddenEvent.taskLock = nil
            HiddenEvent.taskLockSince = nil
            return false
        end

        local moment = GetHiddenMoment(name)

        if moment and moment.Active ~= false then
            HiddenEvent.taskLockSince = HiddenEvent.taskLockSince or tick()
            return true
        end

        if tick() - (HiddenEvent.taskLockSince or tick()) <= 15 then
            return true
        end

        HiddenEvent.taskLock = nil
        HiddenEvent.taskLockSince = nil
        return false
    end

    LockHiddenTask = function(name)
        if not name then
            return
        end
        if HiddenEvent.taskLock ~= name then
            HiddenEvent.taskLock = name
            HiddenEvent.taskLockSince = tick()
            print("[SecretQuest][Priority] LOCK " .. tostring(name))
        end
    end

    UnlockHiddenTask = function(name, reason)
        if HiddenEvent.taskLock == name then
            print("[SecretQuest][Priority] UNLOCK " .. tostring(name) .. (reason and (" | " .. tostring(reason)) or ""))
            HiddenEvent.taskLock = nil
            HiddenEvent.taskLockSince = nil
        end
    end

    HiddenRelease = function()
        local anchored = HiddenEvent.anchored

        if anchored and anchored.Parent then
            anchored.Anchored = false
        end

        HiddenEvent.anchored = nil
    end

    HiddenMove = function(arg)
        HiddenRelease()

        if enabled() then
            ToTarget(arg)
        end
    end

    HiddenGoTo = function(arg, arg2)
        if localPlayer:DistanceFromCharacter(arg) <= (arg2 or 8) then
            return true
        end
        HiddenMove(CFrame.new(arg))
        return false
    end

    HiddenGoToIsland = function(arg)
        local v6 = GetHiddenIsland(arg)
        if not v6 then
            return
        end
        SetHiddenStep("Travel to " .. arg)
        local position = v6.TeleportPoints[1].Position
        local v7 = nil

        for _, child in ipairs(workspace._WorldOrigin.Locations:GetChildren()) do
            if child.Name == v6.Reference.Location then
                local magnitude = (child.Position - v6.World.Position).Magnitude

                if not v7 or magnitude < v7 then
                    position = child.Position
                    v7 = magnitude
                end
            end
        end

        return HiddenGoTo(position + Vector3.new(0, 30, 0), 150)
    end

    HiddenHold = function(arg)
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            return
        end

        if (humanoidRootPart.Position - arg.Position).Magnitude > 3 then
            HiddenMove(arg)
            return
        end

        if HiddenEvent.anchored ~= humanoidRootPart then
            humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
            humanoidRootPart.Anchored = true
            HiddenEvent.anchored = humanoidRootPart
        end

        HiddenEvent.holdTime = tick()
        TweenHoldUntil = tick() + 1
    end


    HiddenDialoguePriority = {
        "not this time",
        "help hasan",
        "return the hat",
        "you're welcome",
        "hand over",
        "claim",
        "reward",
        "i'll get it",
        "accept",
        "let's go",
        "start",
        "yes",
        "sure",
        "okay",
        "go on",
        "continue",
        "so go get it back",
    }

    HiddenDialogueAvoid = {
        "walk away",
        "leave",
        "nevermind",
        "never mind",
        "not now",
        "maybe later",
        "no thanks",
        "no, ",
        "cancel",
        "skip",
        "bye",
        "goodbye",
        "forget it",
        "i'll pass",
        "decline",
        "quit",
        "exit",
        "stop",
    }

    PickHiddenDialogue = function(arg)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        if not DialogueController.Active then
            return false
        end
        local ok, result = pcall(DialogueController.getActiveDialogue)
        ok = ok and result and result._pageStack and result._pageStack[#result._pageStack]
        if not ok then
            return false
        end
        local options2 = ok._options or {}
        if #options2 == 0 then
            pcall(DialogueController.advance)
            return false
        end
        local v6 = ipairs
        arg = arg or {}

        for _, v7 in v6(arg) do
            for _, v8 in ipairs(options2) do
                if string.find(string.lower(type(v8._text) == "table" and table.concat(v8._text, " ") or tostring(v8._text)), string.lower(v7), 1, true) then
                    pcall(DialogueController.select, v8)
                    return true
                end
            end
        end

        return false
    end

    AutoHiddenDialogue = function()
        if tick() < (HiddenEvent.talking or 0) then
            HiddenEvent.strayDialogue = nil
            return
        end

        if PickHiddenDialogue(HiddenDialoguePriority) then
            HiddenEvent.strayDialogue = nil
            return
        end
        local DialogueController = require(ReplicatedStorage.DialogueController)
        local ok, result = pcall(DialogueController.getActiveDialogue)
        local pageStack = DialogueController.Active and ok and result and result._pageStack and result._pageStack[#result._pageStack]

        if pageStack then
            pageStack = #(pageStack._options or {}) > 0
        end

        if pageStack then
            pageStack = tick() > (HiddenEvent.dialogueBusy or 0)
        end

        if pageStack then
            HiddenEvent.strayDialogue = HiddenEvent.strayDialogue or tick()
            local strayDialogue = HiddenEvent.strayDialogue

            if tick() - strayDialogue > 1.5 then
                HiddenEvent.strayDialogue = nil
                pcall(DialogueController.close)
            end
        else
            HiddenEvent.strayDialogue = nil
        end
    end


    HiddenMaterialMobs = {
        ["Yeti Fur"] = { mobs = { "Snow Bandit", "Snowman" }, center = Vector3.new(1350, 60, -1300) },
        Leather = { mobs = { "Brute", "Pirate" }, center = Vector3.new(-1436, 28, 4357) },
        ["Scrap Metal"] = { mobs = { "Brute", "Pirate" }, center = Vector3.new(-1436, 28, 4357) },
        ["Magma Ore"] = { mobs = { "Military Soldier", "Military Spy" }, center = Vector3.new(-5300, 20, 8500) },
        ["Angel Wings"] = { mobs = { "Shanda" }, center = Vector3.new(-7783, 5576, -519) },
        ["Fish Tail"] = { mobs = { "Fishman Warrior", "Fishman Commando" }, center = Vector3.new(61000, 23, 1300) },
    }

    CountHiddenMaterial = function(arg)
        local v6, v7, v8 = ipairs(GetInventoryItems() or {})
        local n = 0

        for _, v9 in v6, v7, v8 do
            if tostring(v9.Name) == arg then
                n = tonumber(v9.Count) or tonumber(v9.Amount) or 1
            end
        end

        return n
    end

    FarmHiddenMaterial = function(arg, arg2)
        local v6 = HiddenMaterialMobs[arg]
        if not v6 then
            return
        end
        arg2 = arg2 or 1
        local now = tick()
        local now2 = tick()
        local str2

        while true do
            guard()

            local center = v6.center
            if arg == "Angel Wings" then
                pcall(function()
                    local spawnFolder = ReplicatedStorage:FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")
                    local marker = spawnFolder and spawnFolder:FindFirstChild("Shanda")
                    if marker then
                        center = marker:GetPivot().Position
                    end
                end)
            end
            local v7 = FindHiddenEnemy(v6.mobs, center, 1500)

            if not v7 then
                HiddenGoTo(center, 120)
                str2 = "Look for " .. v6.mobs[1] .. " to farm " .. arg
                task.wait(0.2)
            else
                str2 = "Farm " .. arg .. " from " .. v7.Name
                HiddenEvent.stallGrace = tick() + 20
                HiddenMove(GetHiddenFarmCFrame(v7))
                clickTarget(v7, true)
                task.wait()
            end

            local flag

            if tick() - now2 > 4 then
                local now3 = tick()

                if not (arg2 <= CountHiddenMaterial(arg)) then
                    now2 = now3
                    flag = tick() - now > 45 or not enabled()

                    if flag then
                        break
                    else
                        continue
                    end
                end
            else
                flag = tick() - now > 45 or not enabled()

                if flag then
                    break
                else
                    continue
                end
            end

            break
        end

        return str2
    end

    FindHiddenWaterSpot = function()
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not humanoidRootPart then
            return
        end
        local GetWaterHeightAtLocation = require(ReplicatedStorage.Util.GetWaterHeightAtLocation)
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        raycastParams.FilterDescendantsInstances = { localPlayer.Character, workspace.Characters, workspace.Enemies }

        local function fn(arg)
            local ok, result = pcall(GetWaterHeightAtLocation, arg)
            return ok and tonumber(result)
        end

        local function fn2(arg, arg2)
            local hit = workspace:Raycast(Vector3.new(arg.X, arg2 + 200, arg.Z), Vector3.new(0, -500, 0), raycastParams)
            return hit and hit.Position or nil
        end

        for i_ = 15, 400, 15 do
            for i_2 = 0, 11 do
                local v6 = math.rad(i_2 * 30)
                local sin = math.sin
                local vector = Vector3.new(math.cos(v6), 0, sin(v6))
                local n = humanoidRootPart.Position + vector * i_
                local v7 = fn(n)

                if v7 then
                    local v8 = fn2(n, v7)

                    if v8 and v8.Y >= v7 - 1 then
                        local n3 = n + vector * 14
                        local v9 = fn(n3)
                        local v10 = v9 and fn2(n3, v9)
                        if v9 and (not v10 or v10.Y < v9 - 2) then
                            return Vector3.new(v8.X, v8.Y + 3, v8.Z), Vector3.new(n3.X, v9, n3.Z)
                        end
                    end
                end
            end
        end
    end

    TalkFishermanDialogue = function(arg, arg2, arg3)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        HiddenEvent.dialogueBusy = tick() + (arg3 or 20) + 4
        pcall(DialogueController.close)
        task.wait(0.4)
        local fisherman = HiddenModules.NpcList.List.Fisherman
        if not fisherman then
            return false
        end
        local ok, result = pcall(fisherman.DialogueCallback)
        if not ok or not result then
            return false
        end
        task.spawn(pcall, DialogueController.start, result)
        local now = tick()
        local n = 1

        while true do
            guard()
            task.wait(0.4)
            local ok2, result2 = pcall(DialogueController.getActiveDialogue)
            local pageStack = ok2 and result2 and result2._pageStack and result2._pageStack[#result2._pageStack]

            if pageStack then
                local options2 = pageStack._options or {}

                if #options2 == 0 then
                    pcall(DialogueController.advance)
                else
                    local v6 = nil

                    for _, v7 in ipairs(options2) do
                        local v8 = string.lower(type(v7._text) == "table" and table.concat(v7._text, " ") or tostring(v7._text))
                        local v9 = ipairs
                        local tbl9 = arg or {}

                        for _, v10 in v9(tbl9) do
                            if not v6 and string.find(v8, string.lower(v10), 1, true) then
                                v6 = v7
                            end
                        end
                    end

                    pcall(DialogueController.select, v6 or options2[1])
                    n += 1
                end
            end

            local flag = arg2 and arg2() or n > 6

            if not flag then
                flag = tick() - now > (arg3 or 15)
            end

            if not flag then
                continue
            end
            break
        end

        task.wait(0.5)
        pcall(DialogueController.close)
        return arg2 and arg2() or true
    end

    GoToFisherman = function()
        local fisherman = workspace.NPCs:FindFirstChild("Fisherman")
        fisherman = fisherman and fisherman:GetPivot().Position or Vector3.new(1065, 6, -1083)
        if localPlayer:DistanceFromCharacter(fisherman) <= 12 then
            return true
        end

        if enabled() then
            return HiddenSettle(fisherman + Vector3.new(0, 1.5, 4), 10)
        end
        ToTarget(CFrame.new(fisherman + Vector3.new(0, 1.5, 4)))
        return false
    end

    CountFishingBait = function(arg)
        local v6 = ipairs
        local tbl9 = GetInventoryItems() or {}

        for _, v7 in v6(tbl9) do
            if tostring(v7.Name) == arg then
                return tonumber(v7.Count) or tonumber(v7.Amount) or 1
            end
        end

        return 0
    end

    BuyHiddenFishingGear = function(arg)
        local selectBait = arg or Settings["Select Bait"] or "Basic Bait"
        if DetectRod() and CountFishingBait(selectBait) > 0 then
            return true
        end

        if not GoToFisherman() then
            return false
        end

        if tick() - (HiddenEvent.rodAsked or 0) < 20 then
            return DetectRod() ~= nil
        end
        HiddenEvent.rodAsked = tick()

        if not DetectRod() then
            TalkFishermanDialogue({ "Thanks" }, function()
                return DetectRod() ~= nil
            end, 15)
        end

        if DetectRod() and CountFishingBait(selectBait) <= 0 then
            local v6 = CountFishingBait(selectBait)

            if not Config.SecretBuyGear then SetHiddenStep("Cần Basic Bait") return false end
            TalkFishermanDialogue({ "Bait", selectBait, "Craft", "Buy", "Confirm", "Yes" }, function()
                return CountFishingBait(selectBait) > v6
            end, 20)
        end

        return DetectRod() ~= nil
    end

    RunHiddenFishing = function()
        if not DetectRod() then
            if not BuyHiddenFishingGear() then
                HiddenNotify("Getting a Fishing Rod from the Fisherman for Chef's Kiss", "chefrod", "start")
                return "Get a Fishing Rod from the Fisherman"
            end
            DetectRod()
        end

        local selectBait = Settings["Select Bait"] or "Basic Bait"
        local fishingData = localPlayer.Data:FindFirstChild("FishingData")
        fishingData = fishingData and fishingData:GetAttribute("SelectedBait")

        if not fishingData or fishingData == "None" then
            if CountFishingBait(selectBait) > 0 then
                CommF:InvokeServer("LoadItem", selectBait, { "Usables" })
                task.wait(0.5)
            elseif not BuyHiddenFishingGear(selectBait) then
                return "Buy fishing bait from the Fisherman"
            end
        end

        local fishSpot = HiddenEvent.fishSpot

        if fishSpot then
            fishSpot = tick() - (HiddenEvent.fishSpotAt or 0) > 120
        end

        if fishSpot then
            HiddenEvent.fishSpot = nil
        end

        if not HiddenEvent.fishSpot then
            local v6 = HiddenEvent
            local v7 = HiddenEvent
            local v8, v9 = FindHiddenWaterSpot()
            v6.fishSpot = v8
            v7.fishWater = v9
            HiddenEvent.fishSpotAt = tick()
        end

        local fishSpot2 = HiddenEvent.fishSpot
        if not fishSpot2 then
            return "Looking for a shore to fish from"
        end

        if localPlayer:DistanceFromCharacter(fishSpot2) > 10 then
            HiddenMove(CFrame.new(fishSpot2, HiddenEvent.fishWater or fishSpot2 + Vector3.new(0, 0, 5)))
            return "Go to the shore to fish"
        end
        HiddenHold(CFrame.new(fishSpot2, HiddenEvent.fishWater or fishSpot2 + Vector3.new(0, 0, 5)))
        pcall(RunFishingCycle)
        task.wait(0.4)
        return "Fishing at the shore for Chef's Kiss"
    end

    GetHiddenFishCount = function()
        local tbl9 = {}

        for _, child in ipairs(ReplicatedStorage.FishReplicated.FishData:GetChildren()) do
            tbl9[child.Name] = true
        end

        local v6, v7, v8 = ipairs(GetInventoryItems() or {})
        local n = 0

        for _, v9 in v6, v7, v8 do
            if tbl9[tostring(v9.Name)] then
                n += tonumber(v9.Count) or 1
            end
        end

        return n
    end

    PrepareHiddenChef = function(arg)
        if arg["Sea1/Pirate Village/Chef's Kiss"] == true then
            return
        end

        if CountHiddenMaterial("Yeti Fur") < 1 then
            HiddenEvent.current = "Chef's Kiss"
            HiddenEvent.prepUntil = tick() + 60
            SetHiddenStep(FarmHiddenMaterial("Yeti Fur", 1) or "Farm Yeti Fur for Chef's Kiss")
            return true
        end

        if GetHiddenFishCount() < 1 then
            HiddenEvent.current = "Chef's Kiss"
            HiddenEvent.prepUntil = tick() + 60
            SetHiddenStep(RunHiddenFishing() or "Fishing for Chef's Kiss")
            return true
        end

        HiddenEvent.prepUntil = nil
    end

    GatherChefIngredients = function()
        local text = HiddenEvent.chefMissing and HiddenEvent.chefMissing.text or ""
        local v6 = string.lower(text)

        for k in pairs(HiddenMaterialMobs) do
            if string.find(text, k, 1, true) and CountHiddenMaterial(k) < 1 then
                local v7 = FarmHiddenMaterial(k)
                if v7 then
                    return v7
                end
            end
        end

        local flag = string.find(v6, "fish", 1, true) ~= nil

        if not flag then
            for _, child in ipairs(ReplicatedStorage.FishReplicated.FishData:GetChildren()) do
                if string.find(text, child.Name, 1, true) then
                    flag = true
                    break
                end
            end
        end

        if flag then
            local v7 = RunHiddenFishing()
            if v7 then
                return v7
            end
        end

        if string.find(v6, "material", 1, true) or string.find(v6, "ingredient", 1, true) then
            for k in pairs(HiddenMaterialMobs) do
                if CountHiddenMaterial(k) > 0 then
                    return
                end
            end

            local v7 = FarmHiddenMaterial("Yeti Fur", 1)
            if v7 then
                return v7
            end
        end
    end


    TalkHiddenQuestNpc = function(arg, arg2)
        pcall(function()
            local v6 = HiddenModules.NpcList.List[arg].DialogueCallback()

            if type(v6) == "table" and type(v6.Get) == "function" then
                v6:Get()
            end
        end)

        task.wait(0.6)
        local v6 = GetHiddenDialogueKey(arg)

        if v6 then
            pcall(HiddenModules.Guide.interactQuestGiver, v6)
        end

        return RunHiddenDialogue(arg2, 10)
    end

    RunHiddenDialogue = function(arg, arg2)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        local now = tick()
        HiddenEvent.dialogueBusy = tick() + (arg2 or 12) + 2
        local flag = false

        while true do
            guard()
            task.wait(0.3)
            HiddenEvent.stallGrace = tick() + 20

            if PickHiddenDialogue(arg) then
                flag = true
            end

            local flag2 = flag and not DialogueController.Active

            if not flag2 then
                flag2 = tick() - now > (arg2 or 12)
            end

            if not flag2 then
                continue
            end
            break
        end

        if flag and DialogueController.Active then
            task.wait(1)
            pcall(DialogueController.close)
        end

        return flag
    end

    HiddenSettle = function(arg, arg2)
        if not HiddenGoTo(arg, arg2) then
            HiddenEvent.arrived = nil
            return false
        end
        HiddenHold(CFrame.new(arg))
        HiddenEvent.arrived = HiddenEvent.arrived or tick()

        if not game:GetService("CollectionService"):HasTag(localPlayer, "Teleporting") then
            HiddenEvent.teleportTag = nil
        else
            HiddenEvent.teleportTag = HiddenEvent.teleportTag or tick()
        end

        local arrived = HiddenEvent.arrived
        local flag = tick() - arrived > 1.5

        if flag then
            flag = not HiddenEvent.teleportTag

            if not flag then
                local teleportTag = HiddenEvent.teleportTag
                flag = tick() - teleportTag > 6
            end
        end

        return flag
    end

    ListenHiddenMoment = function(arg, arg2)
        return track(ReplicatedStorage.Remotes.BonusMomentsRemoteEvent.OnClientEvent:Connect(function(arg3, arg4, ...)
            if arg3 == arg then
                arg2(arg4, ...)
            end
        end))
    end

    HitHiddenPart = function(arg)
        if localPlayer:DistanceFromCharacter(arg.Position) > 12 then
            HiddenMove(arg.CFrame * CFrame.new(0, 0, 6))
            return
        end
        HiddenHold(localPlayer.Character.HumanoidRootPart.CFrame)
        EquipHiddenWeapon("Melee")

        if os.clock() - (HiddenEvent.lastHit or 0) >= 0.4 then
            HiddenEvent.lastHit = os.clock()
            HiddenModules.RegisterAttack:FireServer(0.3)
            HiddenModules.RegisterHit:FireServer(arg)
        end
    end

    IsHiddenEnemyMine = function(arg)
        local attribute = arg:GetAttribute("LocalEnemy")
        if attribute and attribute ~= localPlayer.Name then
            return false
        end
        local num = tonumber(arg:GetAttribute("BossEngagedWith"))
        if num and num ~= localPlayer.UserId and not arg:GetAttribute("BossIndicatorAwakened") then
            return false
        end
        return true
    end

    IsHiddenTarget = function(arg)
        local humanoid = arg and arg.Parent and arg:FindFirstChildWhichIsA("Humanoid")
        return humanoid ~= nil and humanoid.Health > 0 and arg:FindFirstChild("HumanoidRootPart") ~= nil and IsHiddenEnemyMine(arg)
    end

    FindHiddenEnemyNear = function(arg, arg2)
        local huge = math.huge
        local v6 = nil

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if IsHiddenTarget(child) and (child:GetPivot().Position - arg).Magnitude <= arg2 then
                local v7 = localPlayer:DistanceFromCharacter(child:GetPivot().Position)

                if v7 < huge then
                    huge = v7
                    v6 = child
                end
            end
        end

        return v6
    end

    FindHiddenEnemy = function(arg, arg2, arg3)
        local huge = math.huge
        local v6 = nil

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if table.find(arg, child.Name) and IsHiddenTarget(child) and (child:GetPivot().Position - arg2).Magnitude <= arg3 then
                local v7 = localPlayer:DistanceFromCharacter(child:GetPivot().Position)

                if v7 < huge then
                    huge = v7
                    v6 = child
                end
            end
        end

        return v6
    end

    HiddenDodge = { untilTime = 0, target = nil, animations = {}, connection = nil, watching = false }
    IsHiddenDodging = function()return HiddenDodge.target~=nil and tick()<HiddenDodge.untilTime;end
    TriggerHiddenDodge = function(c)if HiddenDodge.target then HiddenDodge.untilTime=math.max(HiddenDodge.untilTime,tick()+math.clamp(c,0.3,8));end;end

    IsHiddenBoss = function(arg)
        if arg:GetAttribute("BossIndicatorAwakened") then
            return true
        end
        local v6 = ipairs
        local tbl9 = HiddenQuests or {}

        for _, v7 in v6(tbl9) do
            if v7.BossNames and table.find(v7.BossNames, arg.Name) then
                return true
            end
        end

        return false
    end

    OnHiddenEnemyAnimation = function(track)
        if track.Looped then
            return
        end

        local animationId = track.Animation and track.Animation.AnimationId or ""
        local now = tick()
        local record = HiddenDodge.animations[animationId]

        if not record or now - record.since > 20 then
            record = {count = 0, since = now}
            HiddenDodge.animations[animationId] = record
        end

        record.count += 1
        if record.count > 4 then
            return
        end

        task.wait(0.05)
        if track.IsPlaying and track.Length >= 0.9 then
            TriggerHiddenDodge(track.Length / math.max(track.Speed, 0.1) + 0.3)
        end
    end

    OnHiddenEnemySkill = function(object)
        if not HiddenDodge.target then
            return
        end
        if not object:IsA("BodyGyro") and not object:IsA("BodyPosition")
            and not string.find(object.Name, "KiBlast", 1, true) then
            return
        end

        local model = object.Parent
        while model and model.Parent ~= workspace.Enemies do
            model = model.Parent
        end

        local root = model and model:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end
        if model ~= HiddenDodge.target and localPlayer:DistanceFromCharacter(root.Position) > 70 then
            return
        end

        local startedAt = tick()
        TriggerHiddenDodge(1)
        while object.Parent and HiddenDodge.target and tick() - startedAt < 8 do
            TriggerHiddenDodge(0.5)
            task.wait(0.2)
        end
    end

    WatchHiddenEnemy = function(target)
        if HiddenDodge.target == target then
            return
        end
        StopHiddenDodge()
        HiddenDodge.target = target
        local humanoid = target:FindFirstChildOfClass("Humanoid")

        if humanoid then
            humanoid = humanoid:FindFirstChildOfClass("Animator") or humanoid
        end

        if humanoid then
            HiddenDodge.connection = humanoid.AnimationPlayed:Connect(OnHiddenEnemyAnimation)
        end

        if not HiddenDodge.watching then
            HiddenDodge.watching = true
            track(workspace.Enemies.DescendantAdded:Connect(OnHiddenEnemySkill))
        end
    end

    StopHiddenDodge = function()
        if HiddenDodge.connection then
            HiddenDodge.connection:Disconnect()
            HiddenDodge.connection = nil
        end

        table.clear(HiddenDodge.animations)
        HiddenDodge.target = nil
        HiddenDodge.untilTime = 0
    end
GetHiddenFarmCFrame = function(character)
    local root = character.HumanoidRootPart
    local useFruit = Settings["Select Weapon"] == "Blox Fruit"
    local height = HiddenEvent.farmHeight or (useFruit and (20) or 20)
    local verticalOffset = height

    if IsHiddenDodging() then
        verticalOffset = verticalOffset + (IsHiddenBoss(character) and 40 or 25)
    end

    local horizontalOffset = useFruit and -7 or 7
    return root.CFrame * CFrame.new(horizontalOffset, verticalOffset, 0)
end

    KillHiddenEnemy = function(fighting)
        local now = tick()
        local v6 = IsHiddenBoss(fighting)
        local n = v6 and 180 or 45
        HiddenEvent.fighting = fighting
        WatchHiddenEnemy(fighting)

        while true do
            guard()
            task.wait()

            if not fighting:FindFirstChild("HumanoidRootPart") then
                break
            else

                if not v6 then
                end

                local humanoidRootPart = fighting:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart then
                    local cFrame = humanoidRootPart.CFrame
                end

                HiddenMove(GetHiddenFarmCFrame(fighting))
                clickTarget(fighting, true)
                local manualNoLongerAllowsCurrent = HiddenEvent.manualAllowedTasks ~= nil
                    and not HiddenEvent.manualAllowedTasks[HiddenEvent.current]
                if not (not IsHiddenTarget(fighting) or not enabled() or manualNoLongerAllowsCurrent or tick() - now > n) then
                    continue
                end
                break
            end
        end

        HiddenEvent.fighting = nil
        StopHiddenDodge()
    end

    GetHiddenDialogueKey = function(arg)
        local v6 = HiddenModules.NpcList.List[arg]
        local tbl9 = {}
        local fn = nil

        fn = function(arg2, arg3)
            if type(arg2) ~= "function" or tbl9[arg2] or arg3 > 3 then
                return nil
            end
            tbl9[arg2] = true
            local ok, result = pcall(function() return debug.getconstants(arg2) end)
            local v7 = ipairs
            local tbl10 = ok and result or {}

            for _, v8 in v7(tbl10) do
                if type(v8) == "string" and rawget(HiddenModules.Dialogues, v8) ~= nil then
                    return v8
                end
            end

            local ok2, result2 = pcall(function() return debug.getupvalues(arg2) end)
            local v8 = pairs
            result2 = ok2 and result2 or {}

            for _, v9 in v8(result2) do
                local flag = fn(v9, arg3 + 1) or type(v9) == "table" and fn(rawget(v9, "original"), arg3 + 1)
                if flag then
                    return flag
                end
            end
        end

        return fn(v6 and v6.DialogueCallback, 0)
    end

    FindHiddenNpc = function(arg, arg2)
        for _, v6 in ipairs({ workspace.NPCs, ReplicatedStorage.NPCs }) do
            for _, child in ipairs(v6:GetChildren()) do
                if child:IsA("Model") and (child:GetPivot().Position - arg).Magnitude <= arg2 then
                    return child
                end
            end
        end
    end

    ClaimHiddenReward = function()
        local v6 = HiddenModules.Guide.getRewardTracker()
        local target = v6 and v6.Options and v6.Options.Target
        HiddenEvent.rewardSeen = HiddenEvent.rewardSeen or {}

        if typeof(target) == "Vector3" then
            HiddenEvent.rewardSeen[tostring(target)] = { position = target, time = tick() }
        end

        local rewardLock = HiddenEvent.rewardLock
        local v7 = rewardLock and HiddenEvent.rewardSeen[tostring(rewardLock)]
        local flag = not v7
        local flag2

        if flag then
            flag2 = flag
        else
            local time_ = v7.time
            flag2 = tick() - time_ > 8
        end

        if not flag2 then
            flag2 = tick() < (HiddenEvent.skipped["Reward:" .. tostring(rewardLock)] or 0)
        end

        if flag2 then
            local v8 = nil
            rewardLock = nil

            for k, v9 in pairs(HiddenEvent.rewardSeen) do
                local v10 = localPlayer:DistanceFromCharacter(v9.position)
                local time_ = v9.time
                local flag3 = tick() - time_ <= 8

                if flag3 then
                    flag3 = tick() >= (HiddenEvent.skipped["Reward:" .. k] or 0)
                end

                if flag3 and (not v8 or v10 < v8) then
                    rewardLock = v9.position
                    v8 = v10
                end
            end

            HiddenEvent.rewardLock = rewardLock
        end

        if typeof(rewardLock) ~= "Vector3" then
            return false
        end
        local reward = tostring(rewardLock)
        local v8 = FindHiddenNpc(rewardLock, 15)
        HiddenEvent.current = "Claim Reward"
        SetHiddenStep("Talk to " .. (v8 and v8.Name or "the quest giver") .. " for reward")
        if not v8 then
            HiddenGoTo(rewardLock + Vector3.new(0, 5, 0), 20)
            return true
        end

        if HiddenSettle(rewardLock + Vector3.new(0, 1.5, 4), 10) then
            HiddenEvent.dialogueBusy = tick() + 12

            pcall(function()
                local v9 = HiddenModules.NpcList.List[v8.Name].DialogueCallback()

                if type(v9) == "table" and type(v9.Get) == "function" then
                    v9:Get()
                end
            end)

            task.wait(1)
            local v9 = HiddenModules.Guide.getRewardTracker()
            local v10 = GetHiddenDialogueKey(v8.Name)

            if v10 and v9 and v9.Options and v9.Options.Target == rewardLock then
                HiddenModules.Guide.interactQuestGiver(v10)
            end

            HiddenEvent.checked = 0
            HiddenEvent.rewardSeen[tostring(rewardLock)] = nil
            HiddenEvent.rewardLock = nil
            local flag3 = false

            for i_ = 1, 8 do
                task.wait(0.5)
                local v11 = HiddenModules.Guide.getRewardTracker()
                flag3 = flag3 or v11 and v11.Options and v11.Options.Target == rewardLock
            end

            if flag3 then
                HiddenEvent.skipped["Reward:" .. reward] = tick() + 300
                HiddenNotify("Could not claim the reward from " .. v8.Name .. ", retry later", nil, "warning")
            else
                HiddenNotify("Claimed reward from " .. v8.Name, nil, "reward")
            end
        end

        return true
    end

    EquipHiddenWeapon = function(arg, allowAutoBuy)
        local character = localPlayer.Character
        local v6 = NameWeapon(arg, true)

        if arg == "Blox Fruit" then

            if not v6 then
                if os.clock() - (HiddenEvent.fruitEquipAttempt or 0) >= 0.75 then
                    HiddenEvent.fruitEquipAttempt = os.clock()
                    local resolvedTool = nil
                    pcall(function()
                        local methods = FunctionsHandler and FunctionsHandler.LocalPlayerController and FunctionsHandler.LocalPlayerController.Methods
                        if methods and methods.EquipTool then
                            resolvedTool = methods.EquipTool:Call("Blox Fruit")
                        end
                    end)
                    if typeof(resolvedTool) == "Instance" and resolvedTool:IsA("Tool") then
                        v6 = resolvedTool
                    end
                end
                if not v6 then
                    task.wait(0.12)
                    v6 = NameWeapon(arg, true)
                end
            end
            local deadline = os.clock() + 0.45
            while not v6 and os.clock() < deadline do
                task.wait(0.08)
                v6 = NameWeapon(arg, true)
            end
        else
            local flag = not v6 and os.clock() - (HiddenEvent.loadedWeapon or 0) > 5
            if flag then
                HiddenEvent.loadedWeapon = os.clock()
                for _, v7 in ipairs(GetInventoryItems()) do
                    if v7.Type == arg then
                        CommF:InvokeServer("LoadItem", v7.Name)
                        task.wait(0.5)
                        v6 = NameWeapon(arg, true)
                        break
                    end
                end
            end
        end

        local flag2 = not v6 and arg == "Gun" and allowAutoBuy ~= false and Config.SecretBuyGear

        if flag2 then
            flag2 = os.clock() - (HiddenEvent.boughtGun or 0) > 30
        end

        if flag2 then
            HiddenEvent.boughtGun = os.clock()
            HiddenNotify( "No gun in backpack or inventory, buying a Slingshot for the quest", "info", { Key = "hiddenbuygun" })

            pcall(function()
                CommF:InvokeServer("BuyItem", "Slingshot")
            end)

            task.wait(1)

            for _, v7 in ipairs(GetInventoryItems()) do
                if v7.Type == "Gun" then
                    CommF:InvokeServer("LoadItem", v7.Name)
                    task.wait(0.5)
                    break
                end
            end

            v6 = NameWeapon(arg, true)
        end

        if v6 and v6.Parent ~= character then
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid then pcall(function() humanoid:EquipTool(v6) end) end
        end

        return v6
    end

    GetHiddenState = function(arg, arg2)
        HiddenEvent.states = HiddenEvent.states or {}
        local tbl9 = HiddenEvent.states[arg]

        if not tbl9 then
            tbl9 = {}
            HiddenEvent.states[arg] = tbl9

            ListenHiddenMoment(arg, function(arg3, ...)
                arg2(tbl9,arg3,...)
            end)
        end

        return tbl9
    end

    FindTaggedPartNear = function(arg, arg2)
        for _, v6 in ipairs(game:GetService("CollectionService"):GetTagged("M1HitRegistry")) do
            if (v6.Position - arg).Magnitude <= arg2 then
                return v6
            end
        end
    end

    GetPrisonLocation = function(arg)
        local bonusMomentLocations = workspace.Map.Prison:FindFirstChild("BonusMoment_Locations", true)
        bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild(arg, true)
        return bonusMomentLocations and bonusMomentLocations:GetPivot().Position
    end

    FindHiddenEnemyMatch = function(arg, arg2, arg3)
        local huge = math.huge
        local v6 = nil

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if IsHiddenTarget(child) and (child:GetPivot().Position - arg2).Magnitude <= arg3 then
                for _, v7 in ipairs(arg) do
                    if string.find(child.Name, v7, 1, true) then
                        local v8 = localPlayer:DistanceFromCharacter(child:GetPivot().Position)

                        if v8 < huge then
                            huge = v8
                            v6 = child
                        end

                        break
                    end
                end
            end
        end

        return v6
    end

    FindHiddenPromptNear = function(arg, arg2, arg3)
        local v6, v7, v8 = ipairs(arg)
        local v9 = nil
        local v10 = nil

        for _, v11 in v6, v7, v8 do
            for _, descendant in ipairs(HiddenGetDescendantsCached(v11)) do
                if descendant:IsA("ProximityPrompt") and descendant.Enabled then
                    local parent = descendant.Parent
                    local worldPosition = parent:IsA("Attachment") and parent.WorldPosition or parent:IsA("BasePart") and parent.Position or parent:IsA("Model") and parent:GetPivot().Position
                    local magnitude = worldPosition and (worldPosition - arg2).Magnitude

                    if magnitude and magnitude <= arg3 and (not v9 or magnitude < v9) then
                        v9 = magnitude
                        v10 = descendant
                    end
                end
            end
        end

        return v10
    end

    HoldHiddenPrompt = function(arg)
        if not pcall(function()
            arg:InputHoldBegin()
            task.wait(arg.HoldDuration + 0.35)
            arg:InputHoldEnd()
        end) and fireproximityprompt then
            pcall(fireproximityprompt, arg, arg.HoldDuration + 0.35)
        end
    end

    FindTaggedPartIn = function(arg)
        if not arg then
            return nil
        end
        local v6 = nil
        local v7 = nil

        for _, v8 in ipairs(game:GetService("CollectionService"):GetTagged("M1HitRegistry")) do
            if v8:IsDescendantOf(arg) then
                local v9 = localPlayer:DistanceFromCharacter(v8.Position)

                if not v6 or v9 < v6 then
                    v6 = v9
                    v7 = v8
                end
            end
        end

        return v7
    end

    GetNpcPosition = function(arg)
        local v6 = workspace.NPCs:FindFirstChild(arg) or ReplicatedStorage.NPCs:FindFirstChild(arg)
        if v6 then
            return v6:GetPivot().Position
        end
        local v7 = require(ReplicatedStorage.NPCManager).getNPCsByName(arg)[1]
        local instance = v7 and v7._modelState and v7._modelState._instance
        return instance and instance:GetPivot().Position
    end

    HoistHiddenFlag = function(arg, arg2)
        local humanoidRootPart = localPlayer.Character.HumanoidRootPart
        local tbl9 = {}
        local flag = false

        local v6 = ListenHiddenMoment("Fortress Flagpole", function(arg3, arg4, arg5, arg6)
            if arg3 == "Shell" and typeof(arg4) == "Vector3" then
                table.insert(tbl9, { position = arg4, time = tick() + (arg5 or 1.4), radius = arg6 or 9 })
            elseif arg3 == "Completed" then
                flag = true
            end
        end)

        arg:FireServer("Hoist")
        local now = tick()
        local v7 = arg2

        while enabled() and not flag and tick() - now < 100 and humanoidRootPart.Parent do
            task.wait(0.05)
            local flag2 = false

            for _, v8 in ipairs(tbl9) do
                local vector = Vector3.new(v7.X - v8.position.X, 0, v7.Z - v8.position.Z)

                if not flag2 then
                    local n = v8.time + 0.5
                    flag2 = tick() < n and vector.Magnitude < v8.radius + 4
                end
            end

            if flag2 then
                local v8 = nil

                for i_ = 0, 330, 30 do
                    for _, v9 in ipairs({ 2, 7, 12, 15 }) do
                        local n = arg2 + Vector3.new(math.cos(math.rad(i_)) * v9, 0, math.sin(math.rad(i_)) * v9)
                        local v10, v11, v12 = ipairs(tbl9)
                        local huge = math.huge

                        for _, v13 in v10, v11, v12 do
                            local n3 = v13.time + 0.5

                            if tick() < n3 then
                                local radius = v13.radius
                                huge = math.min(huge, Vector3.new(n.X - v13.position.X, 0, n.Z - v13.position.Z).Magnitude - radius)
                            end
                        end

                        if not v8 or huge > v8 then
                            v8 = huge
                            v7 = n
                        end
                    end
                end
            end

            if (humanoidRootPart.Position - v7).Magnitude > 1.5 then
                humanoidRootPart.CFrame = CFrame.new(v7)
            end

            humanoidRootPart.AssemblyLinearVelocity = Vector3.zero

            for i_ = #tbl9, 1, -1 do
                if tbl9[i_].time + 1.5 < tick() then
                    table.remove(tbl9, i_)
                end
            end
        end

        v6:Disconnect()
        HiddenEvent.checked = 0
    end

    TalkHiddenNpc = function(arg, arg2)
        local DialogueController = require(ReplicatedStorage.DialogueController)
        HiddenEvent.talking = tick() + 25

        local function fn()
            local v6 = DialogueController.getActiveDialogue()
            return v6 and v6._pageStack[#v6._pageStack]
        end

        pcall(DialogueController.close)
        task.wait(0.3)
        task.spawn(pcall, DialogueController.start, HiddenModules.NpcList.List[arg].DialogueCallback())
        local now = tick()
        local n = 0

        while true do
            guard()
            if tick() - now < 20 and n < #arg2 then
                task.wait(0.4)
                local v6 = fn()

                if v6 then
                    local options2 = v6._options or {}

                    if #options2 == 0 then
                        pcall(DialogueController.advance)
                        continue
                    else
                        local v7 = nil

                        for _, v8 in ipairs(options2) do
                            if table.concat(v8._text or {}, " ") == arg2[n + 1] then
                                v7 = v8
                            end
                        end

                        if v7 then
                            n += 1
                            DialogueController.select(v7)
                            task.wait(1)
                            continue
                        end
                    end
                else
                    continue
                end
            end

            break
        end

        task.wait(1)
        pcall(DialogueController.close)
        return n == #arg2
    end

    RunHiddenTempleIntel = function(arg)
        local v6 = GetHiddenState("Temple Intel", function(arg2, arg3, arg4, arg5)
            if arg3 == "Reveal" then
                arg2.revealed = tick()
                arg2.solved = arg5 == true
            elseif arg3 == "Storm" then
                arg2.storm = arg4 == true
            elseif arg3 == "Clear" or arg3 == "Dropped" then
                arg2.storm = false
                arg2.solved = false
                arg2.carrying = false
            end
        end)

        if not rawget(arg, "HiddenGuard") then
            local fireServer = arg.FireServer
            arg.HiddenGuard = true

            arg.FireServer = function(arg2, arg3, ...)
                if arg3 == "Struck" then
                    return
                end
                local v7 = table.pack(...)
                local v8 = fireServer
                v7.n = 3 + v7.n - 1
                table.move(v7, 1, v7.n, 3, v7)
                v7[1] = arg2
                v7[2] = arg3
                return v8(table.unpack(v7, 1, v7.n))
            end
        end

        if v6.carrying or v6.storm then
            local v7 = GetNpcPosition("Sky Quest Giver 2")

            if v7 and HiddenSettle(v7 + Vector3.new(0, 1.5, 4), 10) then
                TalkHiddenNpc("Sky Quest Giver 2", { "The old temple", "Hand over the Intel" })
                HiddenEvent.checked = 0
                v6.carrying = false
            end

            return "Bring the Intel back to Sky Quest Giver 2"
        end

        local flag = not v6.revealed

        if not flag then
            local revealed = v6.revealed
            flag = tick() - revealed > 6
        end

        if flag then
            if HiddenSettle(Vector3.new(-7389.5, 5599, 339) + Vector3.new(0, 6, 0), 10) then
                local arrived = HiddenEvent.arrived

                if tick() - arrived > 9 then
                    HiddenEvent.arrived = nil
                    local v7 = GetNpcPosition("Sky Quest Giver 2")
                    local now = tick()

                    while enabled() and tick() - now < 60 do
                        task.wait(0.3)
                        if v7 and HiddenSettle(v7 + Vector3.new(0, 1.5, 4), 10) then
                            TalkHiddenNpc("Sky Quest Giver 2", { "The old temple", "I'll get it" })
                            return "Accept The old temple quest"
                        end
                    end

                    return "Accept The old temple quest"
                end
            end

            return "Enter the old temple"
        end

        if not HiddenSettle(Vector3.new(-7389.5, 5599, 339) + Vector3.new(0, 6, 0), 10) then
            HiddenEvent.stallGrace = tick() + 5
            return "Go back into the old temple"
        end

        if not v6.solved then
            arg:FireServer("Solved")
            task.wait(2)
            return "Turn the coils"
        end

        if arg:InvokeServer("TakeIntel") == true then
            v6.carrying = true
            HiddenNotify("Took the Intel, running back", nil, "found")
        end

        return "Take the Intel"
    end

    RunHiddenLookout = function(arg)
        local response = arg:InvokeServer("StartAttempt")
        if type(response) ~= "table" or type(response.Token) ~= "string" or type(response.Manifest) ~= "table" then
            return "Captain is not ready for lookout duty", true
        end
        local response2

        while enabled() do
            guard()
            local str2 = "/4: watching " .. #response.Manifest .. " ships"
            SetHiddenStep("Lookout round " .. tostring(response.Round) .. str2)
            local now = tick()

            while true do
            guard()
                response2 = arg:InvokeServer("ObservationFinished", response.Token)
                local v6 = nil

                if type(response2) ~= "table" then
                    response2 = v6
                    break
                else
                    if response2.Ready == false then
                        task.wait(math.clamp(tonumber(response2.RetryAfter) or 1, 0.2, 5))
                        response2 = nil
                        if not (tick() - now > 120) then
                            continue
                        end
                    end

                    break
                end
            end

            if not response2 then
                arg:InvokeServer("AbortAttempt", response.Token)
                return "Lookout observation failed, retrying", true
            end
            local n = 0

            for _, v6 in ipairs(response.Manifest) do
                if v6.Boat == response2.TargetBoat and v6.FlagColor == response2.TargetFlagColor then
                    n += 1
                end
            end

            local response3 = arg:InvokeServer("SubmitAnswer", response.Token, n)
            if type(response3) ~= "table" then
                return "Lookout answer was rejected", true
            end

            if response3.Correct ~= true then
                if type(response3.FinaleToken) == "string" then
                    arg:InvokeServer("FinishFinale", response3.FinaleToken)
                end

                HiddenNotify("Lookout miscounted (" .. n .. " " .. tostring(response2.TargetFlagColor) .. " " .. tostring(response2.TargetBoat) .. "), retrying", nil, "warning")
                return "Lookout miscount, retrying"
            end

            if type(response3.NextRound) == "table" and type(response3.NextRound.Token) == "string" then
                response = response3.NextRound
                task.wait(1.25)
                continue
            end

            if type(response3.FinaleToken) == "string" then
                arg:InvokeServer("FinishFinale", response3.FinaleToken)
            end

            HiddenModules.Guide.interactQuestGiver("TravelDressrosa")
            HiddenEvent.checked = 0
            HiddenNotify("Lookout duty complete", nil, "success")
            return "Lookout duty complete"
        end

        return "Lookout stopped"
    end

    BuildHiddenSnowman = function(arg)
        if not HiddenSettle(Vector3.new(1300, 60, -1450), 40) then
            return "Go to the Frozen Village square"
        end
        local tbl9 = {}
        local flag = false

        local Snowman = ListenHiddenMoment("Snowman", function(arg2, arg3)
            if arg2 == "Setup" and type(arg3) == "table" then
                for k, v6 in pairs(arg3) do
                    tbl9[k] = v6
                end
            elseif arg2 == "Alive" then
                flag = true
            end
        end)

        arg:FireServer("Init")
        task.wait(3)
        if not next(tbl9) then
            Snowman:Disconnect()
            return "Waiting for snow piles on Frozen Village", true
        end
        local humanoidRootPart = localPlayer.Character.HumanoidRootPart
        local snowmanBallRemote = ReplicatedStorage.Remotes.SnowmanBallRemote
        local snowmanStackRemote = ReplicatedStorage.Remotes.SnowmanStackRemote
        local tbl10 = {}
        local tbl11 = {}
        HiddenEvent.snowSequence = (HiddenEvent.snowSequence or 0) + 1000

        local function fn()
            local v6 = HiddenEvent
            v6.snowSequence = v6.snowSequence + 1
            local tbl12 = {}

            for _, v7 in ipairs(tbl10) do
                table.insert(tbl12, { i = v7.i, c = v7.c, d = v7.d })
            end

            snowmanBallRemote:FireServer(HiddenEvent.snowSequence, tbl12)
        end

        local function fn2(arg2)
            local now = tick()
            HiddenEvent.arrived = nil

            while enabled() and tick() - now < 60 do
                task.wait(0.1)
                fn()
                if HiddenSettle(arg2, 8) then
                    return true
                end
            end
        end

        local n = 0
        local cframe = nil

        for k, v6 in pairs(tbl9) do
            if not (not enabled() or not fn2(v6.Position + Vector3.new(0, 3, 0))) then
                SetHiddenStep("Roll snowball " .. n + 1 .. "/3")
                arg:FireServer("GrabSnowball", k)
                n += 1
                local tbl12 = { i = n, c = humanoidRootPart.CFrame, d = 5 }
                table.insert(tbl10, tbl12)
                local n3 = humanoidRootPart.CFrame.LookVector * Vector3.new(1, 0, 1)
                local vector = n3.Magnitude < 0.1 and Vector3.new(0, 0, -1) or n3.Unit

                for i_ = 3.5, 315, 3.5 do
                    task.wait(0.066666666666666666)
                    tbl12.d = math.clamp(i_ / 300, 0, 1) * 10 + 5
                    tbl12.c = CFrame.new(humanoidRootPart.Position + vector * (tbl12.d / 2 + 2.5))
                    fn()
                end

                if not cframe then
                    cframe = CFrame.new(tbl12.c.Position - Vector3.new(0, tbl12.d / 2, 0))
                else
                    SetHiddenStep("Stack snowball " .. n .. "/3")
                    fn2(cframe.Position + Vector3.new(0, 3, 12))
                    tbl12.c = CFrame.new(cframe.Position + Vector3.new(0, 7.5, 0))
                    fn()
                    task.wait(0.2)
                    table.insert(tbl11, 15)

                    if #tbl11 == 1 then
                        table.insert(tbl11, 15)
                    end

                    tbl10 = {}
                    fn()
                    snowmanStackRemote:FireServer(tbl11, cframe)
                end

                task.wait(1)
                continue
            end

            break
        end

        local now = tick()

        while true do
            guard()
            task.wait(0.5)
            if not (flag or tick() - now > 8) then
                continue
            end
            break
        end

        Snowman:Disconnect()

        if flag then
            task.wait(2)
            arg:FireServer("Finished")
            HiddenEvent.checked = 0
            HiddenNotify("Snowman is alive again", nil, "found")
            return "Snowman built"
        end

        tbl10 = {}
        fn()
        return "Snowman failed, retrying", true
    end

    FaceHiddenTarget = function(arg)
        local humanoidRootPart = localPlayer.Character.HumanoidRootPart
        humanoidRootPart.CFrame = CFrame.lookAt(humanoidRootPart.Position, Vector3.new(arg.X, humanoidRootPart.Position.Y, arg.Z))
        workspace.CurrentCamera.CFrame = CFrame.lookAt(humanoidRootPart.Position + Vector3.new(0, 2, 0), arg)
    end

    GetHiddenFruitM1 = function()
        local v6 = NameWeapon("Blox Fruit")
        local character = localPlayer.Character

        if v6 then
            v6 = character and character:FindFirstChild(v6) or localPlayer.Backpack:FindFirstChild(v6)
        end

        return v6
    end

    NotifyHiddenFruitM1 = function(arg)
        if os.clock() - (HiddenEvent.fruitNotified or -300) < 300 then
            return
        end
        HiddenEvent.fruitNotified = os.clock()
        local value = localPlayer.Data.DevilFruit.Value
        HiddenNotify( (value == "" and "You have no Blox Fruit" or value .. " has no M1 attack") .. ", please eat a Blox Fruit that has M1 (left click) for " .. arg, "warning", { Duration = 10 })
    end

    EnsureHiddenFruit = function(reason)
        if GetHiddenFruitM1() then return true end
        NotifyHiddenFruitM1(reason)
        return false,"Cần trang bị trái có đòn M1",true
    end
    UseHiddenSkillAt = function(arg, fastMode)
        local fruitTool = EquipHiddenWeapon("Blox Fruit", false)
        if not fruitTool then
            return false, "no_active_blox_fruit_tool_found"
        end
        local fruitName = ""
        pcall(function() fruitName = tostring(localPlayer.Data.DevilFruit.Value) end)
        if fruitName == "" then
            return false, "no_eaten_blox_fruit"
        end
        local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
        local mainGui = playerGui and playerGui:FindFirstChild("Main")
        local skillsRoot = mainGui and mainGui:FindFirstChild("Skills")
        local skills = skillsRoot and skillsRoot:FindFirstChild(fruitName)
        if skillsRoot and not skills then

            local function normalizeFruit(value)
                return string.lower((tostring(value or ""):gsub("[%s%-]+", "")))
            end
            local activeKey = normalizeFruit(fruitName)
            for _, candidate in ipairs(skillsRoot:GetChildren()) do
                local key = normalizeFruit(candidate.Name)
                if key == activeKey or key:sub(1, #activeKey) == activeKey or activeKey:sub(1, #key) == key then
                    skills = candidate
                    break
                end
            end
        end
        local v6 = nil
        local hasSkillControls = false

        for _, v7 in ipairs({ "Z", "X", "C", "V" }) do
            local v8 = skills and skills:FindFirstChild(v7)
            if v8 then
                hasSkillControls = true
                local title = v8:FindFirstChild("Title")
                local cooldown = v8:FindFirstChild("Cooldown")
                if (not title or not title:IsA("TextLabel") or title.TextColor3.R > 0.9) and (not cooldown or cooldown.Size.X.Scale <= 0) then
                    v6 = v7
                    break
                end
            end
        end

        if not v6 and not hasSkillControls then
            HiddenEvent.skillIndex = (HiddenEvent.skillIndex or 0) % 4 + 1
            v6 = ({ "Z", "X", "C", "V" })[HiddenEvent.skillIndex]
        end

        if not v6 then
            task.wait(fastMode and 0.12 or 0.5)
            return true, "skills_on_cooldown"
        end
        FaceHiddenTarget(arg.Position)

        pcall(function()
            VirtualInputManager:SendKeyEvent(true, v6, false, game)
        end)

        task.wait(0.1)

        pcall(function()
            VirtualInputManager:SendKeyEvent(false, v6, false, game)
        end)

        task.wait(fastMode and 0.12 or 1.5)
        return true, "skill_cast"
    end


    ShootHiddenGunAt = function(arg, allowAutoBuy, fastMode)
        local Gun = EquipHiddenWeapon("Gun", allowAutoBuy)
        if not Gun then
            return false, "no_owned_gun_found"
        end
        FaceHiddenTarget(arg.Position)
        task.wait(fastMode and 0.015 or 0.1)
        local camera = workspace.CurrentCamera
        if not camera then
            return false, "camera_unavailable"
        end
        local point = camera:WorldToViewportPoint(arg.Position)
        local shotSent = false
        do
            local ok = pcall(function() Gun:Activate() end)
            if not ok then
                return false, "gun_activation_failed"
            end
        end

        task.wait(fastMode and 0.12 or 1.2)
        return true, shotSent and "gun_shot_touch" or "gun_activated_without_mouse"
    end


    GetHiddenRaidHint = function()
        local flag = not HiddenEvent.hint

        if not flag then
            local time_ = HiddenEvent.hint.time
            flag = tick() - time_ > 20
        end

        if flag then
            local ok, result = pcall(function()
                return ReplicatedStorage.Modules.Net["RF/RequestNextRaidHint"]:InvokeServer()
            end)

            HiddenEvent.hint = { time = tick(), data = ok and type(result) == "table" and result or {} }

            if HiddenEvent.hint.data.Island and tonumber(HiddenEvent.hint.data.Seconds) then
                HiddenEvent.expectedBoss = {
                    key = os.date("!%Y%m%d%H", os.time() + tonumber(HiddenEvent.hint.data.Seconds) + 5),
                    hint = HiddenEvent.hint.data,
                }
            end
        end

        local expectedBoss = HiddenEvent.expectedBoss
        if not HiddenEvent.hint.data.Island and expectedBoss and expectedBoss.key == os.date("!%Y%m%d%H") and os.date("!*t").min < 8 then
            return { Island = expectedBoss.hint.Island, Boss = expectedBoss.hint.Boss, State = "Triggered", Seconds = 0 }
        end
        return HiddenEvent.hint.data
    end

    FindHiddenBoss = function(arg, arg2)
        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            local position = child:GetPivot().Position

            if IsHiddenTarget(child) and ((position - arg2).Magnitude < 1500 or localPlayer:DistanceFromCharacter(position) < 1500) then
                for _, v6 in ipairs(arg) do
                    if string.find(child.Name, v6, 1, true) then
                        return child
                    end
                end
            end
        end
    end

    GetChargedClouds = function()
        return GetHiddenState("Electric Fighting Teacher", function(arg, arg2, arg3, arg4)
            if arg2 == "Charge" and typeof(arg3) == "Instance" then
                arg[arg3] = arg[arg3] or {}

                if typeof(arg4) == "Instance" and not table.find(arg[arg3], arg4) then
                    table.insert(arg[arg3], arg4)
                end
            elseif arg2 == "Split" and typeof(arg3) == "Instance" and type(arg4) == "table" then
                arg[arg3] = arg[arg3] or {}

                for _, v6 in ipairs(arg4) do
                    table.insert(arg[arg3], v6)
                end
            elseif arg2 == "Break" and typeof(arg3) == "Instance" then
                arg[arg3] = nil
            end
        end)
    end

    HitChargedCloud = function()
        for k, v6 in pairs(GetChargedClouds()) do
            local M1HitRegistry = nil

            for _, v7 in ipairs(v6) do
                if v7.Parent and v7:HasTag("M1HitRegistry") then
                    M1HitRegistry = v7
                    break
                else
                    M1HitRegistry = nil
                end
            end

            M1HitRegistry = M1HitRegistry or k.Parent and k:HasTag("M1HitRegistry") and k
            if M1HitRegistry then
                HitHiddenPart(M1HitRegistry)
                return true
            end
            GetChargedClouds()[k] = nil
        end
    end

    local function SecretQuestSendMobileTouchTap(x, y, holdDuration)
        local input = game:GetService("VirtualInputManager")
        if not input or type(input.SendTouchEvent) ~= "function" then
            return false, "touch_input_unavailable"
        end
        local touchId = 0
        local pressOK = pcall(function()
            input:SendTouchEvent(touchId, Enum.UserInputState.Begin.Value, x, y)
        end)
        if not pressOK then
            return false, "touch_press_failed"
        end
        task.wait(math.max(0.01, tonumber(holdDuration) or 0.04))
        local releaseOK = pcall(function()
            input:SendTouchEvent(touchId, Enum.UserInputState.End.Value, x, y)
        end)
        if not releaseOK then
            return false, "touch_release_failed"
        end
        return true, "touch_tap_sent"
    end

    PlayHiddenBellTune = function(arg, arg2)
        for i_, note in ipairs(arg.notes) do
            local str2 = tostring(note)
            local n = arg.start + (i_ - 1) * arg.beat
            local v6 = workspace
            local n3 = n + arg.good

            if v6:GetServerTimeNow() <= n3 then
                if str2 == "Fruit" and not GetHiddenFruitM1() then
                    pcall(EnsureHiddenFruit, "Echoes Through the Clouds")
                end

                local v7 = EquipHiddenWeapon(str2 == "Fruit" and "Blox Fruit" or str2)

                while true do
            guard()
                    task.wait()

                    if v7 and v7.Parent ~= localPlayer.Character then
                        pcall(localPlayer.Character.Humanoid.EquipTool, localPlayer.Character.Humanoid, v7)
                    end

                    if not (workspace:GetServerTimeNow() >= n - 0.08 or not enabled()) then
                        continue
                    end
                    break
                end

                FaceHiddenTarget(arg2.Position)

                if str2 == "Gun" and v7 then
                    local v8 = workspace.CurrentCamera:WorldToViewportPoint(arg2.Position)
                    do
                        local touchSent = SecretQuestSendMobileTouchTap(v8.X, v8.Y, 0.035)
                        if not touchSent then pcall(function() v7:Activate() end) end
                    end
                elseif str2 == "Fruit" and v7 then
                    pcall(function()
                        VirtualInputManager:SendKeyEvent(true, "Z", false, game)
                    end)

                    pcall(function()
                        VirtualInputManager:SendKeyEvent(false, "Z", false, game)
                    end)
                elseif str2 == "Fruit" then
                    NotifyHiddenFruitM1("Echoes Through the Clouds")
                end

                if str2 ~= "Gun" then
                    HiddenModules.RegisterAttack:FireServer(0.3)
                    HiddenModules.RegisterHit:FireServer(arg2)
                end
            end
        end

        HiddenEvent.bellQuiet = tick() + 6
        task.wait(1)
    end

    FindHiddenRaidShip = function(arg)
        local v6 = nil
        local v7

        local function fn(arg2)
            for _, child in ipairs(arg2:GetChildren()) do
                if child:IsA("Model") and child ~= workspace.Map then
                    local v8 = string.lower(child.Name)

                    if string.find(v8, "ship", 1, true) or string.find(v8, "brigade", 1, true) or string.find(v8, "galleon", 1, true) or string.find(v8, "boat", 1, true) then
                        local ok, result = pcall(function()
                            return child:GetPivot().Position
                        end)

                        if ok then
                            local magnitude = (result - arg).Magnitude

                            if magnitude < 2500 and (not v7 or magnitude < v7) then
                                v6 = child
                                v7 = magnitude
                            end
                        end
                    end
                end
            end
        end

        fn(workspace)
        fn(workspace.Map)
        fn(workspace.Enemies)
        return v6
    end

    ListHiddenRaidShips = function(arg)
        local tbl9 = {}

        local function fn(arg2)
            for _, child in ipairs(arg2:GetChildren()) do
                if child:IsA("Model") and child ~= workspace.Map then
                    local v6 = string.lower(child.Name)

                    if string.find(v6, "brigade", 1, true) or string.find(v6, "ship", 1, true) or string.find(v6, "galleon", 1, true) then
                        local ok, result = pcall(function()
                            return child:GetPivot().Position
                        end)

                        if ok and (result - arg).Magnitude < 3000 then
                            table.insert(tbl9, { model = child, pos = result, dist = (result - arg).Magnitude })
                        end
                    end
                end
            end
        end

        fn(workspace.Enemies)
        fn(workspace)
        fn(workspace.Map)

        table.sort(tbl9, function(arg2, arg3)
            return arg2.dist < arg3.dist
        end)

        return tbl9
    end

    ListenHiddenRaidChat = function()
        if HiddenEvent.raidChat then
            return
        end
        local tbl9 = {}

        for _, descendant in ipairs(ReplicatedStorage:GetDescendants()) do
            if (descendant:IsA("RemoteEvent") or descendant:IsA("UnreliableRemoteEvent")) and string.find(descendant.Name, "Chat", 1, true) then
                table.insert(tbl9, descendant)
            end
        end

        if #tbl9 == 0 then
            return
        end
        HiddenEvent.raidChat = true

        local function fn(...)
            local str2 = ""

            local function fn2(arg)
                if type(arg) == "string" then
                    str2 ..= " " .. arg
                elseif type(arg) == "table" then
                    for _, v6 in pairs(arg) do
                        if type(v6) == "string" then
                            str2 ..= " " .. v6
                        end
                    end
                end
            end

            for _, v6 in ipairs({ ... }) do
                fn2(v6)
            end

            str2 = string.lower(str2)

            if string.find(str2, "pirate sails", 1, true) or string.find(str2, "fleet will be", 1, true) or string.find(str2, "lookouts have spotted", 1, true) then
                HiddenEvent.raidWarn = tick()
                HiddenNotify("Pirate fleet spotted, manning the fortress cannons", "raidwarn" .. math.floor(tick() / 60), "found")
            end
        end

        for _, v6 in ipairs(tbl9) do
            track(v6.OnClientEvent:Connect(fn))
        end
    end

    GetCannonAimState = function(arg)
        if HiddenEvent.cannonState and HiddenEvent.cannonState.seat == arg then
            return HiddenEvent.cannonState
        end

        if tick() - (HiddenEvent.cannonScanAt or 0) < 3 then
            return nil
        end
        HiddenEvent.cannonScanAt = tick()

        for _, v6 in pairs(type(getgc)=="function" and getgc(true) or {}) do
            if type(v6) == "table" and rawget(v6, "targetYaw") ~= nil and rawget(v6, "seat") == arg then
                HiddenEvent.cannonState = v6
                return v6
            end
        end
    end

    SetCannonAim = function(arg, arg2)
        local center = arg.center
        local position = arg.seat.Position
        local vector = Vector3.new(arg2.X - center.X, 0, arg2.Z - center.Z)
        if vector.Magnitude < 40 then
            return
        end
        local vector2 = Vector3.new(arg2.X - position.X, 0, arg2.Z - position.Z)
        local restForward = vector2.Magnitude <= 0.01 and arg.restForward or vector2.Unit
        local n = math.clamp(arg2.Y - position.Y, -300, 60)
        local n3 = position + restForward * math.clamp(vector2.Magnitude, 8, 700) + Vector3.new(0, n, 0)
        local restForward2 = arg.restForward
        local targetYaw = (math.atan2(vector.Unit.X, vector.Unit.Z) - math.atan2(restForward2.X, restForward2.Z) + 3.1415926535897931) % 6.2831853071795862 - 3.1415926535897931
        local n4 = math.max(Vector3.new(n3.X - position.X, 0, n3.Z - position.Z).Magnitude, 8) / 180
        local targetPitch = math.clamp(math.atan2((n3.Y - position.Y + 2.25 + 0.5 * workspace.Gravity * n4 * n4) / n4, 180), 0, 1.1344640137963142)
        arg.targetYaw = targetYaw
        arg.targetPitch = targetPitch
        arg.yaw = targetYaw
        arg.pitch = targetPitch
        arg.yawVel = 0
        local model = arg.model
        local parent

        if model then
            parent = model
        else
            parent = arg.seat and arg.seat.Parent
        end

        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        remotes = remotes and remotes:FindFirstChild("MarineBusterAim")
        local flag = parent and remotes

        if flag then
            flag = tick() - (HiddenEvent.cannonRelay or 0) > 0.05
        end

        if flag then
            HiddenEvent.cannonRelay = tick()

            pcall(function()
                remotes:FireServer(parent, targetYaw, targetPitch)
            end)
        end
    end

    AimHiddenCannon = function(cannonTarget)
        local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
        local humanoid = localPlayer.Character:FindFirstChildOfClass("Humanoid")
        local seatPart = humanoid and humanoid.SeatPart

        if not seatPart or seatPart.Parent.Name ~= "MarineBusterCannon" then
            local v6 = ipairs
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:GetChildren() or {}
            local v7 = nil
            seatPart = nil

            for _, bonusMomentLocation in v6(bonusMomentLocations) do
                local seat = bonusMomentLocation.Name == "MarineBusterCannon" and bonusMomentLocation:FindFirstChild("Seat")
                local flag

                if seat then
                    flag = not seat.Occupant or seat.Occupant.Parent == localPlayer.Character
                else
                    flag = seat
                end

                if flag then
                    local magnitude = (seat.Position - cannonTarget).Magnitude

                    if not v7 or magnitude < v7 then
                        v7 = magnitude
                        seatPart = seat
                    end
                end
            end

            if not seatPart then
                return false
            end

            if localPlayer:DistanceFromCharacter(seatPart.Position) > 10 then
                HiddenMove(seatPart.CFrame * CFrame.new(0, 4, 0))
                return true
            end
            HiddenRelease()
            StopTweenNow()
            localPlayer.Character.HumanoidRootPart.CFrame = seatPart.CFrame * CFrame.new(0, 2, 0)
            task.wait(0.2)
            seatPart:Sit(humanoid)
            task.wait(0.6)
            HiddenEvent.cannonState = nil
        end

        local v6 = GetCannonAimState(seatPart)
        if not v6 then
            return false
        end
        HiddenEvent.cannonTarget = cannonTarget

        if not HiddenEvent.cannonLoop then

        end

        pcall(SetCannonAim, v6, cannonTarget)
        task.wait(0.2)
        return true
    end

    FireHiddenCannon = function(arg)
        local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
        local v6 = ipairs
        bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:GetChildren() or {}
        local v7 = nil
        local v8 = nil

        for _, bonusMomentLocation in v6(bonusMomentLocations) do
            local seat = bonusMomentLocation.Name == "MarineBusterCannon" and bonusMomentLocation:FindFirstChild("Seat")

            if seat and (not seat.Occupant or seat.Occupant.Parent == localPlayer.Character) then
                local magnitude = (seat.Position - arg).Magnitude

                if not v7 or magnitude < v7 then
                    v7 = magnitude
                    v8 = seat
                end
            end
        end

        if not v8 then
            return false
        end
        local humanoid = localPlayer.Character:FindFirstChildOfClass("Humanoid")

        if humanoid.SeatPart ~= v8 then
            if localPlayer:DistanceFromCharacter(v8.Position) > 8 then
                HiddenMove(v8.CFrame * CFrame.new(0, 3, 0))
                return true
            end
            HiddenRelease()
            StopTweenNow()
            localPlayer.Character.HumanoidRootPart.CFrame = v8.CFrame * CFrame.new(0, 2, 0)
            task.wait(0.2)
            v8:Sit(humanoid)
            task.wait(0.5)
        end

        local currentCamera = workspace.CurrentCamera
        currentCamera.CFrame = CFrame.lookAt(v8.Position + Vector3.new(0, 12, 0) + (v8.Position - arg).Unit * 10, arg)
        task.wait(0.1)
        local v9, v10 = currentCamera:WorldToViewportPoint(arg)

        if not v10 then
            return false
        end
        local touchSent = SecretQuestSendMobileTouchTap(v9.X, v9.Y, 0.05)
        if not touchSent then
            return false
        end

        task.wait(0.6)
        return true
    end

    ShootHiddenCannon = function(arg)
        local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
        humanoid = humanoid and humanoid.SeatPart
        if not humanoid or humanoid.Parent.Name ~= "MarineBusterCannon" then
            return false
        end

        if tick() - (HiddenEvent.cannonShot or 0) < 1.2 then
            return true
        end
        local currentCamera = workspace.CurrentCamera
        local v6, v7 = currentCamera:WorldToViewportPoint(arg)

        if not v7 then
            currentCamera.CFrame = CFrame.lookAt(humanoid.Position + Vector3.new(0, 10, 0) + (humanoid.Position - arg).Unit * 8, arg)
            task.wait(0.12)
            v6, v7 = currentCamera:WorldToViewportPoint(arg)
        end

        if not v7 then
            return false
        end
        local touchSent = SecretQuestSendMobileTouchTap(v6.X, v6.Y, 0.06)
        if not touchSent then
            return false
        end
        HiddenEvent.cannonShot = tick()
        return true
    end

    LeaveHiddenCannon = function()
        local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")

        if humanoid and humanoid.SeatPart and humanoid.SeatPart.Parent.Name == "MarineBusterCannon" then
            humanoid.Sit = false
            humanoid.Jump = true
        end
    end

    AttackHiddenSpot = function(arg)
        if localPlayer:DistanceFromCharacter(arg.Position) > 10 then
            HiddenMove(arg.CFrame * CFrame.new(0, 4, 4))
            return
        end
        HiddenHold(arg.CFrame * CFrame.new(0, 4, 4))
        EquipHiddenWeapon("Melee")

        if os.clock() - (HiddenEvent.lastHit or 0) >= 0.4 then
            HiddenEvent.lastHit = os.clock()
            HiddenModules.RegisterAttack:FireServer(0.3)
            HiddenModules.RegisterHit:FireServer(arg)
        end
    end

    RunMagmaOreCave = function()
        local magmaCave = workspace.Map:FindFirstChild("MagmaCave")
        local humanoidRootPart = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not magmaCave or not humanoidRootPart then
            return
        end
        local bonusMomentLocations = magmaCave:FindFirstChild("BonusMoment_Locations")
        bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChildWhichIsA("BasePart")
        if not bonusMomentLocations or (humanoidRootPart.Position - bonusMomentLocations.Position).Magnitude > 1500 then
            return
        end

        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if child.Name == "Magma Drill" and IsHiddenTarget(child) then
                KillHiddenEnemy(child)
                HiddenEvent.checked = 0
                return "Destroy the Magma Drill"
            end
        end
    end

    FindAwakenedBoss = function(arg, arg2)
        for _, child in ipairs(workspace.Enemies:GetChildren()) do
            if child:GetAttribute("BossIndicatorAwakened") and IsHiddenTarget(child) then
                local flag = true

                if arg2 then
                    flag = false

                    for _, v6 in ipairs(arg2) do
                        if string.find(child.Name, v6, 1, true) then
                            flag = true
                        end
                    end
                end

                if flag and (not arg or (child:GetPivot().Position - arg).Magnitude < 3000) then
                    return child
                end
            end
        end
    end

    HitHiddenTriggers = function(arg, arg2)
        local v6 = nil
        local v7 = nil

        for _, v8 in ipairs(arg) do
            local descendants = HiddenGetDescendantsCached(v8, true)
            table.insert(descendants, v8)

            for _, descendant in ipairs(descendants) do
                if descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") and (arg2 or descendant.Transparency < 1) then
                    local v9 = localPlayer:DistanceFromCharacter(descendant.Position)

                    if not v6 or v9 < v6 then
                        v6 = v9
                        v7 = descendant
                    end
                end
            end
        end

        if v7 then
            HitHiddenPart(v7)
            return true
        end
    end

    GetHiddenBossHour = function()
        local v6 = os.date("!%Y%m%d%H")

        if not HiddenEvent.bossHour or HiddenEvent.bossHour.key ~= v6 then
            HiddenEvent.bossHour = { key = v6, checked = {}, active = nil }
            local expectedBoss = HiddenEvent.expectedBoss

            if expectedBoss and expectedBoss.key == v6 then
                for _, v7 in ipairs(HiddenQuests) do
                    if v7.BossNames and not IsHiddenBossHinted(expectedBoss.hint, v7.HintIsland, v7.BossNames) then
                        HiddenEvent.bossHour.checked[v7.Name] = true
                    end
                end
            end
        end

        return HiddenEvent.bossHour
    end

    IsHiddenBossHinted = function(arg, arg2, arg3)
        if not arg.Island then
            return false
        end

        if table.find(arg3, arg.Boss) then
            return true
        end

        for _, v6 in ipairs(HiddenQuests) do
            if v6.BossNames and table.find(v6.BossNames, arg.Boss) then
                return false
            end
        end

        return arg.Island == arg2
    end


    RunChefsKiss = function(arg)
        local chefMissing = HiddenEvent.chefMissing
        local flag

        if chefMissing then
            local time_ = HiddenEvent.chefMissing.time
            flag = tick() - time_ < 300
        else
            flag = chefMissing
        end

        if flag then
            local v6 = GatherChefIngredients(arg)
            if v6 then
                return v6
            end
            HiddenEvent.chefMissing = nil
            HiddenEvent.cooked = 0
        end

        local cauldronMoment = workspace.Map.Pirate:FindFirstChild("Cauldron_Moment")

        if cauldronMoment then
            cauldronMoment = cauldronMoment:FindFirstChild("Cauldron") or cauldronMoment:FindFirstChildWhichIsA("BasePart", true)
        end

        local flag2 = not cauldronMoment

        if not flag2 then
            flag2 = tick() - (HiddenEvent.cooked or 0) <= 15
        end

        if flag2 then
            return
        end

        if not HiddenSettle(cauldronMoment:GetPivot().Position + Vector3.new(0, 3, 6), 10) then
            return "Go to the tavern cauldron"
        end
        HiddenEvent.cooked = tick()
        local response = arg:InvokeServer("OpenCauldron")
        if type(response) ~= "table" then
            return "Waiting for the cauldron to open"
        end
        local tbl9 = {}
        local v6 = ipairs
        local slots = response.Slots or {}

        for _, slot in v6(slots) do
            if not response.Placed[slot] then
                local v7 = pairs
                local owned = response.Owned and response.Owned[slot] or {}
                local flag3 = nil

                for k, v8 in v7(owned) do
                    if not (v8 > 0) then
                        flag3 = nil
                    else
                        local response2 = arg:InvokeServer("Insert", k)

                        if type(response2) == "table" then
                            flag3 = true
                            response = response2
                            break
                        else
                            flag3 = nil
                        end
                    end
                end

                if not flag3 then
                    table.insert(tbl9, tostring(response.Examples and response.Examples[slot] and response.Examples[slot][1] or slot))
                end
            end
        end

        if #tbl9 > 0 then
            arg:FireServer("CloseCauldron")
            HiddenNotify("Chef's Kiss needs: " .. table.concat(tbl9, ", "), "chefmissing", "warning")
            HiddenEvent.chefMissing = {time = tick(),
                text = "Chef's Kiss needs " .. table.concat(tbl9, ", "),
                needs = response.Slots
            }
            return HiddenEvent.chefMissing.text, true
        end

        local response2 = arg:InvokeServer("Cook")
        arg:FireServer("CloseCauldron")
        HiddenEvent.awakened = HiddenEvent.awakened or {}

        if response2 == "Cooked" then
            HiddenEvent.awakened["Chef's Kiss"] = tick()
            HiddenNotify("Chef's Kiss: recipe cooked, the Chef is awakening", "chefcooked", "success")
        end

        return "Cook the Chef's recipe"
    end

    CreateBossQuest = function(arg, active, arg2, arg3, arg4, arg5)
        return {
            Island = arg,
            Name = active,
            HintIsland = arg2,
            BossNames = arg3,
            RetryDelay = 300,
            Precheck = function(arg6)
                local v6 = GetHiddenBossHour()
                local flag = IsHiddenBossHinted(arg6, arg2, arg3) or v6.active == active
                local flag2

                if flag then
                    flag2 = flag
                else
                    flag2 = tick() - ((HiddenEvent.announced or {})[active] or 0) < 400
                end

                if flag2 then
                    return true
                end

                if v6.active then
                    return false, "awakened boss is on " .. tostring(v6.active) .. " this hour"
                end
                return false, "waiting for the XX:50 boss hint"
            end,
            Run = function(arg6)
                local v6 = GetHiddenIsland(arg)
                local position = v6 and v6.World.Position or localPlayer.Character:GetPivot().Position
                FindHiddenBoss(arg3, position)
                HiddenEvent.awakened = HiddenEvent.awakened or {}
                local v7 = FindAwakenedBoss(position, arg3)

                if v7 then
                    GetHiddenBossHour().active = active
                    HiddenEvent.bossFight = { quest = active, time = tick() }
                    KillHiddenEnemy(v7)
                    HiddenEvent.checked = 0
                    return "Defeat the awakened " .. v7.Name
                end

                local v8 = GetHiddenBossHour()
                local v9 = GetHiddenRaidHint()
                local v10 = IsHiddenBossHinted(v9, arg2, arg3)

                if arg6.Active and not v10 and os.date("!*t").min >= 12 then
                    v8.checked[active] = true
                    v8.active = nil
                    return arg3[1] .. " window passed this hour, wait for XX:50 hint", true
                end
                if arg6.Active then
                    v8.active = active

                    if arg4 then
                        local v11, v12 = arg4(arg6)
                        if v11 then
                            return v11, v12
                        end
                    end

                    return "Waiting for " .. arg3[1] .. " to awaken"
                end

                if v8.active == active then
                    v8.active = nil
                end

                if v10 then
                    local num = tonumber(v9.Seconds)
                    local flag = arg5

                    if arg5 then
                        flag = v9.State == "Triggered"

                        if not flag then
                            flag = (num or math.huge) <= 0
                        end
                    end

                    if flag then
                        local v11, v12 = arg5(arg6)
                        if v11 then
                            return v11, v12
                        end
                    end

                    return arg3[1] .. " stirs on " .. arg .. (num and " in ~" .. FormatMagnetTime(num) or " soon"), (num or 0) > 180
                end

                v8.checked[active] = true
                return "No awakened " .. arg3[1] .. " this hour", true
            end,
        }
    end

    do
        local tbl9 = {}

        local Jungle = CreateBossQuest("Jungle", "Banana Tree", "Jungle", { "Gorilla King" }, function()
            local v6 = GetHiddenState("Banana Tree", function(arg, arg2, arg3)
                if arg2 == "Availability" then
                    arg.tree = typeof(arg3) == "Instance" and arg3 or nil
                elseif arg2 == "Reset" or arg2 == "Finale" then
                    arg.tree = nil
                end
            end)

            if HitHiddenTriggers({ v6.tree and v6.tree.Parent and v6.tree or workspace.Map.Jungle:FindFirstChild("BananaTrees") }) then
                return "Shake the banana tree"
            end
        end)

        local v6 = CreateBossQuest("Frozen Village", "Frozen Defense", "Frozen Village", { "Yeti" }, function()
            local bonusMomentLocations = workspace.Map.Ice:FindFirstChild("BonusMoment_Locations")
            local v6 = ipairs
            local descendants = HiddenGetDescendantsCached(bonusMomentLocations)
            local v7 = nil
            local v8 = nil

            for _, descendant in v6(descendants) do
                local attribute = descendant:GetAttribute("FrozenDefenseRockPresent")
                local isBasePart = descendant:IsA("BasePart") and descendant or descendant:IsA("Model") and (descendant.PrimaryPart or descendant:FindFirstChildWhichIsA("BasePart", true))

                if attribute ~= nil and attribute ~= false and isBasePart then
                    local v9 = localPlayer:DistanceFromCharacter(isBasePart.Position)

                    if not v7 or v9 < v7 then
                        v7 = v9
                        v8 = isBasePart
                    end
                end
            end

            if v8 then
                AttackHiddenSpot(v8)
                return "Break the cursed ice rocks"
            end

            if HitHiddenTriggers({ bonusMomentLocations }) then
                return "Break the cursed ice rocks"
            end
            local bossFight = HiddenEvent.bossFight
            local flag = bossFight and bossFight.quest == "Frozen Defense"

            if flag then
                local time_ = bossFight.time
                flag = tick() - time_ < 240
            end

            if flag then
                local position = GetHiddenIsland("Frozen Village")
                position = position and position.World.Position

                for _, child in ipairs(workspace.NPCs:GetChildren()) do
                    if string.find(string.lower(child.Name), "villager", 1, true) and position and (child:GetPivot().Position - position).Magnitude < 900 then
                        if not HiddenSettle(child:GetPivot().Position + Vector3.new(0, 2, 4), 8) then
                            return "Go to " .. child.Name
                        end
                        TalkHiddenQuestNpc(child.Name, { "Yeti", "thank", "reward", "done" })
                        HiddenEvent.bossFight = nil
                        return "Report the Yeti to " .. child.Name
                    end
                end
            end
        end)

        local v7 = CreateBossQuest("Magma Village", "One Last Eruption", "Magma Village", { "Magma Admiral", "Magma General" }, function(arg)
            local v7 = GetHiddenState("One Last Eruption", function(arg2, arg3, spots)
                if arg3 == "Setup" and type(spots) == "table" then
                    arg2.spots = spots
                    arg2.destroyed = {}
                elseif arg3 == "Destroyed" and arg2.destroyed then
                    arg2.destroyed[spots] = true
                end
            end)

            if not v7.spots then
                if tick() - (v7.asked or 0) > 5 then
                    v7.asked = tick()
                    arg:FireServer("Init")
                end

                return "Waiting for the lava fissures"
            end

            local bonusMomentLocations = workspace.Map.Magma:FindFirstChild("BonusMoment_Locations")
            local v8 = nil
            local v9 = nil

            for k, spot in pairs(v7.spots) do
                if not v7.destroyed[k] then
                    local v10 = localPlayer:DistanceFromCharacter(spot.Position)

                    if not v8 or v10 < v8 then
                        v8 = v10
                        v9 = spot
                    end
                end
            end

            if not v9 then
                return
            end

            if v8 > 10 then
                HiddenMove(v9 * CFrame.new(0, 4, 3))
                return "Go to the next lava fissure"
            end
            local v10 = ipairs
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:GetChildren() or {}
            local v11 = nil
            local v12 = nil

            for _, bonusMomentLocation in v10(bonusMomentLocations) do
                if bonusMomentLocation.Name == "Volcano Fissure" and bonusMomentLocation:IsA("BasePart") then
                    local magnitude = (bonusMomentLocation.Position - v9.Position).Magnitude

                    if not v11 or magnitude < v11 then
                        v11 = magnitude
                        v12 = bonusMomentLocation
                    end
                end
            end

            HiddenHold(v9 * CFrame.new(0, 4, 3))
            EquipHiddenWeapon("Melee")
            HiddenModules.RegisterAttack:FireServer(0.3)
            local v13 = nil
            local v14 = nil

            for _, child in ipairs(workspace:GetChildren()) do
                if child.Name == "MagmaFissure" and child:IsA("Model") then
                    local ok, result = pcall(child.GetPivot, child)
                    ok = ok and (result.Position - v9.Position).Magnitude

                    if ok and (not v13 or ok < v13) then
                        v13 = ok
                        v14 = child
                    end
                end
            end

            if v14 and v13 < 25 then
                local flag = false

                for _, descendant in ipairs(HiddenGetDescendantsCached(v14)) do
                    if descendant:IsA("BasePart") then
                        HiddenModules.RegisterHit:FireServer(descendant)
                        flag = true
                    end
                end

                if not flag then
                    HiddenModules.RegisterHit:FireServer(v14)
                end
            elseif v12 then
                HiddenModules.RegisterHit:FireServer(v12)
            end

            pcall(clickTarget)
            task.wait(0.35)
            return "Break the lava fissures"
        end)

        local Fountain = CreateBossQuest("Fountain", "Fountain Wire Repair", "Fountain City", { "Cyborg" }, function()
            if HitHiddenTriggers({ workspace._WorldOrigin:FindFirstChild("FountainWireNodes") }, true) then
                return "Repair the sparking wires"
            end
        end)

        local v8 = CreateBossQuest("Marine Fortress", "Fortress Under Fire", "Marine Fortress", { "Vice Admiral" }, function()
            local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("MainBase")
            if not bonusMomentLocations then
                return
            end
            local y = nil
            local v8 = nil

            for _, descendant in ipairs(HiddenGetDescendantsCached(bonusMomentLocations)) do
                if descendant:IsA("BasePart") and descendant.Transparency < 1 and (descendant:HasTag("M1HitRegistry") or descendant.Name:find("Target")) then
                    if not y or descendant.Position.Y > y then
                        y = descendant.Position.Y
                        v8 = descendant
                    end
                end
            end

            local boundingBox, v9 = bonusMomentLocations:GetBoundingBox()
            if FireHiddenCannon(v8 and v8.Position or boundingBox.Position + Vector3.new(0, v9.Y / 4, 0)) then
                return "Shell the fortress building with the cannon"
            end
        end)

        local SkyArea2 = CreateBossQuest("SkyArea2", "The Tyrant Awakens", "Upper Skylands", {"Wysper",
            "Sky Warlord",
            "Tyrant"
        }, function()
            local skyArea2 = workspace.Map:FindFirstChild("SkyArea2")
            local v9 = HitHiddenTriggers
            local tbl10 = {}
            local tyrantClouds = skyArea2 and skyArea2:FindFirstChild("TyrantClouds")
            skyArea2 = skyArea2 and skyArea2:FindFirstChild("BonusMoment_Locations")
            tbl10[1] = tyrantClouds
            tbl10[2] = skyArea2
            if v9(tbl10) then
                return "Break the dark clouds"
            end
        end)

        local SkyArea22 = CreateBossQuest("SkyArea2", "Echoes Through the Clouds", "Upper Skylands", { "Thunder God", "Lightning God" }, function()
            local v9 = GetHiddenState("Echoes Through the Clouds", function(arg, arg2, arg3, arg4, arg5, arg6, arg7)
                if arg2 == "Listen" and type(arg3) == "table" and type(arg4) == "number" and type(arg5) == "number" then
                    arg.round = { notes = arg3, start = arg4, beat = arg5, good = tonumber(arg7) or 0.7 }
                    arg.listen = tick()
                elseif arg2 == "Finale" or arg2 == "Witness" or arg2 == "SetActive" then
                    arg.round = nil
                end
            end)

            local goldenBell = workspace.Map:FindFirstChild("SkyArea2") and workspace.Map.SkyArea2:FindFirstChild("Golden Bell")

            if goldenBell then
                goldenBell = goldenBell:FindFirstChild("Bell", true) or goldenBell:FindFirstChildWhichIsA("BasePart", true)
            end

            if not goldenBell then
                return
            end

            if not HiddenSettle(goldenBell.Position + Vector3.new(0, 2, 7), 10) then
                return "Go to the Golden Bell"
            end
            local round = v9.round
            local flag

            if round then
                local n = round.start + #round.notes * round.beat
                flag = workspace:GetServerTimeNow() < n
            else
                flag = round
            end

            if flag then
                v9.round = nil
                PlayHiddenBellTune(round, goldenBell)
                return "Play the bell tune (" .. #round.notes .. " notes)"
            end

            local flag2 = tick() < (HiddenEvent.bellQuiet or 0)

            if not flag2 then
                flag2 = tick() - (v9.listen or 0) < 12
            end

            if flag2 then
                return "Listen to the bell"
            end
            EquipHiddenWeapon("Melee")
            HiddenModules.RegisterAttack:FireServer(0.3)
            HiddenModules.RegisterHit:FireServer(goldenBell)
            task.wait(1)
            return "Ring the Golden Bell"
        end)

        local v9 = CreateBossQuest("Underwater City", "Pearl of the Deep", "Underwater City", { "Fishman Lord" }, function(arg)
            if not HiddenEvent.clamListener then
                HiddenEvent.clamListener = ListenHiddenMoment("Pearl of the Deep", function(arg2, arg3)
                    if arg2 == "ClamRespawned" and HiddenEvent.openedClams then
                        HiddenEvent.openedClams[arg3] = nil
                    elseif arg2 == "SetActive" or arg2 == "Loaded" then
                        HiddenEvent.openedClams = {}
                    end
                end)
            end

            HiddenEvent.openedClams = HiddenEvent.openedClams or {}
            if os.date("!*t").min >= 45 then
                return "Saving the clams for the XX:00 Fishman Lord window", true
            end
            local position = localPlayer.Character:GetPivot().Position

            for _, child in ipairs(workspace.Enemies:GetChildren()) do
                if IsHiddenTarget(child) and string.find(child.Name, "Mimic") and (child:GetPivot().Position - position).Magnitude < 300 then
                    KillHiddenEnemy(child)
                    return "Defeat the mimic clam"
                end
            end

            local v9 = nil
            local v10 = nil

            for _, v11 in ipairs(game:GetService("CollectionService"):GetTagged("PearlClam")) do
                local isBasePart = v11:IsA("BasePart") and v11 or v11:FindFirstChildWhichIsA("BasePart", true)

                if isBasePart and v11:IsDescendantOf(workspace) and not HiddenEvent.openedClams[v11] then
                    local v12 = localPlayer:DistanceFromCharacter(isBasePart.Position)

                    if not v9 or v12 < v9 then
                        v9 = v12
                        v10 = v11
                    end
                end
            end

            if not v10 then
                local v11 = FindHiddenBoss({ "Fishman Lord" }, position)
                if v11 then
                    KillHiddenEnemy(v11)
                    return "Defeat Fishman Lord while the clams refill"
                end
                return "Waiting for the clams to reappear", true
            end

            if HiddenSettle((v10:IsA("BasePart") and v10 or v10:FindFirstChildWhichIsA("BasePart", true)).CFrame * Vector3.new(0, 0, -3.5) + Vector3.new(0, 2, 0), 9) then
                local response = arg:InvokeServer("OpenClam", v10)
                HiddenEvent.openedClams[v10] = tick()
                HiddenEvent.arrived = nil

                if response == "Black" then
                    task.wait(1.5)

                    for i_ = 1, 5 do
                        if arg:InvokeServer("ClaimPearl") == true then
                            HiddenEvent.awakened["Pearl of the Deep"] = tick()
                            HiddenNotify("Found the black pearl, the Fishman Lord awakens", nil, "found")
                            break
                        else
                            task.wait(1)
                        end
                    end
                end
            end

            return "Search the clams for the black pearl"
        end)

        local v10 = CreateBossQuest("Pirate Village", "Chef's Kiss", "Pirate Village", { "Chef" }, RunChefsKiss, RunChefsKiss)

        local Prison = CreateBossQuest("Prison", "Lever Jailbreak", "Prison", { "Warden" }, function(arg)
            local bonusMomentLocations = workspace.Map.Prison:FindFirstChild("BonusMoment_Locations", true)
            bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("Levers")
            if not bonusMomentLocations then
                return
            end
            local tbl10 = {}

            for _, child in ipairs(bonusMomentLocations:GetChildren()) do
                local lever = child:FindFirstChild("Lever")

                if lever then
                    table.insert(tbl10, lever)
                end
            end

            table.sort(tbl10, function(arg2, arg3)
                if math.abs(arg2.Position.X - arg3.Position.X) <= 0.001 then
                    return arg2.Position.Z < arg3.Position.Z
                end
                return arg2.Position.X < arg3.Position.X
            end)

            local leverPuzzle = HiddenEvent.leverPuzzle or { known = {}, pulled = 0, wrong = {} }
            HiddenEvent.leverPuzzle = leverPuzzle
            local v11

            if leverPuzzle.pulled < #leverPuzzle.known then
                v11 = leverPuzzle.known[leverPuzzle.pulled + 1]
            else
                local tbl11 = { 2, 3, 4, 1 }

                for i_ = 1, #tbl10 do
                    if not table.find(tbl11, i_) then
                        table.insert(tbl11, i_)
                    end
                end

                v11 = tbl11[#leverPuzzle.known + 1]
                local flag = v11 and v11 <= #tbl10 and not table.find(leverPuzzle.known, v11) and not leverPuzzle.wrong[#leverPuzzle.known + 1 .. ":" .. v11]
                local v12 = nil

                if not flag then
                    v11 = v12
                end

                for _, v13 in ipairs(tbl11) do
                    if not v11 then
                        if v13 <= #tbl10 and not table.find(leverPuzzle.known, v13) and not leverPuzzle.wrong[#leverPuzzle.known + 1 .. ":" .. v13] then
                            v11 = v13
                        end

                        continue
                    end

                    break
                end
            end

            if not v11 then
                HiddenEvent.leverPuzzle = nil
                return
            end
            local vector = Vector3.zero

            for _, v12 in ipairs(tbl10) do
                vector += v12.Position / #tbl10
            end

            HiddenEvent.stallGrace = tick() + 5

            if HiddenSettle(vector + Vector3.new(0, 3, 8), 12) then
                local response = arg:InvokeServer("Pull", v11)
                local result = type(response) == "table" and response.Result or response

                if result == "Accepted" then
                    if leverPuzzle.pulled == #leverPuzzle.known then
                        table.insert(leverPuzzle.known, v11)
                    end

                    leverPuzzle.pulled = leverPuzzle.pulled + 1
                elseif result == "Solved" then
                    HiddenEvent.leverPuzzle = nil
                elseif result == "Reset" then
                    if leverPuzzle.pulled == #leverPuzzle.known then
                        leverPuzzle.wrong[#leverPuzzle.known + 1 .. ":" .. v11] = true
                    end

                    leverPuzzle.pulled = 0
                end

                task.wait(0.4)
            end

            return "Solve the lever puzzle (" .. #leverPuzzle.known .. "/" .. #tbl10 .. ")"
        end)

        tbl9[1] = Jungle
        tbl9[2] = v6
        tbl9[3] = v7
        tbl9[4] = Fountain
        tbl9[5] = v8
        tbl9[6] = SkyArea2
        tbl9[7] = SkyArea22
        tbl9[8] = v9
        tbl9[9] = v10
        tbl9[10] = Prison

        tbl9[11] = {
            Island = "Prison",
            Name = "Escape from Alcatraz",
            Run = function(arg)
                local prisoners = arg.MiscData and arg.MiscData.Prisoners
                prisoners = type(prisoners) == "table" and prisoners or {}
                local prisonerKey = HiddenEvent.prisonerKey
                local v11 = prisonerKey and prisoners[prisonerKey]

                if not v11 or typeof(v11.Model) ~= "Instance" or not v11.Model.Parent then
                    local v12 = nil
                    prisonerKey = nil
                    v11 = nil

                    for k, prisoner in pairs(prisoners) do
                        local model = prisoner.Model

                        if typeof(model) == "Instance" and model.Parent then
                            local v13 = localPlayer:DistanceFromCharacter(model:GetPivot().Position)

                            if not v12 or v13 < v12 then
                                v12 = v13
                                prisonerKey = k
                                v11 = prisoner
                            end
                        end
                    end

                    HiddenEvent.prisonerKey = prisonerKey
                end

                if not v11 then
                    return "Waiting for prisoners to escape", true
                end
                local model = v11.Model
                local flag = HiddenEvent.provoked == model

                if flag then
                    flag = tick() - (HiddenEvent.provokedAt or 0) > 25
                end

                if flag then
                    HiddenEvent.provoked = nil
                end

                if HiddenEvent.provoked ~= model then
                    local n = model:GetPivot() * CFrame.new(0, 1.5, 6)

                    if localPlayer:DistanceFromCharacter(model:GetPivot().Position) > 12 then
                        HiddenMove(n)
                    else
                        HiddenHold(n)
                        HiddenEvent.provokeTry = HiddenEvent.provokeTry or {}

                        if tick() - (HiddenEvent.provokeTry[prisonerKey] or 0) > 1.5 then
                            HiddenEvent.provokeTry[prisonerKey] = tick()
                            arg:InvokeServer("Provoke", prisonerKey)
                            local v12 = HiddenEvent
                            local v13 = HiddenEvent
                            local now = tick()
                            v12.provoked = model
                            v13.provokedAt = now
                        end
                    end

                    return "Confront the escaping prisoner (" .. tostring(prisonerKey) .. ")"
                end

                HiddenEvent.stallGrace = tick() + 5
                local humanoidRootPart = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart

                if humanoidRootPart then
                    HitHiddenPart(humanoidRootPart)

                    if model:FindFirstChildOfClass("Humanoid") then
                        local cFrame = humanoidRootPart.CFrame
                        HiddenMove(GetHiddenFarmCFrame(model))
                        clickTarget(model, true)
                    end
                end

                return "Catch the prisoner (" .. tostring(prisonerKey) .. ")"
            end,
        }

        tbl9[12] = {
            Island = "Prison",
            Name = "Don Megalo",
            Run = function(arg)
                local v11 = GetHiddenState("Don Megalo", function(arg2, arg3, stage)
                    if arg3 == "Stage" then
                        arg2.stage = stage
                    elseif arg3 == "GateUnlocked" then
                        arg2.gateOpen = true
                    end
                end)

                if tick() - (v11.initialized or 0) > 30 then
                    v11.initialized = tick()
                    arg:FireServer("Init")
                    task.wait(1)
                end

                local v12 = FindHiddenEnemyMatch({ "Megalo Guard", "Bouncer" }, Vector3.new(5277, 5, 743), 900)
                if v12 then
                    KillHiddenEnemy(v12)
                    return "Defeat " .. v12.Name
                end
                local SharkCape = GetPrisonLocation("SharkCape")

                if SharkCape and v11.gateOpen then
                    if HiddenSettle(SharkCape + Vector3.new(0, 1.5, 3), 8) then
                        arg:FireServer("BouncerReady")
                        local v13 = FindHiddenPromptNear({ workspace.Map.Prison, workspace._WorldOrigin }, SharkCape, 25)

                        if v13 then
                            HoldHiddenPrompt(v13)
                        end

                        if arg:InvokeServer("TakeCape") == true then
                            arg:InvokeServer("ClaimCape")
                            HiddenEvent.checked = 0
                        end

                        task.wait(1)
                    end

                    return "Hold to steal Don Megalo's coat"
                end

                local MegaloGate = GetPrisonLocation("MegaloGate")

                if MegaloGate and not v11.gateOpen then
                    local Key = GetPrisonLocation("Key")

                    if Key and not v11.hasKey then
                        if HiddenSettle(Key + Vector3.new(0, 3, 3), 8) then
                            v11.hasKey = arg:InvokeServer("TakeKey") == true
                            task.wait(1)
                        end

                        return "Find the cell key"
                    end

                    if HiddenSettle(MegaloGate + Vector3.new(0, 3, 4), 8) then
                        v11.gateOpen = arg:InvokeServer("Unlock") == true
                        task.wait(1)
                    end

                    return "Unlock the tower gate"
                end

                return "Waiting for Don Megalo's tower", true
            end,
        }

        tbl9[13] = {
            Island = "Magma Village",
            Name = "Magma Ore Extraction",
            RetryDelay = 600,
            NoMoment = function()
                return RunMagmaOreCave()
            end,
            Run = function(arg)
                local v11 = RunMagmaOreCave()
                if v11 then
                    return v11
                end
                local magmaOreExtraction = HiddenEvent.announced and HiddenEvent.announced["Magma Ore Extraction"]
                local flag = not arg.Active

                if flag then
                    flag = not (magmaOreExtraction and tick() - magmaOreExtraction < 900)
                end

                if flag then
                    return "Waiting for the drilling at Magma Village", true
                end
                local backArea = workspace.Map.Magma:FindFirstChild("BackArea")
                backArea = backArea and backArea:FindFirstChild("Elevator")
                backArea = backArea and backArea:FindFirstChild("Part")
                if not backArea then
                    return "Waiting for the drilling at Magma Village", true
                end
                local humanoidRootPart = localPlayer.Character.HumanoidRootPart

                if HiddenGoTo(backArea.Position + Vector3.new(0, 4, 0), 6) then
                    HiddenHold(CFrame.new(backArea.Position + Vector3.new(0, 4, 0)))
                    pcall(firetouchinterest, humanoidRootPart, backArea, 0)
                    task.wait(0.2)
                    pcall(firetouchinterest, humanoidRootPart, backArea, 1)
                    task.wait(3)
                end

                return "Take the mine elevator"
            end,
        }

        tbl9[14] = {
            Island = "Frozen Village",
            Name = "Snowman",
            Run = function(arg)
                return BuildHiddenSnowman(arg)
            end,
        }

        tbl9[15] = {
            Island = "Marine Fortress",
            Name = "Battle Plans",
            RetryDelay = 300,
            Run = function(arg)
                ListenHiddenRaidChat()

                local v11 = GetHiddenState("Battle Plans", function(arg2, arg3)
                    if arg3 == "RaidStart" then
                        arg2.raid = tick()
                        arg2.failed = nil
                    elseif arg3 == "Failed" then
                        arg2.raid = nil
                        arg2.failed = tick()
                    end
                end)

                local position = workspace.Map.MarineBase:GetPivot().Position
                local bonusMomentLocations = workspace.Map.MarineBase:FindFirstChild("BonusMoment_Locations")
                bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("PirateShip_Spawn")
                bonusMomentLocations = bonusMomentLocations and bonusMomentLocations.Position or position
                local v12 = ListHiddenRaidShips(bonusMomentLocations)
                local battlePlans = (HiddenEvent.announced or {})["Battle Plans"]
                local raidWarn = HiddenEvent.raidWarn

                if raidWarn then
                    local raidWarn2 = HiddenEvent.raidWarn
                    raidWarn = tick() - raidWarn2 < 900
                end

                raidWarn = raidWarn or battlePlans and tick() - battlePlans < 900
                local raid = v11.raid

                if raid then
                    local raid2 = v11.raid
                    raid = tick() - raid2 < 900
                end

                if not arg.Active and not raid and not raidWarn and #v12 == 0 then
                    LeaveHiddenCannon()
                    return "Waiting for pirates to raid the Marine Fortress", true
                end
                HiddenEvent.stallGrace = tick() + 60
                local v13 = v12[1]

                if v13 and v13.model.Parent then
                    local model = v13.model
                    if not AimHiddenCannon(v13.pos) then
                        return "Boarding the fortress cannon"
                    end

                    if ShootHiddenCannon(v13.pos) then
                        return "Shelling " .. model.Name .. " (" .. #v12 .. " ships left)"
                    end
                    return "Aiming the cannon at " .. model.Name
                end

                if AimHiddenCannon(bonusMomentLocations + Vector3.new(0, 20, 0)) then
                    return "Manning the cannon, waiting for the pirate fleet"
                end
                return "Go to the fortress cannon"
            end,
        }

        tbl9[16] = {
            Island = "Colosseum",
            Name = "Crowd Favorite",
            RetryDelay = 600,
            Run = function()
                local v11 = GetHiddenState("Crowd Favorite", function(arg, arg2, target, fill)
                    if arg2 == "ShowTarget" then
                        arg.target = target
                    elseif arg2 == "Hit" then
                        arg.fill = fill
                    elseif arg2 == "SetActive" then
                        arg.active = target == true
                    end
                end)

                local target = v11.target or workspace:FindFirstChild("Ring")
                local v12 = ipairs
                local descendants = target and target.Parent and HiddenGetDescendantsCached(target) or {}
                local v13 = nil

                for _, descendant in v12(descendants) do
                    if descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") then
                        v13 = descendant
                        break
                    else
                        v13 = nil
                    end
                end

                if not v13 then
                    return "Waiting for a Colosseum target", true
                end
                HitHiddenPart(v13)
                if v11.active then
                    return "Crowd show: " .. math.floor((tonumber(v11.fill) or 0) * 100) .. "%"
                end
                return "Hit the ring to start the show"
            end,
        }

        tbl9[17] = {
            Island = "SkyArea2",
            Name = "Temple Intel",
            Run = function(arg)
                return RunHiddenTempleIntel(arg)
            end,
        }

        tbl9[18] = {
            Island = "Pirate Village",
            Name = "Tavern Brawl",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("Tavern Brawl", function(arg2, arg3, arg4)
                    if arg3 == "SetAvailable" then
                        arg2.available = arg4 == true
                    elseif arg3 == "BreachStart" then
                        arg2.stage = "breach"
                    elseif arg3 == "DoorsBurst" then
                        arg2.stage = "inside"
                    elseif arg3 == "FightStart" then
                        arg2.stage = "fight"
                    elseif arg3 == "GangUpStart" then
                        arg2.stage = "gang"
                    elseif arg3 == "BrawlersDefeated" then
                        arg2.stage = "defeated"
                    elseif arg3 == "ResetProgress" then
                        arg2.stage = nil
                        arg2.sent = {}
                    end
                end)

                local tavernNEW = workspace.Map.Pirate:FindFirstChild("TavernNEW", true)
                tavernNEW = tavernNEW and tavernNEW:FindFirstChild("TavernDoor", true)
                local position = tavernNEW and tavernNEW:GetPivot().Position or Vector3.new(-1121, 14, 4121)

                if v11.stage == "defeated" then
                    local tavernOwner = workspace.Terrain:FindFirstChild("Tavern Owner")

                    if HiddenSettle(tavernOwner and (tavernOwner:GetPivot() * CFrame.new(0, 0, -4)).Position or position, 6) then
                        arg:FireServer("ClaimReward")
                        arg:FireServer("ExitTavern")
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Take the brew from the Bartender"
                end

                v11.sent = v11.sent or {}

                if v11.stage and not v11.sent[v11.stage] then
                    v11.sent[v11.stage] = true

                    if v11.stage == "gang" then
                        arg:FireServer("BeginGangUp")
                    elseif v11.stage == "fight" or v11.stage == "inside" then
                        arg:FireServer("BeginFight")
                    elseif v11.stage == "breach" then
                        arg:FireServer("TakeBreachSpot")
                        task.wait(0.6)
                        arg:FireServer("DoorsKicked")
                    end

                    task.wait(1)
                    return "Start the tavern brawl (" .. v11.stage .. ")"
                end

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    if IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 120 and string.find(child.Name, "Tavern") then
                        KillHiddenEnemy(child)
                        return "Beat up the tavern punks"
                    end
                end

                if v11.stage == "gang" or v11.stage == "fight" or v11.stage == "inside" or v11.stage == "breach" then
                    if tick() - (v11.resent or 0) > 15 then
                        v11.resent = tick()
                        v11.sent[v11.stage] = nil
                    end

                    return "Waiting for the brawlers"
                end

                if not v11.available and not arg.Active then
                    return "Waiting for the tavern brawl (strange winds)", true
                end

                if HiddenSettle(position + Vector3.new(0, 3, 6), 10) then
                    arg:FireServer("Breach")
                    task.wait(2)
                end

                return "Breach the shaking tavern door"
            end,
        }

        tbl9[19] = {
            Island = "Fountain",
            Name = "Sewer Gangs",
            RetryDelay = 600,
            Precheck = function()
                local clockTime = game:GetService("Lighting").ClockTime
                if clockTime >= 18 or clockTime < 6 then
                    return true
                end
                return false, "waiting for night time"
            end,
            Run = function(arg)
                local v11 = GetHiddenState("Sewer Gangs", function(arg2, arg3, arg4)
                    if arg3 == "TreasureReady" and typeof(arg4) == "CFrame" then
                        arg2.chest = arg4.Position
                    end
                end)

                if v11.chest then
                    if HiddenSettle(v11.chest + Vector3.new(0, 3, 0), 5) then
                        if arg:InvokeServer("ClaimTreasure") == true then
                            v11.chest = nil
                            HiddenEvent.checked = 0
                        end

                        task.wait(1)
                    end

                    return "Claim the gang's treasure"
                end

                local sewerSystem = workspace.Map:FindFirstChild("SewerSystem")

                if sewerSystem and (localPlayer:GetAttribute("CurrentLocation") == "Sewers" or localPlayer.Character:GetPivot().Position.Y < -300) then
                    local position = localPlayer.Character:GetPivot().Position

                    for _, child in ipairs(workspace.Enemies:GetChildren()) do
                        if IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 700 then
                            KillHiddenEnemy(child)
                            return "Fight Megalo's sewer gang"
                        end
                    end

                    if HitHiddenTriggers({ sewerSystem:FindFirstChild("BreakableWalls", true) }) then
                        return "Break through the sewer walls"
                    end
                    local sewerEnemyRooms = sewerSystem:FindFirstChild("SewerEnemyRooms", true)
                    HiddenEvent.sewerRoom = (HiddenEvent.sewerRoom or 0) % math.max(#(sewerEnemyRooms and sewerEnemyRooms:GetChildren() or {}), 1) + 1
                    local v12

                    if sewerEnemyRooms then
                        local sewerRoom = HiddenEvent.sewerRoom
                        v12 = sewerEnemyRooms:GetChildren()[sewerRoom]
                    else
                        v12 = sewerEnemyRooms
                    end

                    if v12 then
                        HiddenGoTo(v12:GetPivot().Position + Vector3.new(0, 5, 0), 20)
                        task.wait(2)
                    end

                    return "Search the sewers"
                end

                local cranes = workspace.Map.Fountain:FindFirstChild("Cranes")
                local sewerEntrancePrompt = cranes and cranes:FindFirstChild("SewerEntrancePrompt", true)
                cranes = cranes and cranes:FindFirstChild("CraneBonus")
                local sewerEntrance = workspace.Map.Fountain:FindFirstChild("SewerEntrance")

                if cranes and sewerEntrance and cranes:GetAttribute("SewerEntranceLifted") then
                    HiddenMove(CFrame.new(sewerEntrance.Position + Vector3.new(0, 1, 0)))
                    local humanoidRootPart = localPlayer.Character.HumanoidRootPart

                    pcall(function()
                        firetouchinterest(humanoidRootPart, sewerEntrance, 0)
                        firetouchinterest(humanoidRootPart, sewerEntrance, 1)
                    end)

                    task.wait(8)
                    return "Drop into the sewer entrance"
                end

                if sewerEntrancePrompt and sewerEntrancePrompt.Enabled then
                    if HiddenSettle(sewerEntrancePrompt.Parent.WorldPosition + Vector3.new(0, 3, 0), 6) then
                        HoldHiddenPrompt(sewerEntrancePrompt)
                        local now = tick()

                        while true do
            guard()
                            task.wait(0.3)
                            if not (cranes and cranes:GetAttribute("SewerEntranceLifted") or tick() - now > 5) then
                                continue
                            end
                            break
                        end
task.wait(2.6)
                    end

                    return "Lift the crane over the sewer"
                end

                return "The sewers only open at night", true
            end,
        }

        tbl9[20] = {
            Island = "Jungle",
            Name = "The Thieving Monkey",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("The Thieving Monkey", function(arg2, arg3, footprints, arg4)
                    if arg3 == "Footprints" then
                        footprints = type(footprints) == "table" and footprints or nil
                        arg2.footprints = footprints
                    elseif arg3 == "HatState" then
                        arg2.ownsHat = footprints == true

                        if arg2.ownsHat then
                            arg2.pickup = nil
                        end
                    elseif arg3 == "HatDropped" then
                        local position = typeof(footprints) == "CFrame" and footprints.Position
                        local flag

                        if position then
                            flag = position
                        else
                            flag = typeof(footprints) == "Vector3" and footprints
                        end

                        arg2.pickup = flag or typeof(arg4) == "CFrame" and arg4.Position or typeof(arg4) == "Vector3" and arg4 or nil
                        arg2.dropped = tick()
                    elseif arg3 == "ClearHatPickup" then
                        arg2.pickup = nil
                    elseif arg3 == "MonkeyFalling" then
                        arg2.monkey = typeof(footprints) == "Instance" and footprints or arg2.monkey
                        arg2.landed = tick()
                    elseif arg3 == "MonkeyLanded" then
                        arg2.landed = tick()
                    elseif arg3 == "MonkeyRetreat" or arg3 == "MonkeyDefeated" then
                        arg2.landed = nil
                    end
                end)

                local flag = not v11.landed and not v11.pickup

                if flag then
                    flag = tick() - (v11.initialized or 0) > 30
                end

                if flag then
                    v11.initialized = tick()
                    arg:FireServer("Initialize")
                    task.wait(1)
                end

                if v11.ownsHat or localPlayer.Backpack:FindFirstChild("Adventurer's Hat") or localPlayer.Character:FindFirstChild("Adventurer's Hat") then
                    v11.pickup = nil

                    if HiddenSettle((GetNpcPosition("Adventurer") or Vector3.new(-1680, 48, 175)) + Vector3.new(0, 1.5, 4), 8) then
                        arg:FireServer("ReturnHat")
                        task.wait(1)

                        if not arg.Completed then
                            pcall(TalkHiddenNpc, "Adventurer", { "Return the hat", "You're welcome." })
                        end

                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Return the hat to the Adventurer"
                end

                local adventurerSHat = workspace._WorldOrigin:FindFirstChild("Adventurer's Hat")
                local handle = adventurerSHat and adventurerSHat:FindFirstChild("Handle")

                if handle then
                    v11.pickup = v11.pickup or handle.Position
                end

                if v11.pickup then
                    local position = handle and handle.Position or v11.pickup

                    if HiddenGoTo(position + Vector3.new(0, 2, 0), 8) then
                        HiddenHold(CFrame.new(position + Vector3.new(0, 2, 0)))
                        handle = handle and handle:FindFirstChildOfClass("ProximityPrompt")

                        if handle and handle.Enabled then
                            pcall(fireproximityprompt, handle)
                        else
                            arg:FireServer("ClaimHat")
                        end

                        task.wait(1)
                    end

                    local flag2 = not adventurerSHat

                    if flag2 then
                        flag2 = tick() - (v11.dropped or 0) > 20
                    end

                    if flag2 then
                        v11.pickup = nil
                    end

                    return "Pick up the Adventurer's Hat"
                end

                local v12 = nil

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    local flag2 = child.Name == "Monkey"

                    if flag2 then
                        local name_ = localPlayer.Name
                        flag2 = child:GetAttribute("LocalEnemy") == name_
                    end

                    if flag2 then
                        v12 = child
                        break
                    else
                        v12 = nil
                    end
                end

                local humanoidRootPart = v12 and v12:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart and v11.landed then
                    HiddenEvent.stallGrace = tick() + 5

                    if HiddenGoTo(humanoidRootPart.Position + Vector3.new(0, 2, 4), 12) then
                        HiddenHold(humanoidRootPart.CFrame * CFrame.new(0, 2, 4))
                        EquipHiddenWeapon("Melee")

                        if os.clock() - (HiddenEvent.lastHit or 0) >= 0.4 then
                            HiddenEvent.lastHit = os.clock()
                            HiddenModules.RegisterAttack:FireServer(0.3)
                            HiddenModules.RegisterHit:FireServer(humanoidRootPart, { { v12, humanoidRootPart } })
                        end
                    end

                    return "Catch the thieving monkey"
                end

                if not v11.footprints then
                    return "Waiting for the monkey to steal the hat", true
                end
                local vector = Vector3.zero
                local n = 0

                for _, footprint in pairs(v11.footprints) do
                    if typeof(footprint) == "CFrame" then
                        vector += footprint.Position
                        n += 1
                    end
                end

                local position = n > 0 and vector / n or localPlayer.Character:GetPivot().Position
                local v13 = nil
                local v14 = nil

                for _, v15 in ipairs(game:GetService("CollectionService"):GetTagged("ValidMonkeyTree")) do
                    local magnitude = (v15:GetPivot().Position - position).Magnitude

                    if not v13 or magnitude < v13 then
                        v13 = magnitude
                        v14 = v15
                    end
                end

                local v15 = ipairs
                local descendants = v14 and HiddenGetDescendantsCached(v14) or {}
                local v16 = nil

                for _, descendant in v15(descendants) do
                    if descendant.Name == "Leaves" and descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") then
                        if not v16 or (descendant.Position - position).Magnitude < (v16.Position - position).Magnitude then
                            v16 = descendant
                        end
                    end
                end

                if v16 then
                    if HiddenGoTo(v16.Position + Vector3.new(0, 0, 6), 10) then
                        HiddenHold(CFrame.new(v16.Position + Vector3.new(0, 0, 6)))
                        HitHiddenPart(v16)
                    end

                    return "Follow the footprints and shake the tree"
                end

                if v14 and HitHiddenTriggers({ v14 }) then
                    return "Follow the footprints and shake the tree"
                end
                return "Follow the monkey footprints", true
            end,
        }

        tbl9[21] = {
            Island = "Underwater City",
            Name = "Fishman Karate",
            Run = function(arg)
                if arg:InvokeServer("Initialize") == true then
                    arg:InvokeServer("Complete")
                    HiddenEvent.checked = 0
                    task.wait(2)
                    return "Bend the light for the Water Kung Fu Teacher"
                end

                return "Waiting for the sealed door", true
            end,
        }

        tbl9[22] = {
            Island = "Underwater City",
            Name = "Beyond the Bubble",
            Run = function(arg)
                local v11 = FindHiddenEnemy({ "Evil Wraith" }, Vector3.new(61696, 532, -1420), 400)
                if v11 then
                    KillHiddenEnemy(v11)
                    return "Clear the evil from the cavern"
                end
                local v12 = game:GetService("CollectionService"):GetTagged("CursedChest")[1]

                if v12 then
                    local isBasePart = v12:IsA("BasePart") and v12 or v12:FindFirstChildWhichIsA("BasePart", true)

                    if isBasePart and HiddenSettle(isBasePart.Position + Vector3.new(0, 3, 0), 9) then
                        arg:InvokeServer("OpenChest")
                        HiddenEvent.checked = 0
                        task.wait(2)
                    end

                    return "Open the cursed chest"
                end

                HiddenGoTo(Vector3.new(61696, 532, -1420), 30)
                return "Ride the bubble to the cavern", localPlayer:DistanceFromCharacter(Vector3.new(61696, 532, -1420)) < 40
            end,
        }

        tbl9[23] = {
            Island = "Magma Village",
            Name = "Evil Slimes",
            Run = function()
                local bonusMomentLocations = workspace.Map.Magma:FindFirstChild("BonusMoment_Locations")
                bonusMomentLocations = bonusMomentLocations and bonusMomentLocations:FindFirstChild("SlimeGeyser")
                if not bonusMomentLocations then
                    return "Waiting for the slime geyser", true
                end
                local position = bonusMomentLocations:GetPivot().Position
                local v11 = nil

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    if string.find(child.Name, "Slime") and IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 400 then
                        v11 = child
                        break
                    else
                        v11 = nil
                    end
                end

                if v11 then
                    KillHiddenEnemy(v11)
                    return "Defeat the Evil Slimes"
                end
                local tbl10 = {}

                for _, descendant in ipairs(HiddenGetDescendantsCached(bonusMomentLocations)) do
                    if descendant:IsA("BasePart") and descendant:HasTag("M1HitRegistry") then
                        table.insert(tbl10, descendant)
                    end
                end

                if #tbl10 == 0 then
                    return "Waiting for the slime geyser", true
                end

                table.sort(tbl10, function(arg, arg2)
                    return localPlayer:DistanceFromCharacter(arg.Position) < localPlayer:DistanceFromCharacter(arg2.Position)
                end)

                HitHiddenPart(tbl10[1])
                return "Smash the strange geyser"
            end,
        }

        tbl9[24] = {
            Island = "Sky",
            Name = "Unexpected Guest",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("Unexpected Guest", function(arg2, arg3)
                    if arg3 == "Cleared" then
                        arg2.cleared = true
                    elseif arg3 == "VaultGuards" or arg3 == "ArchOpen" then
                        arg2.guards = true
                    elseif arg3 == "AmbushCleared" then
                        arg2.ambushCleared = true
                    elseif arg3 == "VaultOpened" then
                        arg2.vaultOpened = true
                    elseif arg3 == "DoorSealed" or arg3 == "Occupants" then
                        arg2.cleared = nil
                        arg2.guards = nil
                        arg2.ambushCleared = nil
                        arg2.vaultOpened = nil
                    end
                end)

                local skyCastle = workspace.Map.Sky:FindFirstChild("SkyCastle")
                if not skyCastle or not arg.Active then
                    return "Waiting for strangers at the castle", true
                end
                local skyInterior = skyCastle:FindFirstChild("SkyInterior")
                local vault = skyInterior and skyInterior:FindFirstChild("Vault")

                if v11.vaultOpened then
                    local angelicVaultChest = workspace:FindFirstChild("AngelicVaultChest")
                    angelicVaultChest = angelicVaultChest and angelicVaultChest:GetPivot().Position or vault and vault:GetPivot().Position

                    if angelicVaultChest and HiddenSettle(angelicVaultChest + Vector3.new(0, 3, 5), 10) then
                        arg:InvokeServer("TakeChest")
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Take the vault treasure"
                end

                local position = skyCastle:GetPivot().Position

                for _, child in ipairs(workspace.Enemies:GetChildren()) do
                    if IsHiddenTarget(child) and (child:GetPivot().Position - position).Magnitude < 350 then
                        KillHiddenEnemy(child)
                        return "Clear out the castle intruders"
                    end
                end

                if v11.code and v11.ambushCleared and vault then
                    if HiddenSettle(vault:GetPivot().Position + Vector3.new(0, 3, 6), 12) then
                        arg:InvokeServer("VaultCodes")
                        arg:InvokeServer("TryCode", v11.code)
                        task.wait(1.5)
                    end

                    return "Open the Angelic Vault (" .. v11.code .. ")"
                end

                skyInterior = skyInterior and skyInterior:FindFirstChild("Letter")

                if skyInterior and not v11.code then
                    if HiddenSettle(skyInterior.Position + Vector3.new(0, 3, 3), 8) then
                        local response = arg:InvokeServer("ReadLetter")
                        v11.code = type(response) == "string" and response or nil
                        task.wait(1)
                    end

                    return "Read the crumpled letter"
                end

                if v11.code and not v11.guards then
                    arg:FireServer("CutsceneDone")
                    arg:FireServer("GuardsOut")
                    task.wait(2)
                    return "Wait for the vault guards"
                end

                local secretDoor = skyCastle:FindFirstChild("SecretDoor")

                if secretDoor and v11.cleared then
                    local n = 0
                    local v12 = nil

                    for _, descendant in ipairs(HiddenGetDescendantsCached(secretDoor)) do
                        if descendant:IsA("BasePart") and descendant.Size.X * descendant.Size.Y * descendant.Size.Z > n then
                            n = descendant.Size.X * descendant.Size.Y * descendant.Size.Z
                            v12 = descendant
                        end
                    end

                    if v12 and HiddenSettle(v12.Position + Vector3.new(0, 0, 4), 10) then
                        arg:FireServer("BreakDoor")
                        task.wait(1.5)
                    end

                    return "Break the secret door"
                end

                HiddenGoTo(position + Vector3.new(0, 20, 0), 60)
                return "Search the castle", true
            end,
        }

        tbl9[25] = {
            Island = "Sky",
            Name = "The Clown's Jewels",
            RetryDelay = 600,
            Run = function(arg)
                local v11 = GetHiddenState("The Clown's Jewels", function(arg2, arg3, arg4, arg5)
                    if arg3 == "CloudStruck" then
                        arg2.chest = typeof(arg5) == "CFrame" and arg5.Position or nil
                        arg2.provoked = nil
                        arg2.ready = nil
                    elseif arg3 == "Restore" then
                        arg2.chest = typeof(arg4) == "CFrame" and arg4.Position or arg2.chest
                    elseif arg3 == "ChestReady" then
                        arg2.ready = typeof(arg4) == "CFrame" and arg4.Position or nil
                    elseif arg3 == "Reset" or arg3 == "Setup" then
                        arg2.chest = nil
                        arg2.ready = nil
                        arg2.provoked = nil
                    end
                end)

                if v11.ready then
                    if HiddenGoTo(v11.ready + Vector3.new(0, 3, 0), 4) then
                        arg:FireServer("Collect")
                        v11.ready = nil
                        HiddenEvent.checked = 0
                        task.wait(1)
                    end

                    return "Collect the Skylands treasure"
                end

                for _, v12 in ipairs(game:GetService("CollectionService"):GetTagged("ClownJewelsGuard")) do
                    local name_ = localPlayer.Name
                    if v12:GetAttribute("LocalEnemy") == name_ and IsHiddenTarget(v12) then
                        KillHiddenEnemy(v12)
                        return "Defeat the Sky Bandits"
                    end
                end

                if v11.chest and localPlayer:DistanceFromCharacter(v11.chest) <= 25 then
                    if workspace:FindFirstChild("ClownJewelsLockedChest") or workspace:FindFirstChild("ClownJewelsChest") then
                        v11.missing = nil
                    else
                        v11.missing = v11.missing or tick()
                        local missing = v11.missing

                        if tick() - missing > 8 then
                            v11.chest = nil
                            v11.missing = nil
                            v11.provoked = nil
                        end
                    end
                end

                if v11.chest then
                    local flag = HiddenSettle(v11.chest + Vector3.new(0, 3, 6), 12)

                    if flag then
                        flag = tick() - (v11.provoked or 0) > 15
                    end

                    if flag then
                        v11.provoked = tick()
                        arg:FireServer("Provoke")
                        task.wait(1)
                        arg:FireServer("BeginFight")
                    end

                    return "Claim the chained chest"
                end

                if not arg.Active then
                    return "The treasure clouds are quiet", true
                end
                local persistentParts = workspace._WorldOrigin:FindFirstChild("PersistentParts")
                local v12 = FindTaggedPartIn(persistentParts and persistentParts:FindFirstChild("ClownJewelsClouds"))
                if v12 then
                    HitHiddenPart(v12)
                    return "Break the treasure cloud"
                end
                return "Waiting for the treasure cloud", true
            end,
        }

        tbl9[26] = {
            Island = "Sky",
            Name = "Electric Fighting Teacher",
            Run = function()
                local v11 = GetChargedClouds()
                local electro = HiddenEvent.electro
                local flag = not electro
                local flag2

                if flag then
                    flag2 = flag
                else
                    local time_ = electro.time
                    flag2 = tick() - time_ > 5
                end

                if flag2 then
                    electro = { time = tick(), state = CommF:InvokeServer("ElectroQuestState") }
                    HiddenEvent.electro = electro
                end

                local vector = GetNpcPosition("Mad Scientist") or Vector3.new(-4628.9, 12, -355.7)

                if electro.state == 4 then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        if CommF:InvokeServer("DeliverLightningBolt") ~= 1 then
                            if Config.SecretBuyGear then CommF:InvokeServer("BuyElectro") else return "Cần võ Electro",true end
                        end

                        HiddenEvent.electro = nil
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Bring the Lightning Bolt to the Mad Scientist"
                end

                if electro.state ~= 1 and electro.state ~= 2 then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        CommF:InvokeServer("AcceptElectroQuest")
                        HiddenEvent.electro = nil
                        task.wait(1)
                    end

                    return "Ask the Mad Scientist about Electric"
                end

                for k, v12 in pairs(v11) do
                    local M1HitRegistry = nil

                    for _, v13 in ipairs(v12) do
                        if v13.Parent and v13:HasTag("M1HitRegistry") then
                            M1HitRegistry = v13
                            break
                        else
                            M1HitRegistry = nil
                        end
                    end

                    M1HitRegistry = M1HitRegistry or k.Parent and k:HasTag("M1HitRegistry") and k

                    if M1HitRegistry then
                        HitHiddenPart(M1HitRegistry)
                        HiddenEvent.electro.time = tick() - 4
                        return "Strike the charged storm cloud"
                    end

                    v11[k] = nil
                end

                HiddenGoTo(Vector3.new(-5025, 820, -640), 200)
                return "Look for a charged storm cloud", true
            end,
        }

        tbl9[27] = {
            Island = "Fountain",
            Name = "Fountain Pipe Repair",
            Run = function(arg)
                local fountainPipeRepairState = arg.MiscData._fountainPipeRepairState
                local fountainPipeNodes = workspace._WorldOrigin:FindFirstChild("FountainPipeNodes")
                if not fountainPipeRepairState or not fountainPipeNodes or not fountainPipeRepairState.pipes then
                    return "Waiting for the fountain pipes", true
                end

                if not fountainPipeRepairState.fullyRepaired then
                    for _, child in ipairs(fountainPipeNodes:GetChildren()) do
                        local attribute = child:GetAttribute("FountainPipeRepairId")
                        local v11 = attribute and fountainPipeRepairState.pipes[attribute]
                        if v11 and v11.currentSteps ~= 0 then
                            HitHiddenPart(child)
                            return "Rotate " .. attribute .. " (" .. fountainPipeRepairState.repairedCount .. "/" .. fountainPipeRepairState.totalPipes .. ")"
                        end
                    end

                    return "Waiting for the water to flow", true
                end

                local boat = fountainPipeRepairState.boat
                boat = boat and boat:FindFirstChild("FakeVehicleSeat")

                if boat and HiddenSettle(boat.Position + Vector3.new(0, 3, 0), 5) then
                    arg:InvokeServer("TurnIn")
                    HiddenEvent.checked = 0
                    task.wait(3)
                end

                return "Launch the stuck ship"
            end,
        }

        tbl9[28] = {
            Island = "Colosseum",
            Name = "King's Apprentice",
            Run = function(arg)
                local vector = GetNpcPosition("Colosseum Emperor") or Vector3.new(-1846.5, 90, -3333.6)
                local kingSApprentice = workspace:FindFirstChild("King's Apprentice")

                if arg.Progress == 1 then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        arg:FireServer("Report")
                        task.wait(1.5)
                        HiddenEvent.checked = 0
                    end

                    return "Report to the Emperor"
                end

                local v11 = kingSApprentice and FindHiddenEnemy({"Gladiator",
                    "Upgraded Gladiator",
                    "Supreme Gladiator"
                }, kingSApprentice.StartMatchHitbox.Position, 250)
                if v11 then
                    KillHiddenEnemy(v11)
                    return "Defeat the gladiator waves"
                end

                if not arg.Active then
                    if HiddenSettle(vector + Vector3.new(0, 1.5, 4), 8) then
                        arg:FireServer("Interact")
                        task.wait(1.5)
                    end

                    return "Accept the Emperor's challenge"
                end

                if kingSApprentice and HiddenSettle(kingSApprentice.StartMatchHitbox.Position + Vector3.new(0, 3, 0), 6) then
                    if tick() - (HiddenEvent.matchStarted or 0) > 20 then
                        HiddenEvent.matchStarted = tick()
                        arg:FireServer("StartMatch")
                    end
                end

                return "Step into the arena"
            end,
        }

        tbl9[29] = {
            Island = "Colosseum",
            Name = "Legendary Creator Statues",
            RetryDelay = 1800,
            Precheck = function()
                if not GetHiddenFruitM1() then
                    local v11, v12 = EnsureHiddenFruit("Legendary Creator Statues")
                    if not v11 then
                        NotifyHiddenFruitM1("Legendary Creator Statues")
                        return false, v12 or "needs an eaten Blox Fruit with M1 for the Fruit statue"
                    end
                end

                return true
            end,
            Run = function()
                local podiumModels = workspace.Map.Colosseum:FindFirstChild("PodiumModels")
                if not podiumModels then
                    return "Waiting for the statues", true
                end

                local v11 = GetHiddenState("Legendary Creator Statues", function(arg, arg2, arg3)
                    if typeof(arg3) == "Instance" then
                        arg3 = arg3.Name
                    end

                    if arg2 == "PodiumLit" then
                        arg[arg3] = true
                    elseif arg2 == "PodiumHit" then
                        arg.seen = arg.seen or {}
                        arg.seen[arg3] = (arg.seen[arg3] or 0) + 1
                    elseif arg2 == "PodiumWrong" or arg2 == "Loaded" or arg2 == "Completed" then
                        for _, v11 in ipairs({ "Melee", "Sword", "Fruit", "Gun" }) do
                            arg[v11] = nil
                        end

                        arg.seen = nil
                        arg.tries = nil
                    end
                end)

                for _, v12 in ipairs({ "Sword", "Fruit", "Melee", "Gun" }) do
                    local podiumTouchBox = podiumModels:FindFirstChild(v12)
                    podiumTouchBox = podiumTouchBox and podiumTouchBox:FindFirstChild("PodiumTouchBox")

                    if podiumTouchBox and not v11[v12] then
                        if localPlayer:DistanceFromCharacter(podiumTouchBox.Position) > 12 then
                            HiddenMove(podiumTouchBox.CFrame * CFrame.new(0, 3, 9))
                        else
                            if not HiddenSettle((podiumTouchBox.CFrame * CFrame.new(0, 3, 6)).Position, 10) then
                                return "Go to the " .. v12 .. " statue"
                            end

                            if v12 == "Fruit" then
                                if not GetHiddenFruitM1() then
                                    EnsureHiddenFruit("the Fruit statue")
                                end

                                if not GetHiddenFruitM1() or not EquipHiddenWeapon("Blox Fruit") then
                                    NotifyHiddenFruitM1("the Fruit statue")
                                    HiddenEvent.skipped["Legendary Creator Statues"] = tick() + 1800
                                    return "Need a Blox Fruit with M1 for the Fruit statue", true
                                end

                                UseHiddenSkillAt(podiumTouchBox)
                            elseif v12 == "Gun" then
                                if not ShootHiddenGunAt(podiumTouchBox) then
                                    return "Getting a gun for the Gun statue"
                                end
                            else
                                if not EquipHiddenWeapon(v12) then
                                    return "Need a " .. v12 .. " weapon", true
                                end

                                if os.clock() - (HiddenEvent.lastHit or 0) >= 0.6 then
                                    HiddenEvent.lastHit = os.clock()
                                    HiddenModules.RegisterAttack:FireServer(0.3)
                                    HiddenModules.RegisterHit:FireServer(podiumTouchBox)
                                    v11.tries = v11.tries or {}
                                    v11.tries[v12] = (v11.tries[v12] or 0) + 1
                                    local flag = v11.tries[v12] >= 10

                                    if flag then
                                        flag = not (v11.seen and v11.seen[v12])
                                    end

                                    if flag then
                                        v11[v12] = true
                                    end
                                end
                            end
                        end

                        return "Power the " .. v12 .. " statue"
                    end
                end

                HiddenEvent.checked = 0
                return "Waiting for the statues to answer", true
            end,
        }

        tbl9[30] = {
            Island = "Marine Fortress",
            Name = "Fortress Flagpole",
            Run = function(arg)
                local v11 = GetHiddenState("Fortress Flagpole", function(arg2, arg3, arg4, arg5, arg6, arg7)
                    if arg3 == "Setup" then
                        arg2.flag = typeof(arg4) == "CFrame" and arg4.Position or arg2.flag
                        arg2.rope = typeof(arg5) == "CFrame" and arg5.Position or arg2.rope
                        arg2.hasRope = arg7 == true
                        arg2.time = tick()
                    elseif arg3 == "Started" then
                        arg2.rope = typeof(arg4) == "CFrame" and arg4.Position or arg2.rope
                    elseif arg3 == "RopeTaken" then
                        arg2.hasRope = true
                    end
                end)

                local flag = not v11.time

                if not flag then
                    local time_ = v11.time
                    flag = tick() - time_ > 20
                end

                if flag then
                    v11.time = tick()
                    arg:FireServer("Init")
                    task.wait(1.5)
                    return "Check the flagpole"
                end

                if v11.hasRope and v11.flag then
                    if HiddenSettle(v11.flag + Vector3.new(0, 3, 0), 3) then
                        SetHiddenStep("Raise the flag and dodge the cannons")
                        HoistHiddenFlag(arg, v11.flag + Vector3.new(0, 3, 0))
                        v11.time = nil
                    end

                    return "Raise the flag and dodge the cannons"
                end

                if not arg.Active or not v11.rope then
                    local Parlus = GetNpcPosition("Parlus")

                    if Parlus and HiddenSettle(Parlus + Vector3.new(0, 1.5, 3), 8) then
                        arg:FireServer("Start")
                        task.wait(1.5)
                    end

                    return "Talk to Parlus"
                end

                if HiddenSettle(v11.rope + Vector3.new(0, 3, 0), 6) then
                    arg:FireServer("TakeRope")
                    task.wait(1.5)
                    v11.time = nil
                end

                return "Take the hidden rope"
            end,
        }

        tbl9[31] = {
            Island = "Frozen Village",
            Name = "Breaking the Ice",
            Run = function()
                local iceberg = workspace:FindFirstChild("Iceberg")
                iceberg = iceberg and iceberg:FindFirstChild("IceRock")
                if not iceberg then
                    return "Waiting for the frozen teacher", true
                end
                HitHiddenPart(iceberg)
                return "Break the ice around the Ability Teacher"
            end,
        }

        tbl9[32] = {
            Island = "Middle Town",
            Name = "Early Access",
            RetryDelay = 600,
            Run = function(arg)
                local earlyAccess = HiddenEvent.earlyAccess
                local flag = not earlyAccess

                if not flag then
                    local time_ = earlyAccess.time
                    flag = tick() - time_ > 8
                end

                if flag then
                    earlyAccess = {
                        time = tick(),
                        available = arg:InvokeServer("IsAvailable") == true,
                        stage = arg:InvokeServer("GetState"),
                    }

                    HiddenEvent.earlyAccess = earlyAccess
                end

                local n = tonumber(earlyAccess.stage) or 0

                local function fn(arg2, ...)
                    if not HiddenSettle(arg2, 8) then
                        return
                    end

                    for _, v11 in ipairs({ ... }) do
                        local response, v12 = arg:InvokeServer(v11)

                        if type(v12) == "number" then
                            earlyAccess.stage = v12
                        end

                        task.wait(0.5)
                    end

                    earlyAccess.time = 0
                end

                local robotmegaSuperfan = workspace.NPCs:FindFirstChild("robotmega superfan")
                robotmegaSuperfan = robotmegaSuperfan and robotmegaSuperfan:GetPivot().Position + Vector3.new(0, 1.5, 3) or Vector3.new(-1044.5, 26, 1683)

                if n == 0 then
                    if not earlyAccess.available then
                        return "DevBros are not visiting Middle Town now", true
                    end
                    fn(robotmegaSuperfan, "InteractQuestGiver", "AcceptQuest")
                    return "Talk to robotmega superfan"
                end

                if n == 1 then
                    local earlyAccessBonusMomentAssets = workspace._WorldOrigin:FindFirstChild("EarlyAccessBonusMomentAssets")
                    earlyAccessBonusMomentAssets = earlyAccessBonusMomentAssets and earlyAccessBonusMomentAssets:FindFirstChild("KeySpot")
                    fn(earlyAccessBonusMomentAssets and earlyAccessBonusMomentAssets.Position + Vector3.new(0, 3, 0) or Vector3.new(-1052, 13, 1781), "CollectKey")
                    return "Find the Rear Door Key"
                end

                if n == 2 then
                    fn(Vector3.new(-1091.8, 14, 1806), "InteractMansionDoor")
                    return "Open the rear door"
                end

                if n == 3 then
                    HiddenEvent.infiltration = HiddenEvent.infiltration or tick()
                    local infiltration = HiddenEvent.infiltration

                    if tick() - infiltration > 9 then
                        HiddenEvent.infiltration = nil
                        fn(localPlayer.Character:GetPivot().Position, "FinishInfiltration")
                    end

                    return "Sneak into the dev room"
                end

                if n == 4 then
                    fn(robotmegaSuperfan, "InteractQuestGiver", "ClaimReward")
                    return "Report to robotmega superfan"
                end
                return "Waiting for Early Access", true
            end,
        }

        tbl9[33] = {
            Island = "Middle Town",
            Name = "Lookout",
            RetryDelay = 1200,
            Run = function(arg)
                local lookout = HiddenEvent.lookout
                local flag = not lookout

                if not flag then
                    local time_ = lookout.time
                    flag = tick() - time_ > 10
                end

                if flag then
                    local response = arg:InvokeServer("GetProgress")
                    lookout = { time = tick(), progress = type(response) == "table" and response or nil }
                    HiddenEvent.lookout = lookout
                end

                local progress = lookout.progress
                if not progress then
                    return "Waiting for Experienced Captain", true
                end

                if progress.Unlocked then
                    local experiencedCaptain = workspace.NPCs:FindFirstChild("Experienced Captain")
                    if experiencedCaptain and HiddenSettle(experiencedCaptain:GetPivot().Position + Vector3.new(0, 1.5, 4), 10) then
                        HiddenEvent.lookout = nil
                        return RunHiddenLookout(arg)
                    end
                    return "Go to the Experienced Captain for lookout duty"
                end

                if (progress.SecondsRemaining or 0) > 0 then
                    local time_ = lookout.time
                    local n = progress.SecondsRemaining - tick() - time_

                    if n > 300 then
                        HiddenEvent.retryOverride = HiddenEvent.retryOverride or {}
                        HiddenEvent.retryOverride.Lookout = n - 60
                    end

                    return "Captain needs time (" .. FormatMagnetTime(math.max(0, n)) .. ")", n > 300
                end

                local experiencedCaptain = workspace.NPCs:FindFirstChild("Experienced Captain")

                if experiencedCaptain and HiddenSettle(experiencedCaptain:GetPivot().Position + Vector3.new(0, 1.5, 4), 10) then
                    arg:InvokeServer("AdvanceIntroduction")
                    HiddenEvent.lookout = nil
                    task.wait(1)
                end

                return "Talk to Experienced Captain (" .. (progress.IntroVisits or 0) .. "/3)"
            end,
        }

        tbl9[34] = {
            Island = "Middle Town",
            Name = "X Marks The Spot",
            Run = function(arg)
                local v11 = GetHiddenState("X Marks The Spot", function(arg2, arg3, stage, arg4, arg5, arg6, arg7)
                    if arg3 == "State" then
                        arg2.stage = stage
                        arg2.target = typeof(arg4) == "CFrame" and arg4.Position or nil
                        arg2.piece = typeof(arg7) == "CFrame" and arg7.Position or nil
                    elseif arg3 == "Setup" or arg3 == "MapDropped" then
                        stage = arg3 == "Setup" and stage or arg4
                        arg2.pickup = typeof(stage) == "CFrame" and stage.Position or arg2.pickup
                    end
                end)

                local flag = not v11.stage

                if not flag then
                    flag = tick() - (v11.initialized or 0) > 60
                end

                if flag then
                    v11.initialized = tick()
                    arg:FireServer("Initialize")
                    task.wait(1.5)
                    return "Read treasure map state"
                end

                if v11.stage == "Tree" then
                    local v12 = FindTaggedPartIn(workspace.Map:FindFirstChild("Town"))

                    if v12 then
                        HitHiddenPart(v12)
                    end

                    return "Shake the tree for the map"
                end
if v11.stage == "Pickup" and v11.pickup then
                    if HiddenSettle(v11.pickup + Vector3.new(0, 2, 0), 6) then
                        arg:FireServer("PickupMap")
                        task.wait(1.5)
                    end

                    return "Pick up Treasure Map"
                end

                if v11.stage == "Map" and v11.piece then
                    if HiddenSettle(v11.piece + Vector3.new(0, 2, 0), 6) then
                        arg:FireServer("CollectCheckpoint")
                        task.wait(1.5)
                    end

                    return "Collect broken map piece"
                end

                if v11.stage == "Dig" and v11.target then
                    local v12 = FindTaggedPartNear(v11.target, 4)

                    if v12 then
                        HitHiddenPart(v12)
                    else
                        HiddenGoTo(v11.target + Vector3.new(0, 3, 5), 6)
                    end

                    return "Dig at the X"
                end

                if v11.stage == "Chest" then
                    local persistentParts = workspace._WorldOrigin:FindFirstChild("PersistentParts")
                    persistentParts = persistentParts and persistentParts:FindFirstChild("Buried Treasure")
                    local openPrompt = persistentParts and persistentParts:FindFirstChild("OpenPrompt", true)

                    if openPrompt and HiddenSettle(openPrompt.Parent.Position + Vector3.new(0, 2, 3), 6) then
                        fireproximityprompt(openPrompt)
                        task.wait(1.5)
                    end

                    return "Open Buried Treasure"
                end

                if v11.stage == "Enemies" then
                    local v12 = FindHiddenEnemy({ "Desert Skeleton" }, v11.target or localPlayer.Character:GetPivot().Position, 300)

                    if v12 then
                        KillHiddenEnemy(v12)
                    end

                    return "Defeat treasure guards"
                end

                return "Waiting for treasure", true
            end,
        }

        tbl9[35] = {
            Island = "Pirate Village",
            Name = "Windmill Maintenance",
            Run = function()
                local windmillRig = workspace.Map.Pirate:FindFirstChild("WindmillRig")
                windmillRig = windmillRig and windmillRig:FindFirstChild("Windmill_rig")
                if not windmillRig then
                    return "Waiting for windmill", true
                end

                if not EquipHiddenWeapon("Sword") then
                    return "Need a sword to cut the ropes", true
                end

                if not HiddenEvent.windmill then
                    HiddenEvent.windmill = { cut = {} }

                    HiddenEvent.windmill.connection = ListenHiddenMoment("Windmill Maintenance", function(arg, arg2)
                        if arg == "RopeCut" then
                            HiddenEvent.windmill.cut[arg2] = true
                        end
                    end)
                end

                for i_ = 1, 5 do
                    local v11 = windmillRig:FindFirstChild("Rope" .. i_ .. "A")

                    if v11 and not HiddenEvent.windmill.cut["Rope" .. i_] and v11.Transparency < 1 then
                        if localPlayer:DistanceFromCharacter(v11.Position) > 12 then
                            HiddenMove(v11.CFrame * CFrame.new(0, 0, 5))
                        elseif os.clock() - (HiddenEvent.lastHit or 0) >= 0.6 then
                            HiddenEvent.lastHit = os.clock()
                            HiddenModules.RegisterAttack:FireServer(0.3)
                            HiddenModules.RegisterHit:FireServer(v11)
                        end

                        return "Cut windmill rope " .. i_ .. "/5"
                    end
                end

                return "Waiting for windmill to spin", true
            end,
        }

        tbl9[36] = {
            Island = "Jungle",
            Name = "Zipline Repair",
            Run = function(arg)
                local zipline = HiddenEvent.zipline
                local flag = not zipline

                if not flag then
                    local time_ = zipline.time
                    flag = tick() - time_ > 30
                end

                if flag then
                    local v11 = nil

                    v11 = ListenHiddenMoment("Zipline Repair", function(arg2, arg3, arg4, arg5, arg6, arg7, arg8)
                        if arg2 == "Setup" and typeof(arg3) == "CFrame" then
                            HiddenEvent.zipline = { time = tick(), pickup = arg3.Position, target = arg7, source = arg8 }
                            v11:Disconnect()
                        end
                    end)

                    arg:FireServer("Initialize")
                    task.wait(2)

                    if v11.Connected then
                        v11:Disconnect()
                    end

                    return "Locate grappling hook"
                end

                local character = localPlayer.Character
                local grapplingHook = character:FindFirstChild("Grappling Hook") or localPlayer.Backpack:FindFirstChild("Grappling Hook")

                if not grapplingHook then
                    if HiddenSettle(zipline.pickup + Vector3.new(0, 2, 0), 6) then
                        arg:FireServer("PickupTool")
                        task.wait(1.5)
                    end

                    return "Pick up grappling hook"
                end

                if HiddenSettle(zipline.source + Vector3.new(0, 4, 0), 6) then
                    if grapplingHook.Parent ~= character then
                        character.Humanoid:EquipTool(grapplingHook)
                        task.wait(0.5)
                    end

                    local position = character.HumanoidRootPart.Position
                    local target = zipline.target
                    local v11 = require(ReplicatedStorage.Util.Trajectory).getArcAim(position, target)
                    arg:InvokeServer("Throw", "Grappling Hook", v11)
                    HiddenEvent.checked = 0
                    task.wait(2)
                end

                return "Throw hook to the zipline"
            end,
        }

        tbl9[37] = {
            Island = "Desert",
            Name = "Archaeologist's Tablet",
            Run = function()
                local archaeologistSTablet = workspace:FindFirstChild("Archaeologist's Tablet")
                if not archaeologistSTablet then
                    return "Waiting for tablet", true
                end

                for _, child in ipairs(archaeologistSTablet.Pillars:GetChildren()) do
                    local attribute = child:GetAttribute("NumHits") or 0
                    if attribute < 3 then
                        HitHiddenPart(child:FindFirstChild("SandLayer" .. attribute + 1) or child.SandLayer3)
                        return "Clear sand " .. child.Name .. " (" .. attribute .. "/3)"
                    end
                end

                return "Waiting for completion", true
            end,
        }

        tbl9[38] = {
            Island = "Desert",
            Name = "Rescue Hasan",
            RetryDelay = 600,
            Run = function(arg)
                local hasan = workspace.NPCs:FindFirstChild("Hasan")
                local position = hasan and hasan:GetPivot().Position or Vector3.new(1308, 23, 4492)

                if (arg.Progress or 0) >= 1 then
                    hasan = hasan and HiddenSettle(position + Vector3.new(0, 1.5, 4), 10)

                    if hasan then
                        arg:FireServer("Interact")
                        HiddenEvent.checked = 0
                        task.wait(1.5)
                    end

                    return "Talk to Hasan"
                end

                local v11 = FindHiddenEnemy({ "Desert Skeleton" }, Vector3.new(1300, 15, 4460), 250)

                if v11 then
                    HiddenEvent.farmHeight = 25
                    KillHiddenEnemy(v11)
                    HiddenEvent.farmHeight = nil
                    HiddenEvent.hasanTries = 0
                    HiddenEvent.waveStarted = tick()
                    return "Kill Desert Skeleton"
                end

                local rescueHasan = workspace:FindFirstChild("Rescue Hasan")
                rescueHasan = rescueHasan and rescueHasan:FindFirstChild("CutsceneTrigger")
                if not rescueHasan then
                    return "Waiting for the pyramid scene", true
                end

                if tick() - (HiddenEvent.hasanHelped or 0) < 90 then
                    HiddenEvent.stallGrace = tick() + 20
                    return "Waiting for Hasan's skeletons to come out of the coffins"
                end
                local flag = (HiddenEvent.hasanTries or 0) >= 2
                local flag2

                if flag then
                    flag2 = (HiddenEvent.hasanTries or 0) < 4
                else
                    flag2 = flag
                end

                if flag2 and hasan then
                    if HiddenSettle(position + Vector3.new(0, 1.5, 4), 10) then
                        arg:FireServer("Interact")
                        HiddenEvent.checked = 0
                        HiddenEvent.hasanTries = (HiddenEvent.hasanTries or 0) + 1
                        task.wait(1.5)
                    end

                    return "Talk to Hasan to claim the reward"
                end

                if (HiddenEvent.hasanTries or 0) >= 4 then
                    HiddenEvent.hasanTries = 0
                    HiddenEvent.skipped["Rescue Hasan"] = tick() + 600
                    HiddenEvent.waiting["Rescue Hasan"] = "Hasan's intro did not start"
                    HiddenEvent.current = nil
                    return "Hasan's intro did not start, trying again later", true
                end

                if not HiddenEvent.hasanEntering then
                    if not HiddenSettle(rescueHasan.Position + Vector3.new(0, 5, 38), 8) then
                        return "Go to the pyramid entrance"
                    end
                    HiddenRelease()
                    StopTweenNow()
                    task.wait(1.5)
                    HiddenEvent.hasanEntering = tick()
                    localPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(rescueHasan.Position + Vector3.new(0, 4, 0))
                end

                HiddenEvent.stallGrace = tick() + 30
                local v12 = RunHiddenDialogue({ "Help Hasan" }, 14)
                HiddenEvent.hasanEntering = nil

                if v12 then
                    HiddenEvent.hasanHelped = tick()
                    HiddenEvent.hasanTries = 0
                    return "Help Hasan"
                end

                HiddenEvent.hasanTries = (HiddenEvent.hasanTries or 0) + 1
                return "Walk into the pyramid again"
            end,
        }

        tbl9[39] = {
            Island = "Desert",
            Name = "Prickly Harvest",
            Requires = "Sea1/Desert/Rescue Hasan",
            RetryDelay = 900,
            Run = function(arg)
                local desertMerchant = workspace.NPCs:FindFirstChild("Desert Merchant")
                local flag = arg:InvokeServer("TurnInReady") == true

                if flag or not HiddenEvent.cactusStarted then
                    if desertMerchant and HiddenSettle(desertMerchant:GetPivot().Position + Vector3.new(0, 1.5, 4), 10) then
                        local response = arg:InvokeServer("Interact")
                        HiddenEvent.cactusStarted = response == "StartQuest" or response == "InProgress"
                        if response == "Unavailable" then
                            return "Cacti not blooming yet", true
                        end
                    end

                    return flag and "Turn in Cactus Petals" or "Talk to Desert Merchant"
                end

                local huge = math.huge
                local v11 = nil

                for _, child in ipairs(workspace.Map.Desert.Cacti:GetChildren()) do
                    local trunk = child:FindFirstChild("Trunk")

                    if trunk and trunk:HasTag("M1HitRegistry") then
                        local v12 = localPlayer:DistanceFromCharacter(trunk.Position)

                        if v12 < huge then
                            huge = v12
                            v11 = trunk
                        end
                    end
                end

                if v11 then
                    HitHiddenPart(v11)
                    return "Harvest cactus"
                end
                return "Waiting for cacti", true
            end,
        }

        HiddenQuests = tbl9
    end

    HiddenAnnouncements = {
        { "pirate sails", "Battle Plans" },
        { "drilling", "Magma Ore Extraction" },
        { "bananas", "Banana Tree" },
        { "curious smell", "Chef's Kiss" },
        { "rumbling echoes", "One Last Eruption" },
        { "dark energy", "Frozen Defense" },
        { "alarm has sounded", "Fortress Under Fire" },
        { "bell shimmers", "Echoes Through the Clouds" },
        { "skyland castle", "Unexpected Guest" },
        { "sewer", "Sewer Gangs" },
        { "clouds", "The Clown's Jewels" },
        { "cell", "Lever Jailbreak" },
        { "tavern", "Tavern Brawl" },
        { "snow heavily", "Snowman" },
        { "stands are filling", "Crowd Favorite" },
        { "crowd wants a show", "Crowd Favorite" },
        { "storm brews", "The Tyrant Awakens" },
        { "invaded skylands", "Unexpected Guest" },
        { "water is stirring", "Pearl of the Deep" },
        { "fishman lord has risen", "Pearl of the Deep" },
        { "junkyard", "Fountain Wire Repair" },
        { "magnetized", "Fountain Wire Repair" },
        { "military weaponry", "Fortress Under Fire" },
        { "loud drilling", "Magma Ore Extraction" },
        { "overflowing with bananas", "Banana Tree" },
        { "pirate sails", "Battle Plans" },
        { "fleet will be", "Battle Plans" },
        { "lookouts have spotted", "Battle Plans" },
        { "roar of excitement", "Crowd Favorite" },
        { "light of a full moon", "Sewer Gangs" },
        { "secret cloud", "The Clown's Jewels" },
        { "skylands castle", "Unexpected Guest" },
    }

    HiddenAnnounceDriven = {}

    for _, v6 in ipairs(HiddenAnnouncements) do
        HiddenAnnounceDriven[v6[2]] = true
    end

    HiddenRemoteChecks = {
        ["Crowd Favorite"] = function()
            return workspace:FindFirstChild("Ring") ~= nil
        end,
        ["Archaeologist's Tablet"] = function()
            return workspace:FindFirstChild("Archaeologist's Tablet") ~= nil
        end,
        ["Breaking the Ice"] = function()
            local iceberg = workspace:FindFirstChild("Iceberg")
            return iceberg ~= nil and iceberg:FindFirstChild("IceRock") ~= nil
        end,
        ["Rescue Hasan"] = function()
            local rescueHasan = workspace:FindFirstChild("Rescue Hasan")
            return rescueHasan ~= nil and rescueHasan:FindFirstChild("CutsceneTrigger") ~= nil
        end,
        ["Battle Plans"] = function()
            local v6 = GetHiddenIsland("Marine Fortress")
            return v6 ~= nil and #ListHiddenRaidShips(v6.World.Position) > 0
        end,
    }

    for _, v6 in ipairs(HiddenQuests) do
        if v6.BossNames and not HiddenRemoteChecks[v6.Name] then
            local bossNames = v6.BossNames

            HiddenRemoteChecks[v6.Name] = function()
                return FindAwakenedBoss(nil, bossNames) ~= nil
            end
        end
    end

    local byPath={}
    for _,quest in ipairs(HiddenQuests) do
        local path="Sea1/"..quest.Island.."/"..quest.Name
        assert(type(quest.Run)=="function" and not byPath[path],path)
        byPath[path]=quest
    end
    for _,route in ipairs(routes) do
        route.q=assert(byPath[route.path],route.path)
    end
    local function announce(text)
        local msg=tostring(text):lower()
        for _,pair in ipairs(HiddenAnnouncements) do
            if msg:find(pair[1],1,true) then
                HiddenEvent.announced[pair[2]]=tick()
                HiddenEvent.skipped[pair[2]]=nil
            end
        end
    end
    HiddenEvent.announced={}
    local notices=localPlayer.PlayerGui:FindFirstChild("Notifications")
    if notices then
        track(notices.DescendantAdded:Connect(function(node)
            if node:IsA("TextLabel") then task.delay(0.1,function() if alive then announce(node.Text) end end) end
        end))
    end
    local function release()
        _G.FastAttackTick=nil
        pcall(HiddenRelease)
        pcall(StopHiddenDodge)
        pcall(LeaveHiddenCannon)
        pcall(StopTweenNow)
        HiddenEvent.fighting=nil
    end
    local function shutdown()
        alive=false
        release()
        for c in pairs(connections) do c:Disconnect() end
        table.clear(connections)
    end
    local function progress(data)
        local n,done=0,{}
        for _,route in ipairs(routes) do
            local v=data[route.path]
            if v==true or (type(v)=="table" and v.Completed==true) then
                done[route.path]=true
                n+=1
            end
        end
        return n,done
    end
    local function order(map,level)
        local list,tiers={},{}
        for _,entry in pairs(map.findCurrentMap().Islands) do
            local tags=entry.Tags or {}
            if not table.find(tags,"GatewayBlocked") and not table.find(tags,"NavigationBlocked")
                and map.getIfRequirementsPass(entry,level) then
                local key=entry.Index.Key
                local rank=tonumber(map.getMinimumLevel(entry))
                if rank and type(key)=="string" then table.insert(list,{key=key,rank=rank}) end
            end
        end
        table.sort(list,function(a,b)
            if a.rank==b.rank then return a.key<b.key end
            return a.rank<b.rank
        end)
        local previous
        for _,v in ipairs(list) do
            if previous~=v.rank then table.insert(tiers,{}) previous=v.rank end
            table.insert(tiers[#tiers],v.key)
        end
        return tiers
    end
    local puzzle={}
    local function tapIsland(b)
        local center=b.AbsolutePosition+b.AbsoluteSize*0.5
        for _,node in ipairs(localPlayer.PlayerGui:GetGuiObjectsAtPosition(center.X,center.Y)) do
            if node==b or node:IsDescendantOf(b) then
                return SecretQuestSendMobileTouchTap(center.X,center.Y,0.05)
            end
            if node.Active then break end
        end
        return false
    end
    local function finale(level)
        HiddenEvent.current="World Teleporter"
        local town=workspace.Map:FindFirstChild("Town")
        local gateway=town and town:FindFirstChild("WorldTeleporter")
        local smoke=gateway and gateway:FindFirstChild("Smokes")
        if not smoke then
            HiddenMove(CFrame.new(-900.3,10.98,1639.48))
            return SetHiddenStep("Đến Middle Town")
        end
        if localPlayer:GetAttribute("UnlockedGateways")~=true then
            return SetHiddenStep("Chờ UnlockedGateways")
        end
        local gui=localPlayer.PlayerGui:FindFirstChild("WorldTeleporterRoot")
        local ring=gui and gui:FindFirstChild("IslandRing",true)
        if puzzle.reset and puzzle.reset==gui then
            HiddenMove(smoke.CFrame*CFrame.new(35,0,0))
            return SetHiddenStep("Mở lại bản đồ")
        end
        if not ring then
            puzzle={}
            HiddenMove(smoke.CFrame)
            return SetHiddenStep("Chờ IslandRing")
        end
        local now=os.clock()
        if puzzle.ring~=ring then
            puzzle={ring=ring,tiers=order(HiddenModules.Map,level),index=1,since=now,nextAt=0}
        end
        if now<puzzle.nextAt then return end
        if now-puzzle.since>15 then puzzle.reset=gui return end
        if puzzle.pending then
            local b=puzzle.pending
            if b.Parent and b:IsDescendantOf(ring) and b.Active and b.Visible then
                if puzzle.retryAt and now>=puzzle.retryAt then
                    puzzle.retryAt=nil
                    tapIsland(b)
                end
                return SetHiddenStep("Chờ xác nhận "..puzzle.key)
            end
            puzzle.pending=nil
            puzzle.index+=1
            puzzle.since=now
        end
        local tier=puzzle.tiers[puzzle.index]
        if not tier then return SetHiddenStep("Chờ CompletedMap và LevelCap") end
        for _,key in ipairs(tier) do
            local tile=ring:FindFirstChild(key)
            local b=tile and tile:FindFirstChild("Button")
            if b and b:IsA("ImageButton") and b.Visible and b.Active and b.AbsoluteSize.X>0 and b.AbsoluteSize.Y>0 then
                SetHiddenStep(("%d/%d • %s"):format(puzzle.index,#puzzle.tiers,key))
                local fire=getgenv().firesignal or realSignal
                puzzle.retryAt=nil
                if type(fire)=="function" and pcall(fire,b.Activated) then
                    puzzle.retryAt=now+2
                elseif not tapIsland(b) then
                    puzzle.nextAt=now+2
                    return SetHiddenStep("Chạm đảo "..key)
                end
                puzzle.pending=b
                puzzle.key=key
                puzzle.nextAt=now+0.6
                return
            end
        end
        SetHiddenStep("Chờ nút đảo "..puzzle.index)
    end
    local current,since,arrived,lastPoll,lastHop=nil,0,nil,-100,-100
    local function clear()
        current,arrived=nil,nil
        HiddenEvent.current=nil
        release()
    end
    local function deferRoute(seconds)
        if current then HiddenEvent.skipped[current.q.Name]=tick()+seconds end
        clear()
    end
    local function choose(done,loaded,hint)
        local best,priority=nil,math.huge
        for _,route in ipairs(routes) do
            local q=route.q
            if done[route.path] or (q.Requires and not done[q.Requires]) or tick()<(HiddenEvent.skipped[q.Name] or 0) then continue end
            local moment=loaded[q.Name]
            local active=moment and moment.Active~=false
            local hinted=q.BossNames and IsHiddenBossHinted(hint,q.HintIsland,q.BossNames)
            local recent=tick()-(HiddenEvent.announced[q.Name] or 0)<360
            local boss=q.BossNames and FindAwakenedBoss(nil,q.BossNames)
            if not active and not boss and not recent and q.Precheck then
                local ok,pass,reason=pcall(q.Precheck,hint)
                if not ok or not pass then
                    if not ok then Report("[Secret] "..q.Name.." • "..tostring(pass)) end
                    if not q.BossNames and reason then SetTask("SideTask",tostring(reason)) end
                    continue
                end
            end
            local score=(boss and 0) or (active and 1) or (recent and 2) or (hinted and 3) or 4
            if score<priority then priority=score best=route end
        end
        return best
    end
    local function step(level)
        owner=localPlayer.Character
        deadline=os.clock()+180
        guard()
        local now=os.clock()
        if now-lastPoll>=5 or HiddenEvent.checked==0 then
            local response=ReplicatedStorage.Modules.Net["RF/RequestBonusMomentReplication"]:InvokeServer({Type="GetMomentProgress"})
            guard()
            assert(type(response)=="table" and type(response.Data)=="table","Thiếu GetMomentProgress.Data")
            HiddenEvent.done,HiddenEvent.progress=progress(response.Data)
            lastPoll=now
            HiddenEvent.checked=tick()
        end
        local done=HiddenEvent.progress
        if current and done[current.path] then clear() end
        local ok,claim=pcall(ClaimHiddenReward)
        if not ok and not HiddenEvent.claimError then HiddenEvent.claimError=true Report("[Secret Quest] "..tostring(claim)) end
        if ok and claim then HiddenEvent.checked=0 return end
        if HiddenEvent.done==39 then return finale(level) end
        local loaded=HiddenModules.Controller:GetLoadedMoments()
        assert(type(loaded)=="table","Thiếu GetLoadedMoments")
        local hint=GetHiddenRaidHint()
        if not current then
            current=choose(done,loaded,hint)
            since=tick()
        end
        if not current then
            SetHiddenStep("Chờ sự kiện • "..tostring(hint.Island or "chưa có hint"))
            if Config.AutoHopSecretHint and Config.AutoHop and hint.Island and tick()-lastHop>90 then
                for _,route in ipairs(routes) do
                    if not done[route.path] and route.q.BossNames and IsHiddenBossHinted(hint,route.q.HintIsland,route.q.BossNames) then return end
                end
                lastHop=tick()
                Hop("Secret Hint")
            end
            return
        end
        local q=current.q
        HiddenEvent.current=q.Name
        HiddenEvent.currentIsland=q.Island
        if tick()-since>210 then return deferRoute(30) end
        local moment=loaded[q.Name]
        if not moment then
            local boss=q.BossNames and FindAwakenedBoss(nil,q.BossNames)
            if boss then KillHiddenEnemy(boss) HiddenEvent.checked=0 return end
            if q.NoMoment then
                local msg=q.NoMoment()
                if msg then SetHiddenStep(msg) return end
            end
            if localPlayer:DistanceFromCharacter(current.point)>110 then
                SetHiddenStep("Đến "..q.Island)
                HiddenMove(CFrame.new(current.point))
                return
            end
            arrived=arrived or tick()
            SetHiddenStep("Chờ sự kiện tại "..q.Island)
            if tick()-arrived>10 then deferRoute(q.RetryDelay or 35) end
            return
        end
        arrived=nil
        pcall(AutoHiddenDialogue)
        guard()
        local text,blocked=q.Run(moment)
        SetHiddenStep(text or "Đang làm")
        if blocked and tick()-since>10 then deferRoute(30) end
    end
    return {step=step,stop=shutdown,skip=deferRoute}
end

local function installAndepzaiIcon()
  local asset = getcustomasset or getsynasset
  if type(asset) ~= "function" or type(writefile) ~= "function" then
    return nil, "getcustomasset/getsynasset or writefile unavailable"
  end

  local path = Config.IconFile
  local ok = pcall(function()
    if type(isfile) ~= "function" or not isfile(path) then
      local body = game:HttpGet(Config.IconUrl)
      if type(body) ~= "string" or #body < 64 then
        error("icon download returned an invalid body")
      end
      writefile(path, body)
    end
  end)
  if not ok then
    return nil, "icon download/write failed"
  end

  local loaded, image = pcall(asset, path)
  if loaded and type(image) == "string" and image ~= "" then
    return image
  end
  return nil, "icon asset conversion failed"
end

local andepzaiScriptRoute = getgenv().__ANDEPZAI_SCRIPT_ROUTE
getgenv().__ANDEPZAI_SCRIPT_ROUTE = nil
local str = "[Andepzai Hub] "
local genv = getgenv()

if true then
  if true then

    local loaderGuiInstance = nil
    local isLoaderClosed = false
    local viewportSizeConnection = nil
    local activeLogRows = {}
    local logRowIndex = 0
    local destroyLoaderUI = nil
    local updateLoaderProgress = nil
    local addLoaderLog = nil

    local function createWhitelistLoaderGUI()
      local ok, result = pcall(function()
        local Players = game:GetService("Players")
        local TweenService = game:GetService("TweenService")
        local localPlayer = Players.LocalPlayer

        if localPlayer then
          local playerGui = localPlayer:WaitForChild("PlayerGui")
          local kind = type(gethui)

          if kind == "function" then
            local ok, result = pcall(gethui)

            if ok then
              if typeof(result) == "Instance" then
                playerGui = result
              end
            end
          end

          local andepzaiHubWhitelistLoader = playerGui:FindFirstChild("AndepzaiHubWhitelistLoader")

          if andepzaiHubWhitelistLoader then
            andepzaiHubWhitelistLoader:Destroy()
          end

          local function createInstance(arg, arg2, parent)
            local instance = Instance.new(arg)

            for k, v4 in pairs(arg2) do
              instance[k] = v4
            end

            instance.Parent = parent
            return instance
          end

          local ScreenGui = createInstance("ScreenGui", {Name = "AndepzaiHubWhitelistLoader", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1000000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, playerGui)
          local Frame = createInstance("Frame", {Name = "Backdrop", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(4, 6, 13), BackgroundTransparency = 0.2, BorderSizePixel = 0, Active = true}, ScreenGui)
          createInstance("UIGradient", {
            Color = ColorSequence.new({
              ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 9, 20)),
              ColorSequenceKeypoint.new(0.55, Color3.fromRGB(13, 10, 23)),
              ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 14, 21))
            }),
            Rotation = 125
          }, Frame)
          local Frame2 = createInstance("Frame", {Name = "LoaderCard", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 18), Size = UDim2.new(0, 530, 0, 350), BackgroundColor3 = Color3.fromRGB(13, 16, 27), BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true}, Frame)
          createInstance("UICorner", {CornerRadius = UDim.new(0, 22)}, Frame2)
          createInstance("UIStroke", {Color = Color3.fromRGB(255, 207, 113), Transparency = 0.72, Thickness = 1}, Frame2)
          createInstance("UIGradient", {
            Color = ColorSequence.new({
              ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 23, 37)),
              ColorSequenceKeypoint.new(0.58, Color3.fromRGB(12, 15, 26)),
              ColorSequenceKeypoint.new(1, Color3.fromRGB(17, 20, 32))
            }),
            Rotation = 135
          }, Frame2)
          local UIScale = createInstance("UIScale", {Scale = 0.9}, Frame2)

          local function updateViewportScale()
            local currentCamera = workspace.CurrentCamera
            local viewportSize

            if currentCamera then
              viewportSize = currentCamera.ViewportSize or Vector2.new(800, 600)
            else
              viewportSize = Vector2.new(800, 600)
              UIScale.Scale = math.clamp(math.min(viewportSize.X / 610, viewportSize.Y / 430), 0.58, 1)
              return
            end

            UIScale.Scale = math.clamp(math.min(viewportSize.X / 610, viewportSize.Y / 430), 0.58, 1)
          end

          updateViewportScale()
          local currentCamera = workspace.CurrentCamera

          if currentCamera then
            viewportSizeConnection = currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewportScale)
          end

          local Frame3 = createInstance("Frame", {Name = "BrandMark", Position = UDim2.new(0, 27, 0, 24), Size = UDim2.new(0, 42, 0, 42), BackgroundColor3 = Color3.fromRGB(255, 188, 67), BorderSizePixel = 0}, Frame2)
          createInstance("UICorner", {CornerRadius = UDim.new(0, 13)}, Frame3)
          createInstance("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(255, 220, 123), Color3.fromRGB(255, 145, 46)), Rotation = 135}, Frame3)
          createInstance("TextLabel", {Name = "Letter", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "A", TextColor3 = Color3.fromRGB(29, 20, 12), Font = Enum.Font.GothamBold, TextSize = 21}, Frame3)
          createInstance("TextLabel", {Name = "Title", Position = UDim2.new(0, 83, 0, 23), Size = UDim2.new(0, 275, 0, 25), BackgroundTransparency = 1, Text = "Andepzai Hub", TextColor3 = Color3.fromRGB(247, 248, 252), Font = Enum.Font.GothamBold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left}, Frame2)
          createInstance("TextLabel", {Name = "Subtitle", Position = UDim2.new(0, 84, 0, 48), Size = UDim2.new(0, 295, 0, 18), BackgroundTransparency = 1, Text = "FAST WHITELIST  /  V5.0", TextColor3 = Color3.fromRGB(137, 143, 163), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left}, Frame2)
          local Frame4 = createInstance("Frame", {Name = "SecureBadge", Position = UDim2.new(1, -133, 0, 31), Size = UDim2.new(0, 84, 0, 25), BackgroundColor3 = Color3.fromRGB(101, 224, 168), BackgroundTransparency = 0.9, BorderSizePixel = 0}, Frame2)
          createInstance("UICorner", {CornerRadius = UDim.new(1, 0)}, Frame4)
          createInstance("UIStroke", {Color = Color3.fromRGB(101, 224, 168), Transparency = 0.6}, Frame4)
          createInstance("TextLabel", {Name = "BadgeText", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "PROTECTED", TextColor3 = Color3.fromRGB(120, 231, 181), Font = Enum.Font.GothamBold, TextSize = 9}, Frame4)
          local TextButton = createInstance("TextButton", {Name = "CloseButton", Position = UDim2.new(1, -40, 0, 28), Size = UDim2.new(0, 27, 0, 27), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0, AutoButtonColor = false, Text = "×", TextColor3 = Color3.fromRGB(171, 176, 194), Font = Enum.Font.GothamMedium, TextSize = 19}, Frame2)
          createInstance("UICorner", {CornerRadius = UDim.new(1, 0)}, TextButton)
          createInstance("Frame", {Name = "Divider", Position = UDim2.new(0, 27, 0, 82), Size = UDim2.new(1, -54, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.91, BorderSizePixel = 0}, Frame2)
          local TextLabel = createInstance("TextLabel", {Name = "CurrentStatus", Position = UDim2.new(0, 27, 0, 98), Size = UDim2.new(1, -120, 0, 25), BackgroundTransparency = 1, Text = "Connecting to whitelist server...", TextColor3 = Color3.fromRGB(237, 239, 247), Font = Enum.Font.GothamSemibold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, Frame2)
          local TextLabel2 = createInstance("TextLabel", {Name = "ProgressPercent", Position = UDim2.new(1, -85, 0, 98), Size = UDim2.new(0, 58, 0, 25), BackgroundTransparency = 1, Text = "0%", TextColor3 = Color3.fromRGB(255, 199, 95), Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right}, Frame2)
          local Frame5 = createInstance("Frame", {Name = "ProgressTrack", Position = UDim2.new(0, 27, 0, 131), Size = UDim2.new(1, -54, 0, 7), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.91, BorderSizePixel = 0, ClipsDescendants = true}, Frame2)
          createInstance("UICorner", {CornerRadius = UDim.new(1, 0)}, Frame5)
          local Frame6 = createInstance("Frame", {Name = "ProgressFill", Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 185, 64), BorderSizePixel = 0}, Frame5)
          createInstance("UICorner", {CornerRadius = UDim.new(1, 0)}, Frame6)
          createInstance("UIGradient", {
            Color = ColorSequence.new({
              ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 147, 47)),
              ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 226, 128)),
              ColorSequenceKeypoint.new(1, Color3.fromRGB(143, 115, 255))
            })
          }, Frame6)
          local Frame7 = createInstance("Frame", {Name = "ActivityCard", Position = UDim2.new(0, 27, 0, 157), Size = UDim2.new(1, -54, 0, 145), BackgroundColor3 = Color3.fromRGB(5, 8, 16), BackgroundTransparency = 0.28, BorderSizePixel = 0, ClipsDescendants = true}, Frame2)
          createInstance("UICorner", {CornerRadius = UDim.new(0, 14)}, Frame7)
          createInstance("UIStroke", {Color = Color3.new(1, 1, 1), Transparency = 0.92}, Frame7)
          createInstance("TextLabel", {Name = "ActivityTitle", Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -32, 0, 17), BackgroundTransparency = 1, Text = "LIVE ACTIVITY", TextColor3 = Color3.fromRGB(116, 123, 145), Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left}, Frame7)
          local Frame8 = createInstance("Frame", {Name = "LogRows", Position = UDim2.new(0, 16, 0, 33), Size = UDim2.new(1, -32, 1, -41), BackgroundTransparency = 1}, Frame7)
          createInstance("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom}, Frame8)
          local Frame9 = createInstance("Frame", {Name = "ConnectionIndicator", Position = UDim2.new(0, 28, 0, 324), Size = UDim2.new(0, 7, 0, 7), BackgroundColor3 = Color3.fromRGB(101, 224, 168), BorderSizePixel = 0}, Frame2)
          createInstance("UICorner", {CornerRadius = UDim.new(1, 0)}, Frame9)
          local TextLabel3 = createInstance("TextLabel", {Name = "ConnectionText", Position = UDim2.new(0, 42, 0, 317), Size = UDim2.new(1, -70, 0, 21), BackgroundTransparency = 1, Text = "Encrypted connection active", TextColor3 = Color3.fromRGB(116, 123, 145), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left}, Frame2)
          local n2 = 0
          local tween = nil

          local function updateLoaderProgressFunc(arg, text, arg2)
            if isLoaderClosed then
              return
            end

            if ScreenGui.Parent then
              n2 = math.max(n2, math.clamp(tonumber(arg) or 0, 0, 100))

              if text then
                TextLabel.Text = text
              end

              TextLabel2.Text = tostring(math.floor(n2 + 0.5)) .. "%"

              if arg2 ~= "success" then
                if arg2 == "warning" then
                  TextLabel.TextColor3 = Color3.fromRGB(255, 153, 147)
                  TextLabel2.TextColor3 = Color3.fromRGB(255, 134, 127)
                  Frame9.BackgroundColor3 = Color3.fromRGB(255, 119, 114)
                  TextLabel3.Text = "Execution error captured"
                end
              else
                TextLabel.TextColor3 = Color3.fromRGB(126, 235, 187)
                TextLabel2.TextColor3 = Color3.fromRGB(101, 224, 168)
                Frame9.BackgroundColor3 = Color3.fromRGB(101, 224, 168)
                TextLabel3.Text = "Whitelist session verified"
              end

              if tween then
                tween:Cancel()
              end

              tween = TweenService:Create(Frame6, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Size = UDim2.fromScale(n2 / 100, 1)})
              tween:Play()
              return
            end
          end

          updateLoaderProgress = updateLoaderProgressFunc

          local function addLoaderLogFunc(arg, arg2)
            if isLoaderClosed then
              return
            end

            if ScreenGui.Parent then
              while #activeLogRows >= 5 do
                local oldestRow = table.remove(activeLogRows, 1)

                if oldestRow then
                  oldestRow:Destroy()
                end
              end

              logRowIndex += 1
              local statusColor

              if arg2 ~= "success" then
                if arg2 ~= "warning" then
                  statusColor = Color3.fromRGB(255, 195, 86)
                else
                  statusColor = Color3.fromRGB(255, 119, 114)
                end
              else
                statusColor = Color3.fromRGB(101, 224, 168)
              end

              local Frame10 = createInstance("Frame", {Name = "ActivityRow", Size = UDim2.new(1, 0, 0, 17), BackgroundTransparency = 1, LayoutOrder = logRowIndex}, Frame8)
              local Frame11 = createInstance("Frame", {Position = UDim2.new(0, 0, 0, 6), Size = UDim2.new(0, 6, 0, 6), BackgroundColor3 = statusColor, BorderSizePixel = 0}, Frame10)
              createInstance("UICorner", {CornerRadius = UDim.new(1, 0)}, Frame11)
              local logTextColor = ((arg2 ~= "warning") and Color3.fromRGB(184, 190, 207)) or Color3.fromRGB(255, 153, 147)
              createInstance("TextLabel", {
                Position = UDim2.new(0, 15, 0, 0),
                Size = UDim2.new(1, -15, 1, 0),
                BackgroundTransparency = 1,
                Text = tostring(arg),
                TextColor3 = logTextColor,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Font = Enum.Font.Code,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left
              }, Frame10)
              table.insert(activeLogRows, Frame10)
              return
            end
          end

          addLoaderLog = addLoaderLogFunc

          destroyLoaderUI = function(arg)
            if isLoaderClosed then
              return
            end

            task.delay(math.max(0, tonumber(arg) or 0), function()
              if isLoaderClosed then
                return
              end

              if ScreenGui.Parent then
                isLoaderClosed = true

                if viewportSizeConnection then
                  viewportSizeConnection:Disconnect()
                  viewportSizeConnection = nil
                end

                local tbl8 = {Scale = UIScale.Scale * 0.92}
                TweenService:Create(UIScale, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In), tbl8):Play()
                TweenService:Create(Frame2, TweenInfo.new(0.18), {BackgroundTransparency = 1}):Play()
                TweenService:Create(Frame, TweenInfo.new(0.2), {BackgroundTransparency = 1}):Play()

                local function destroyLoaderGUIFunc()
                  if ScreenGui then
                    ScreenGui:Destroy()
                    return
                  end
                end

                task.delay(0.22, destroyLoaderGUIFunc)
                return
              end
            end)
          end

          TextButton.MouseButton1Click:Connect(function()
            destroyLoaderUI(0)
          end)

          local tbl8 = {Scale = UIScale.Scale / 0.9}
          TweenService:Create(UIScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), tbl8):Play()
          TweenService:Create(Frame2, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0.5, 0)}):Play()
          return ScreenGui
        end

        return nil
      end)

      if ok then
        v = result
        return
      end
    end

    createWhitelistLoaderGUI()

    local function setLoaderStatus(arg, arg2)
      if v then
        if isLoaderClosed then
          return
        end

        pcall(function()
          local str2 = tostring(arg)
          local n2, str3

          if string.find(str2, "starting", 1, true) then
            n2 = 20
            str3 = "Initializing whitelist"
          elseif string.find(str2, "Verifying", 1, true) then
            n2 = 60
            str3 = "Verifying credentials"
          else
            n2 = nil

            if string.find(str2, "successfully", 1, true) then
              arg2 = "success"
              n2 = 100
              str3 = "Ready — whitelist authorized"
            else
              str3 = str2
            end
          end

          updateLoaderProgress(n2 or 0, str3, arg2)
          addLoaderLog(str2, arg2)
        end)

        return
      end
    end

    local function logLoaderInfo(arg)
      setLoaderStatus(arg, "info")
    end

    local function logLoaderWarning(arg)
      warn(str .. tostring(arg))
      setLoaderStatus(arg, "warning")
    end

    local now = os.clock()
    logLoaderInfo("Whitelist v5.0 starting...")

    local HttpService = game:GetService("HttpService")
    local Players = game:GetService("Players")
    local localPlayer = Players.LocalPlayer

    local handlers = {}
    local candidateHandlers = {
      request,
      http_request,
      syn and syn.request,
      http and http.request
    }

    for _, handlerFunc in ipairs(candidateHandlers) do
      if type(handlerFunc) == "function" then
        local exists = false

        for _, handler in ipairs(handlers) do
          if handler == handlerFunc then
            exists = true
            break
          end
        end

        if not exists then
          handlers[#handlers + 1] = handlerFunc
        end
      end
    end

    if true then
      local function invokeHttpHandler(arg)
        return handlers[1](arg)
      end

      local function pcallHttpHandler(arg)
        local ok, result = pcall(invokeHttpHandler, arg)
        return ok, result
      end

      local function sendHttpRequest(arg, arg2)
        return pcallHttpHandler(arg2)
      end


      local key_ = getgenv().Key or _G.Key
      local name = localPlayer and localPlayer.Name or "unknown"

      logLoaderInfo("Initialized successfully (" .. (string.format("%.2f", os.clock() - now) .. "s)."))
      if type(destroyLoaderUI) == "function" then
        pcall(destroyLoaderUI, 0.5)
      end
      local currentKey = key_
      local userId = (localPlayer and localPlayer.UserId) or 0
      local userIdStr = tostring(userId)
      local currentPlayerName = name
      local configSettings = Config

      if not configSettings then
        configSettings = {Team = "Pirates", FastTween = true, AutoHop = true, HopWhenIdle = true, FpsBoost = true, FpsCap = 25, BlockAcc = false, BlackScreen = false, ["Buy Haki"] = {Skyjump = true, Buso = true, Soru = true, Observation = true}, CursedDualKatana = false, SoulGuitar = false, FarmBoneForx2EXP = false, WebhookEnabled = false, WebhookUrl = "", WebhookIntervalMinutes = 5}
      end

      while true do
        Config = configSettings
        local genv2

        if type(getgenv) ~= "function" then
          genv2 = _G
        else
          genv2 = getgenv() or _G
        end

        -- Re-execution blocker removed: allows clean reload
        if genv2.Andepzai and genv2.Andepzai.HUD then
          pcall(function() genv2.Andepzai.HUD:Destroy() end)
        end

        genv2.Andepzai = {executed = true, at = os.time(), JobId = game.JobId}

        if Config.FarmBoneForx2EXP == nil then
          Config.FarmBoneForx2EXP = true
        end

        _G.NR = Config.BlackScreen == true

        local function toggle3DRendering()
          game:GetService("RunService"):Set3dRenderingEnabled(not _G.NR)
        end

        pcall(toggle3DRendering)

        if Config.FpsCap then
          if type(setfpscap) == "function" then
            pcall(setfpscap, Config.FpsCap)
          end
        end

        local function autoSelectTeam()
          local str4 = ((Config.Team ~= "Marines") and "Pirates") or "Marines"

          pcall(function()
            local remotes = game.ReplicatedStorage:WaitForChild("Remotes", 3)

            if remotes then
              local commF = remotes:WaitForChild("CommF_", 3)
              if commF then
                commF:InvokeServer("SetTeam", str4)
                return
              end
            end
          end)

          pcall(function()
            local guiButton = game.Players.LocalPlayer.PlayerGui["Main (minimal)"].ChooseTeam.Container[str4].Frame:FindFirstChildWhichIsA("GuiButton")

            if guiButton then
              if firesignal then
                pcall(firesignal, guiButton.Activated)
                pcall(firesignal, guiButton.MouseButton1Click)
              end

              if getconnections then
                for _, v14 in ipairs({guiButton.Activated, guiButton.MouseButton1Click}) do
                  for _, v15 in ipairs(getconnections(v14)) do
                    pcall(v15.Function)
                    break
                  end
                end

                return
              end
            end
          end)
        end

        if not game:IsLoaded() then
          pcall(function()
            game.Loaded:Wait()
          end)
        end

        local localPlayer2 = game:GetService("Players").LocalPlayer
        local waterWalk = workspace:FindFirstChild("WaterWalk")
        local part

        if waterWalk then
          if waterWalk:IsA("BasePart") then
            part = waterWalk
          elseif waterWalk then
            part = Instance.new("Part")
          else
            part = Instance.new("Part")
          end
        else
          part = Instance.new("Part")
        end

        part.Name = "WaterWalk"
        part.Size = Vector3.new(2048, 1, 2048)
        part.Transparency = 1
        part.Anchored = true
        part.CanCollide = false
        part.Parent = workspace

        task.spawn(function()
          while task.wait() do
            local character = localPlayer2.Character
            local humanoidRootPart, y, flag2

            if character then
              humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
              local humanoid = character:FindFirstChildOfClass("Humanoid")

              if humanoidRootPart then
                y = humanoidRootPart.Position.Y
                flag2 = (((y and (y >= -120)) and (y <= 0)) and humanoid) and not humanoid.Sit
              else
                y = humanoidRootPart
                flag2 = y
              end
            else
              humanoidRootPart = character
              y = humanoidRootPart
              flag2 = y
            end

            part.CanCollide = flag2 == true

            if flag2 then
              part.Position = Vector3.new(humanoidRootPart.Position.X, -5, humanoidRootPart.Position.Z)
            end
          end
        end)

        local now2 = os.clock()

        while game.Players.LocalPlayer and not game.Players.LocalPlayer.Team do
          if (os.clock() - now2) < 6 then
            if game.Players.LocalPlayer:FindFirstChild("PlayerGui") then
              autoSelectTeam()
            end

            task.wait(0.15)
            continue
          end

          break
        end

        pcall(function()
          local playerGui = game.Players.LocalPlayer:FindFirstChild("PlayerGui")

          if playerGui then
            local mainMinimal = playerGui:FindFirstChild("Main (minimal)")

            if mainMinimal then
              mainMinimal.Enabled = false
              mainMinimal:Destroy()
              return
            end
          end
        end)

        _G.NR = Config.BlackScreen == true

        local function toggle3DRenderingAlt()
          game:GetService("RunService"):Set3dRenderingEnabled(not _G.NR)
        end

        hasBoughtSkyjump = false
        hasBoughtBuso = false
        hasBoughtSoru = false
        hasBoughtObservation = false

        pcall(toggle3DRenderingAlt)
          local flag2 = os.time() >= 1756319996
          local flag3 = false

          local function autoServerHop()
            if flag3 or _G.Stop then return end
            flag3 = true
            task.spawn(function()
              for attempt = 1, 3 do
                if _G.Stop then break end
                pcall(function() game:GetService("TeleportService"):TeleportReconnect() end)
                task.wait(5)
              end
              flag3 = false
            end)
          end

          UnifiedReconnect = autoServerHop

          CheckKick = function(arg)
            local ok, name = pcall(function()
              return arg.Name
            end)
            if not ok or (name ~= "ErrorPrompt") then
              return
            end
            task.wait(1)
            UnifiedReconnect("ErrorPrompt")

            pcall(function()
              arg:Destroy()
            end)
          end

          local coreGui = game:GetService("CoreGui")
          local promptGui = coreGui:FindFirstChild("RobloxPromptGui")
          local promptOverlay = promptGui and promptGui:FindFirstChild("promptOverlay")
          if promptOverlay then
            promptOverlay.ChildAdded:Connect(CheckKick)
          end
          local flag4 = false

          game:GetService("LogService").MessageOut:Connect(function(arg)
            local securityKickOrErrorLog = ((type(arg) ~= "string") and "") or (arg:lower() or "")

            if not flag4 then
              if not securityKickOrErrorLog:find("security kick, please rejoin", 1, true) then
                if securityKickOrErrorLog:find("server kick message:", 1, true) then
                  if not securityKickOrErrorLog:find("security kick", 1, true) then
                    if securityKickOrErrorLog:find("security kick", 1, true) then
                      if not securityKickOrErrorLog:find("rejoin", 1, true) then
                        if securityKickOrErrorLog:find("error code: 267", 1, true) then
                          if not securityKickOrErrorLog:find("security kick", 1, true) then
                            if not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                              if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                                return
                              end
                            end
                          end
                        elseif not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                          if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                            return
                          end
                        end
                      end
                    elseif securityKickOrErrorLog:find("error code: 267", 1, true) then
                      if not securityKickOrErrorLog:find("security kick", 1, true) then
                        if not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                          if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                            return
                          end
                        end
                      end
                    elseif not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                      if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                        return
                      end
                    end
                  end
                elseif securityKickOrErrorLog:find("security kick", 1, true) then
                  if not securityKickOrErrorLog:find("rejoin", 1, true) then
                    if securityKickOrErrorLog:find("error code: 267", 1, true) then
                      if not securityKickOrErrorLog:find("security kick", 1, true) then
                        if not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                          if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                            return
                          end
                        end
                      end
                    elseif not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                      if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                        return
                      end
                    end
                  end
                elseif securityKickOrErrorLog:find("error code: 267", 1, true) then
                  if not securityKickOrErrorLog:find("security kick", 1, true) then
                    if not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                      if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                        return
                      end
                    end
                  end
                elseif not securityKickOrErrorLog:find("you have been kicked", 1, true) then
                  if not securityKickOrErrorLog:find("teleport failed", 1, true) then
                    return
                  end
                end
              end

              flag4 = true
              UnifiedReconnect("Security kick or error log: " .. securityKickOrErrorLog)
              return
            end
          end)

          local now3 = os.time()
          local tbl6 = {}

          local function reportOnce(arg)
            local nowClock = os.clock()
            if nowClock < (tbl6[arg] or 0) then
              return
            end
            tbl6[arg] = nowClock + (tonumber(Config.TaskFailureRetrySeconds) or 3)
            warn(arg)
          end

          Report = reportOnce

          Notify = function(arg)
            require(game.ReplicatedStorage:WaitForChild("Notification")).new(arg):Display()
          end

          local function formatNumberWithCommas(arg)
            local num = tonumber(arg)
            if num then
              local v14, v15, v16 = string.match(tostring(math.floor(num)), "^([^%d]*%d)(%d*)(.-)$")
              return v14 .. (v15:reverse():gsub("(%d%d%d)", "%1,"):reverse() .. v16)
            end

            if arg then
              return tostring(arg)
            end
            return tostring(0)
          end

          local function createDashboardUI(arg)
            arg = arg or {}
            local startTime = arg.StartTime or os.time()
            local oldSessionTime = arg.OldSessionTime or 0
            local localPlayer3 = game:GetService("Players").LocalPlayer
            local playerGui = (type(gethui) == "function" and gethui()) or (pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui")) or localPlayer3:WaitForChild("PlayerGui")
            local TweenService = game:GetService("TweenService")
            local UserInputService = game:GetService("UserInputService")
            local Lighting_ = game:GetService("Lighting")
            local Workspace = game:GetService("Workspace")
            local currentCamera = Workspace.CurrentCamera or Workspace:FindFirstChildOfClass("Camera")
            local flag5 = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
            local HUD_ICONS = {Target = "rbxassetid://10734977012", Shield = "rbxassetid://10734951847", Cpu = "rbxassetid://10709813383", Crown = "rbxassetid://10709818626", Coins = "rbxassetid://10709811110", Gem = "rbxassetid://10723396000", Swords = "rbxassetid://10734975692", ChevronDown = "rbxassetid://10709790948", Minus = "rbxassetid://10734896206"}
            local HUD_THEME = {IslandBg = Color3.fromRGB(10, 13, 20), DashboardBg = Color3.fromRGB(10, 13, 20), DeckBg = Color3.fromRGB(18, 23, 35), CardGlow = Color3.fromRGB(26, 34, 52), BorderGlass = Color3.fromRGB(48, 62, 88), ChampagneGold = Color3.fromRGB(255, 215, 64), GoldDark = Color3.fromRGB(218, 155, 0), EmeraldMint = Color3.fromRGB(52, 211, 153), AmberGold = Color3.fromRGB(251, 191, 36), VividPurple = Color3.fromRGB(168, 85, 247), CrystalCyan = Color3.fromRGB(56, 189, 248), TextPure = Color3.new(1, 1, 1), TextSub = Color3.fromRGB(226, 232, 240), TextDim = Color3.fromRGB(148, 163, 184), ErrorRed = Color3.fromRGB(244, 63, 94), FontTitle = Enum.Font.FredokaOne, FontBody = Enum.Font.FredokaOne, FontNumbers = Enum.Font.FredokaOne, SpringExpand = TweenInfo.new(0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out), SpringCollapse = TweenInfo.new(0.44, Enum.EasingStyle.Back, Enum.EasingDirection.In), SpringBouncy = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), Quick = TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)}
            local state = {IsOpen = false, ActiveTweens = setmetatable({}, {__mode = "k"}), Labels = {}, CurrentIslandTask = "", IslandTransitionId = 0, LastIslandTransitionAt = 0}
            local hudElements = {Instances = {}}

            local function tweenUI(arg2, arg3, arg4)
              if state.ActiveTweens[arg2] then
                state.ActiveTweens[arg2]:Cancel()
              end

              local tween = TweenService:Create(arg2, arg4 or HUD_THEME.Quick, arg3)
              state.ActiveTweens[arg2] = tween
              tween:Play()
              return tween
            end

            local function cancelUITween(arg2)
              local v14 = state.ActiveTweens[arg2]

              if v14 then
                state.ActiveTweens[arg2] = nil
                v14:Cancel()
                return
              end
            end

            local function onTweenCompleted(arg2, arg3, arg4)
              local connection2

              connection2 = arg2.Completed:Connect(function(playbackState)
                connection2:Disconnect()

                if playbackState == Enum.PlaybackState.Completed then
                  if not arg3 then
                    arg4()
                    return
                  end

                  if arg3 == state.IslandTransitionId then
                    arg4()
                    return
                  end
                end
              end)
            end

            local function createUIElement(arg2, arg3)
              local instance = Instance.new(arg2)

              for k, v14 in pairs(arg3) do
                if type(k) ~= "number" then
                  instance[k] = v14
                else
                  v14.Parent = instance
                end
              end

              return instance
            end

            pcall(function()
              game:GetService("CoreGui"):FindFirstChild("Andepzai_HUD"):Destroy()
            end)

            pcall(function()
              playerGui:FindFirstChild("Andepzai_HUD"):Destroy()
            end)

            if Lighting_:FindFirstChild("AndepzaiBlur") then
              Lighting_.AndepzaiBlur:Destroy()
            end

            local ScreenGui = createUIElement("ScreenGui", {Name = "Andepzai_HUD", Parent = playerGui, DisplayOrder = 999999, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
            if genv2 and type(genv2) == "table" and genv2.Andepzai then genv2.Andepzai.HUD = ScreenGui end
            do
            local function installHuntPanel()
              local rgb, offset = Color3.fromRGB, UDim2.fromOffset
              local gold, ink, white = rgb(255,221,49),rgb(13,17,28),rgb(240,245,255)
              local function make(class, parent, props)
                props.Parent=parent
                local node=createUIElement(class,props)
                return node
              end
              local function round(node,r)
                make("UICorner",node,{CornerRadius=UDim.new(0,r)})
              end
              local function button(parent,label,size,pos,z)
                local b=make("TextButton",parent,{Size=size,Position=pos,Text=label,Font=Enum.Font.GothamBold,
                  TextSize=13,BackgroundColor3=rgb(33,41,59),TextColor3=white,ZIndex=z,AutoButtonColor=true})
                round(b,10)
                return b
              end
              local opener=button(ScreenGui,"ĐỒ +",offset(60,36),UDim2.new(1,-70,0.32,0),310)
              opener.BackgroundColor3=gold
              opener.TextColor3=ink
              local panel=make("Frame",ScreenGui,{Name="ItemHunt",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),
                Size=UDim2.new(1,-20,0.82,0),Visible=false,BackgroundColor3=ink,ZIndex=320,ClipsDescendants=true})
              round(panel,16)
              make("UISizeConstraint",panel,{MaxSize=Vector2.new(318,530)})
              make("UIStroke",panel,{Color=gold,Transparency=0.55})
              make("TextLabel",panel,{Text="KAITUN   /   TRANG BỊ",Font=Enum.Font.GothamBold,TextSize=15,TextColor3=gold,
                TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Size=UDim2.new(1,-68,0,48),Position=offset(16,0),ZIndex=321})
              local close=button(panel,"−",offset(38,36),UDim2.new(1,-46,0,6),322)
              local list=make("ScrollingFrame",panel,{Size=UDim2.new(1,-18,1,-60),Position=offset(10,50),BackgroundTransparency=1,
                BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=gold,CanvasSize=offset(0,0),
                AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=321})
              make("UIListLayout",list,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
              local paints={}
              local function row(label,get,act,note)
                local b=button(list,"",UDim2.new(1,-7,0,note and 54 or 42),offset(0,0),322)
                b.LayoutOrder=#paints+1
                local function paint()
                  local value=get()
                  local on=value==true
                  b.BackgroundColor3=on and rgb(61,53,24) or rgb(31,39,56)
                  b.TextColor3=on and gold or white
                  b.Text=label.."    ·    "..(on and "BẬT" or value==false and "TẮT" or tostring(value))..(note and ("\n"..note()) or "")
                end
                table.insert(paints,paint)
                b.Activated:Connect(function() act() paint() end)
              end
              for _,goal in ipairs(Config.HuntGoals) do
                row(goal.item,function() return Config[goal.key] end,function()
                  Config[goal.key]=not Config[goal.key]
                  goal.note=nil
                end,function()
                  local storage=ScriptStorage
                  if storage and ((storage.Backpack or {})[goal.item] or (storage.Tools or {})[goal.item]) then return "Đã có" end
                  if Config[goal.key] and (not storage or not storage.HuntInventoryReady) then return "Chờ dữ liệu túi đồ" end
                  return goal.note or ("Sea "..goal.sea.."  /  "..goal.boss)
                end)
              end
              row("Secret Quest",function() return Config.SecretQuest end,function() Config.SecretQuest=not Config.SecretQuest end,
                function() return "Sea 1  /  Mở trần cấp 3000" end)
              row("Hop theo hint",function() return Config.AutoHopSecretHint end,function()
                Config.AutoHopSecretHint=not Config.AutoHopSecretHint
              end,function() return Config.AutoHop and "Chờ sự kiện chưa làm" or "Cần bật AutoHop" end)
              row("AutoHop",function() return Config.AutoHop end,function() Config.AutoHop=not Config.AutoHop end)
              row("Mua đồ nhiệm vụ",function() return Config.SecretBuyGear end,function() Config.SecretBuyGear=not Config.SecretBuyGear end,
                function() return "Mồi câu, Slingshot, Electro" end)
              row("Tự cộng điểm",function() return Config.AutoStats end,function() Config.AutoStats=not Config.AutoStats end)
              row("Điểm mỗi lần",function() return Config.StatPointBatch end,function()
                local choices={1,5,10,25,50}
                Config.BananaStats=false
                Config.StatPointBatch=choices[((table.find(choices,Config.StatPointBatch) or 0)%#choices)+1]
              end)
              for _,stat in ipairs({"Melee","Defense","Sword","Gun","Demon Fruit"}) do
                row(stat,function() return Config.SelectStats[stat] end,function() Config.BananaStats=false Config.SelectStats[stat]=not Config.SelectStats[stat] end)
              end
              for _,name in ipairs(Progression.blades) do
                row(name,function() return Config[name] end,function() Config[name]=not Config[name] end,
                  function() return Progression.describe(ScriptStorage,LocalPlayer,name) end)
              end
              for _,name in ipairs({"CursedDualKatana","SoulGuitar"}) do
                local cdk=name=="CursedDualKatana"
                local label=cdk and "Cursed Dual Katana" or "Soul Guitar"
                row(label,function() return Config[name] end,function() Config[name]=not Config[name] end,function()
                  local storage=ScriptStorage
                  if not storage or not storage.HuntInventoryReady then return "Chờ dữ liệu túi đồ" end
                  local bag=storage.Backpack or {}
                  if bag[label] or (not cdk and bag["Skull Guitar"]) then return "Đã có" end
                  if (tonumber((storage.PlayerData or {}).Level) or 0)<Config.MaxLevel then return "Cần cấp "..Config.MaxLevel end
                  if not ((storage.MeleesOwned or {}).Godhuman or bag.Godhuman or (storage.Tools or {}).Godhuman or (tonumber((storage.Melees or {}).Godhuman) or 0)>0) then return "Cần Godhuman" end
                  if cdk and not Progression.ready(storage,LocalPlayer) then return "Yama và Tushita cần 350 mastery" end
                  if not cdk then return ("Ectoplasm %d/250 • Bones %d/500"):format(tonumber((bag.Ectoplasm or {}).Count) or 0,tonumber((bag.Bones or {}).Count) or 0) end
                  return "Sea 3 • Thử thách CDK"
                end)
              end
              row("Săn đủ 8 mục",Progression.allItems,Progression.toggleItems,
                function() return "Đồ rơi, 3 boss, 2 kiếm, CDK, Guitar" end)
              row("Lộ trình võ",function() return "Sea "..tostring(SeaIndex or "?") end,
                function() if SetTask then SetTask("SideTask",Progression.styleNote(ScriptStorage,MeleePrices,SeaIndex)) end end,
                function() return Progression.styleNote(ScriptStorage,MeleePrices,SeaIndex) end)
              row("Cộng điểm Banana",function() return Config.BananaStats end,function() Config.BananaStats=not Config.BananaStats end,
                function() return Config.BananaStats and "Melee, Defense, Sword" or "Theo chỉ số và số điểm đã chọn" end)
              local function paintAll() for _,paint in ipairs(paints) do paint() end end
              opener.Activated:Connect(function()
                paintAll()
                opener.Visible=false
                panel.Visible=true
                panel.Position=UDim2.new(1,330,0.5,0)
                tweenUI(panel,{Position=UDim2.new(1,-10,0.5,0)},HUD_THEME.Quick)
              end)
              close.Activated:Connect(function() panel.Visible=false opener.Visible=true end)
              task.spawn(function()
                while panel.Parent and ScreenGui.Parent do
                  if panel.Visible then paintAll() end
                  task.wait(1)
                end
              end)
            end
            local installed, installError=pcall(installHuntPanel)
            if not installed then warn("[Kaitun] ItemHunt UI",installError) end
            end

            local BlurEffect = createUIElement("BlurEffect", {Name = "AndepzaiBlur", Parent = Lighting_, Size = 0})
            local n4, n5

            if flag5 then
              n4 = 280
              n5 = 35
            else
              n4 = 310
              n5 = 38
            end

            local udim2 = UDim2.fromOffset(n4, n5)
            local tbl9 = {Name = "DynamicIsland", Parent = ScreenGui, AnchorPoint = Vector2.new(0.5, 0)}
            local n6 = (flag5 and 10) or 14
            tbl9.Position = UDim2.new(0.5, 0, 0, n6)
            tbl9.Size = udim2
            tbl9.BackgroundColor3 = HUD_THEME.IslandBg
            tbl9.BackgroundTransparency = 0.12
            tbl9.Text = ""
            tbl9.AutoButtonColor = false
            tbl9.ClipsDescendants = false
            tbl9.ZIndex = 80
            tbl9[1] = createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)})
            local TextButton = createUIElement("TextButton", tbl9)
            local andepzaiIcon = nil
            pcall(function()
              andepzaiIcon = installAndepzaiIcon()
            end)
            if andepzaiIcon then
              createUIElement("ImageLabel", {
                Parent = TextButton,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0, 16, 0.5, 0),
                Size = UDim2.fromOffset(20, 20),
                BackgroundTransparency = 1,
                Image = andepzaiIcon,
                ZIndex = 82,
              })
            end
            local tbl10 = {Parent = createUIElement("UIStroke", {Parent = TextButton, Color = Color3.new(1, 1, 1), Thickness = 1.4, Transparency = 0.22}), Rotation = 45}
            local tbl11 = {}
            local v14 = ColorSequenceKeypoint.new(0, HUD_THEME.ChampagneGold)
            local v15 = ColorSequenceKeypoint.new(0.5, HUD_THEME.CrystalCyan)
            local borderGlass = HUD_THEME.BorderGlass
            tbl11[1] = v14
            tbl11[2] = v15
            tbl11[3] = ColorSequenceKeypoint.new(1, borderGlass)
            tbl10.Color = ColorSequence.new(tbl11)
            local UIGradient = createUIElement("UIGradient", tbl10)
            local Frame = createUIElement("Frame", {Parent = TextButton, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(0, 9, 0, 9), BackgroundColor3 = HUD_THEME.EmeraldMint, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 79, (createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)}))})
            local Frame2 = createUIElement("Frame", {Parent = TextButton, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(0, 9, 0, 9), BackgroundColor3 = HUD_THEME.EmeraldMint, BorderSizePixel = 0, ZIndex = 81, (createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)}))})
            local tbl12 = {Parent = TextButton, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 31, 0.5, 0), Size = UDim2.new(0, 78, 0, 22), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "KAITUN", TextColor3 = HUD_THEME.ChampagneGold}
            local textSize = (flag5 and 12) or 13
            tbl12.TextSize = textSize
            tbl12.TextXAlignment = Enum.TextXAlignment.Left
            tbl12.ZIndex = 81
            createUIElement("TextLabel", tbl12)
            local tbl13 = {Name = "CompactTaskLabel", Parent = createUIElement("Frame", {Parent = TextButton, Position = UDim2.new(0, 96, 0, 0), Size = UDim2.new(1, -124, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 81}), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Font = HUD_THEME.FontBody, Text = "LevelFarm • Active", TextColor3 = HUD_THEME.TextPure}
            local textSize2 = (flag5 and 11.5) or 12.5
            tbl13.TextSize = textSize2
            tbl13.TextTruncate = Enum.TextTruncate.AtEnd
            tbl13.TextXAlignment = Enum.TextXAlignment.Left
            tbl13.ZIndex = 82
            local TextLabel = createUIElement("TextLabel", tbl13)
            local ImageLabel = createUIElement("ImageLabel", {Parent = TextButton, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 14, 0, 14), BackgroundTransparency = 1, Image = HUD_ICONS.ChevronDown, ImageColor3 = HUD_THEME.ChampagneGold, Rotation = 0, ZIndex = 82})

            local function playPillPulse(backgroundColor3)
              Frame.BackgroundColor3 = backgroundColor3 or Frame2.BackgroundColor3
              Frame.Size = UDim2.new(0, 9, 0, 9)
              Frame.BackgroundTransparency = 0.35
              tweenUI(Frame, {Size = UDim2.new(0, 26, 0, 26), BackgroundTransparency = 1}, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
            end

            local function rotatePillGradient()
              UIGradient.Rotation = 45
              tweenUI(UIGradient, {Rotation = 225}, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out))
            end

            local function setIslandTask(arg2, backgroundColor3)
              local currentIslandTask = tostring(arg2 or "Active")

              if state.CurrentIslandTask ~= currentIslandTask then
                state.CurrentIslandTask = currentIslandTask
                state.IslandTransitionId = state.IslandTransitionId + 1
                local islandTransitionId = state.IslandTransitionId
                local now4 = os.clock()
                local flag6 = (state.LastIslandTransitionAt > 0) and ((now4 - state.LastIslandTransitionAt) < 0.65)
                state.LastIslandTransitionAt = now4

                if flag6 then
                  cancelUITween(TextLabel)
                  cancelUITween(TextButton)
                  cancelUITween(Frame2)
                  cancelUITween(Frame)
                  cancelUITween(UIGradient)
                  TextLabel.Text = currentIslandTask
                  TextLabel.Position = UDim2.new(0, 0, 0.5, 0)
                  TextLabel.TextTransparency = 0
                  TextButton.Size = udim2
                  Frame2.Size = UDim2.new(0, 9, 0, 9)
                  backgroundColor3 = backgroundColor3 or HUD_THEME.EmeraldMint
                  Frame2.BackgroundColor3 = backgroundColor3
                  Frame.Size = UDim2.new(0, 9, 0, 9)
                  Frame.BackgroundTransparency = 1
                  return
                end

                local function fn28()
                  TextLabel.Text = currentIslandTask
                  TextLabel.Position = UDim2.new(0, 0, 0.5, 18)
                  tweenUI(TextLabel, {Position = UDim2.new(0, 0, 0.5, 0), TextTransparency = 0}, HUD_THEME.SpringBouncy)
                end

                onTweenCompleted(tweenUI(TextLabel, {Position = UDim2.new(0, 0, 0.5, -18), TextTransparency = 1}, HUD_THEME.Quick), islandTransitionId, fn28)

                local function fn29()
                  onTweenCompleted(tweenUI(TextButton, {Size = UDim2.fromOffset(n4 - 6, n5 + 3)}, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)), islandTransitionId, function()
                    tweenUI(TextButton, {Size = udim2}, HUD_THEME.SpringBouncy)
                  end)
                end

                onTweenCompleted(tweenUI(TextButton, {Size = UDim2.fromOffset(n4 + 24, n5 - 4)}, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)), islandTransitionId, fn29)
                playPillPulse(backgroundColor3)
                rotatePillGradient()

                if backgroundColor3 then
                  local function fn30()
                    tweenUI(Frame2, {Size = UDim2.new(0, 9, 0, 9)}, HUD_THEME.SpringBouncy)
                  end

                  onTweenCompleted(tweenUI(Frame2, {BackgroundColor3 = backgroundColor3, Size = UDim2.new(0, 12, 0, 12)}, HUD_THEME.Quick), islandTransitionId, fn30)
                  return
                end

                return
              end
            end

            local n7 = (flag5 and 28) or 33
            local udim22 = UDim2.new(0.5, 0, 0, n7)
            local udim23 = UDim2.new(0.5, 0, 0.5, 0)
            local Frame3 = createUIElement("Frame", {Name = "Dashboard", Parent = ScreenGui, AnchorPoint = Vector2.new(0.5, 0.5), Position = udim23, Size = UDim2.new(0, 600, 0, 440), BackgroundColor3 = HUD_THEME.DashboardBg, BackgroundTransparency = 0.18, ClipsDescendants = true, Visible = true, ZIndex = 50})
            local UIScale = createUIElement("UIScale", {Parent = Frame3, Scale = 1})

            local function updateDashboardScale()
              local viewportSize

              if currentCamera then
                viewportSize = currentCamera.ViewportSize or Vector2.new(1280, 720)
              else
                viewportSize = Vector2.new(1280, 720)
              end

              local scale

              if flag5 then
                scale = math.clamp(math.min(viewportSize.X / 680, viewportSize.Y / 490), 0.6, 0.82) or 1
              elseif viewportSize.X < 750 then
                scale = math.clamp(math.min(viewportSize.X / 680, viewportSize.Y / 490), 0.6, 0.82)

                if not scale then
                  scale = 1
                  UIScale.Scale = scale
                  return
                end
              elseif viewportSize.Y < 500 then
                scale = math.clamp(math.min(viewportSize.X / 680, viewportSize.Y / 490), 0.6, 0.82)

                if not scale then
                  scale = 1
                  UIScale.Scale = scale
                  return
                end
              else
                scale = 1
                UIScale.Scale = scale
                return
              end

              UIScale.Scale = scale
            end

            if currentCamera then
              currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateDashboardScale)
              updateDashboardScale()
            end

            local UICorner = createUIElement("UICorner", {Parent = Frame3, CornerRadius = UDim.new(0, 24)})
            local tbl14 = {Parent = Frame3, Color = Color3.new(1, 1, 1), Thickness = 1.4, Transparency = 0.22}
            local tbl15 = {}
            local tbl16 = {}
            local v16 = ColorSequenceKeypoint.new(0, HUD_THEME.ChampagneGold)
            local v17 = ColorSequenceKeypoint.new(0.5, HUD_THEME.CrystalCyan)
            local borderGlass2 = HUD_THEME.BorderGlass
            tbl16[1] = v16
            tbl16[2] = v17
            tbl16[3] = ColorSequenceKeypoint.new(1, borderGlass2)
            tbl15.Color = ColorSequence.new(tbl16)
            tbl15.Rotation = 45
            tbl14[1] = createUIElement("UIGradient", tbl15)
            createUIElement("UIStroke", tbl14)
            local tbl17 = {Parent = Frame3, Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0, ZIndex = 50}
            local UICorner2 = createUIElement("UICorner", {CornerRadius = UDim.new(0, 24)})
            local tbl18 = {}
            local tbl19 = {}
            local v18 = ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1))
            local v19 = ColorSequenceKeypoint.new(0.25, Color3.fromRGB(190, 225, 255))
            tbl19[1] = v18
            tbl19[2] = v19
            tbl19[3] = ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 13, 20))
            tbl18.Color = ColorSequence.new(tbl19)
            local tbl20 = {}
            local v20 = NumberSequenceKeypoint.new(0, 0.78)
            local v22 = NumberSequenceKeypoint.new(0.35, 0.92)
            tbl20[1] = v20
            tbl20[2] = v22
            tbl20[3] = NumberSequenceKeypoint.new(1, 1)
            tbl18.Transparency = NumberSequence.new(tbl20)
            tbl18.Rotation = 65
            local UIGradient2 = createUIElement("UIGradient", tbl18)
            tbl17[1] = UICorner2
            tbl17[2] = UIGradient2
            local Frame4 = createUIElement("Frame", tbl17)
            local tbl21 = {Parent = Frame3, Position = UDim2.new(0, 1, 0, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50}
            local UICorner3 = createUIElement("UICorner", {CornerRadius = UDim.new(0, 23)})
            local tbl22 = {Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.78}
            local tbl23 = {}
            local tbl24 = {}
            local v23 = ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1))
            local v24 = ColorSequenceKeypoint.new(0.4, Color3.fromRGB(150, 200, 255))
            tbl24[1] = v23
            tbl24[2] = v24
            tbl24[3] = ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 30, 45))
            tbl23.Color = ColorSequence.new(tbl24)
            tbl23.Rotation = 90
            tbl22[1] = createUIElement("UIGradient", tbl23)
            local UIStroke = createUIElement("UIStroke", tbl22)
            tbl21[1] = UICorner3
            tbl21[2] = UIStroke
            local Frame5 = createUIElement("Frame", tbl21)
            local tbl25 = {Parent = Frame3, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = HUD_THEME.DeckBg, BackgroundTransparency = 0.5, ZIndex = 52}
            local UICorner4 = createUIElement("UICorner", {CornerRadius = UDim.new(0, 24)})
            local deckBg = HUD_THEME.DeckBg
            local UIGradient3 = createUIElement("UIGradient", {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HUD_THEME.CardGlow), ColorSequenceKeypoint.new(1, deckBg)}), Rotation = 90})
            tbl25[1] = UICorner4
            tbl25[2] = UIGradient3
            local Frame6 = createUIElement("Frame", tbl25)
            createUIElement("TextLabel", {Parent = Frame6, Position = UDim2.new(0, 18, 0, 0), Size = UDim2.new(0, 190, 1, 0), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "ANDEPZAI HUB", TextColor3 = HUD_THEME.ChampagneGold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
            local tbl26 = {Parent = Frame6, Position = UDim2.new(0, 195, 0.5, -11), Size = UDim2.new(0, 80, 0, 22), BackgroundColor3 = Color3.fromRGB(16, 38, 28), BackgroundTransparency = 0.3, ZIndex = 53}
            local UICorner5 = createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)})
            local UIStroke2 = createUIElement("UIStroke", {Color = HUD_THEME.EmeraldMint, Thickness = 1, Transparency = 0.4})
            local Frame7 = createUIElement("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.new(0, 6, 0, 6), BackgroundColor3 = HUD_THEME.EmeraldMint, BorderSizePixel = 0, ZIndex = 54, (createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)}))})
            local TextLabel2 = createUIElement("TextLabel", {Position = UDim2.new(0, 20, 0, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "ACTIVE", TextColor3 = HUD_THEME.EmeraldMint, TextSize = 10.5, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 54})
            tbl26[1] = UICorner5
            tbl26[2] = UIStroke2
            tbl26[3] = Frame7
            tbl26[4] = TextLabel2
            createUIElement("Frame", tbl26)
            local tbl27 = {Parent = Frame6, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 28, 0, 28), BackgroundColor3 = HUD_THEME.DeckBg, BackgroundTransparency = 0.3, Text = "", AutoButtonColor = false, ZIndex = 54}
            local UICorner6 = createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)})
            local UIStroke3 = createUIElement("UIStroke", {Color = HUD_THEME.BorderGlass, Thickness = 1, Transparency = 0.4})
            local ImageLabel2 = createUIElement("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 13, 0, 13), BackgroundTransparency = 1, Image = HUD_ICONS.Minus, ImageColor3 = HUD_THEME.TextPure, ZIndex = 55})
            tbl27[1] = UICorner6
            tbl27[2] = UIStroke3
            tbl27[3] = ImageLabel2
            local TextButton2 = createUIElement("TextButton", tbl27)

            TextButton2.MouseEnter:Connect(function()
              tweenUI(TextButton2, {BackgroundColor3 = HUD_THEME.GoldDark}, HUD_THEME.Quick)
            end)

            TextButton2.MouseLeave:Connect(function()
              tweenUI(TextButton2, {BackgroundColor3 = HUD_THEME.DeckBg}, HUD_THEME.Quick)
            end)

            local flag6 = false
            local v25 = nil
            local v26 = nil
            local v27 = nil

            Frame6.InputBegan:Connect(function(input)
              if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                if input.UserInputType ~= Enum.UserInputType.Touch then
                  return
                end
              end

              local position = input.Position
              local position2 = Frame3.Position
              flag6 = true
              v26 = position
              v27 = position2

              input.Changed:Connect(function()
                if input.UserInputState ~= Enum.UserInputState.End then
                  return
                end
                flag6 = false
              end)
            end)

            local inputChanged = Frame6.InputChanged
            local connect = inputChanged.Connect

            local function onDragInput(arg2)
              if arg2.UserInputType ~= Enum.UserInputType.MouseMovement then
                if arg2.UserInputType ~= Enum.UserInputType.Touch then
                  return
                end
                v25 = arg2
                return
              end

              v25 = arg2
            end

            connect(inputChanged, onDragInput)

            UserInputService.InputChanged:Connect(function(input)
              if input == v25 then
                if flag6 then
                  if state.IsOpen then
                    local n9 = input.Position - v26
                    Frame3.Position = UDim2.new(v27.X.Scale, v27.X.Offset + n9.X, v27.Y.Scale, v27.Y.Offset + n9.Y)
                    return
                  end
                end
              end
            end)

            local function createDashboardCard(arg2, arg3, arg4, arg5)
              local tbl28 = {Parent = arg2, Position = arg3, Size = arg4, BackgroundColor3 = HUD_THEME.DeckBg, BackgroundTransparency = 0.45, ZIndex = 52}
              local UICorner7 = createUIElement("UICorner", {CornerRadius = UDim.new(0, 12)})
              local tbl29 = {Name = "Stroke", Color = Color3.new(1, 1, 1), Thickness = 1.1, Transparency = 0.4}
              local tbl30 = {}
              local tbl31 = {}
              local v28 = ColorSequenceKeypoint.new(0, arg5)
              local borderGlass3 = HUD_THEME.BorderGlass
              tbl31[1] = v28
              tbl31[2] = ColorSequenceKeypoint.new(1, borderGlass3)
              tbl30.Color = ColorSequence.new(tbl31)
              tbl30.Rotation = 45
              tbl29[1] = createUIElement("UIGradient", tbl30)
              local UIStroke4 = createUIElement("UIStroke", tbl29)
              local deckBg2 = HUD_THEME.DeckBg
              local tbl32 = {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, HUD_THEME.CardGlow), ColorSequenceKeypoint.new(1, deckBg2)}), Rotation = 90}
              tbl28[1] = UICorner7
              tbl28[2] = UIStroke4
              tbl28[3] = createUIElement("UIGradient", tbl32)
              return createUIElement("Frame", tbl28)
            end

            local v28 = createDashboardCard(Frame3, UDim2.new(0, 14, 0, 52), UDim2.new(1, -28, 0, 36), HUD_THEME.BorderGlass)
            local tbl28 = {Parent = v28, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(0, 26, 0, 26), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. (tostring(localPlayer3.UserId) .. "&w=150&h=150"), ZIndex = 53}
            local UICorner7 = createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)})
            local UIStroke4 = createUIElement("UIStroke", {Color = HUD_THEME.ChampagneGold, Thickness = 1, Transparency = 0.5})
            tbl28[1] = UICorner7
            tbl28[2] = UIStroke4
            createUIElement("ImageLabel", tbl28)
            createUIElement("TextLabel", {Parent = v28, Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(0, 230, 1, 0), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = tostring(localPlayer3.DisplayName) .. (" (@" .. (tostring(localPlayer3.Name) .. ")")), TextColor3 = HUD_THEME.TextPure, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
            local TextLabel3 = createUIElement("TextLabel", {Parent = v28, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 270, 1, 0), BackgroundTransparency = 1, Font = HUD_THEME.FontBody, Text = "Uptime: 00:00:00", TextColor3 = HUD_THEME.ChampagneGold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 53})
            local v29 = createDashboardCard(Frame3, UDim2.new(0, 14, 0, 94), UDim2.new(0, 355, 0, 140), HUD_THEME.ChampagneGold)
            local tbl29 = {Parent = v29, Position = UDim2.new(0, 12, 0, 10), Size = UDim2.new(0, 138, 0, 20), BackgroundColor3 = Color3.fromRGB(38, 32, 16), BackgroundTransparency = 0.3, ZIndex = 53}
            local UICorner8 = createUIElement("UICorner", {CornerRadius = UDim.new(1, 0)})
            local UIStroke5 = createUIElement("UIStroke", {Color = HUD_THEME.ChampagneGold, Thickness = 1, Transparency = 0.4})
            local ImageLabel3 = createUIElement("ImageLabel", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(0, 12, 0, 12), BackgroundTransparency = 1, Image = HUD_ICONS.Target, ImageColor3 = HUD_THEME.ChampagneGold, ZIndex = 54})
            local TextLabel4 = createUIElement("TextLabel", {Position = UDim2.new(0, 24, 0, 0), Size = UDim2.new(1, -26, 1, 0), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "MISSION CONTROL", TextColor3 = HUD_THEME.ChampagneGold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 54})
            tbl29[1] = UICorner8
            tbl29[2] = UIStroke5
            tbl29[3] = ImageLabel3
            tbl29[4] = TextLabel4
            createUIElement("Frame", tbl29)
            local TextLabel5 = createUIElement("TextLabel", {Parent = v29, Position = UDim2.new(0, 12, 0, 36), Size = UDim2.new(1, -24, 0, 94), BackgroundTransparency = 1, Font = HUD_THEME.FontBody, Text = "...", TextColor3 = HUD_THEME.TextPure, TextSize = 13.5, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 53})
            local Frame8 = createUIElement("Frame", {Parent = Frame3, Position = UDim2.new(0, 377, 0, 94), Size = UDim2.new(0, 209, 0, 140), BackgroundTransparency = 1, ZIndex = 52})
            local v30 = createDashboardCard(Frame8, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 66), HUD_THEME.CrystalCyan)
            createUIElement("ImageLabel", {Parent = v30, Position = UDim2.new(0, 10, 0, 7), Size = UDim2.new(0, 13, 0, 13), BackgroundTransparency = 1, Image = HUD_ICONS.Shield, ImageColor3 = HUD_THEME.CrystalCyan, ZIndex = 53})
            createUIElement("TextLabel", {Parent = v30, Position = UDim2.new(0, 28, 0, 6), Size = UDim2.new(1, -38, 0, 14), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "AUXILIARY TASK", TextColor3 = HUD_THEME.CrystalCyan, TextSize = 10.5, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
            local TextLabel6 = createUIElement("TextLabel", {Parent = v30, Position = UDim2.new(0, 10, 0, 24), Size = UDim2.new(1, -20, 0, 36), BackgroundTransparency = 1, Font = HUD_THEME.FontBody, Text = "None", TextColor3 = HUD_THEME.TextSub, TextSize = 12.5, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 53})
            local v31 = createDashboardCard(Frame8, UDim2.new(0, 0, 0, 74), UDim2.new(1, 0, 0, 66), HUD_THEME.EmeraldMint)
            createUIElement("ImageLabel", {Parent = v31, Position = UDim2.new(0, 10, 0, 7), Size = UDim2.new(0, 13, 0, 13), BackgroundTransparency = 1, Image = HUD_ICONS.Cpu, ImageColor3 = HUD_THEME.EmeraldMint, ZIndex = 53})
            createUIElement("TextLabel", {Parent = v31, Position = UDim2.new(0, 28, 0, 6), Size = UDim2.new(1, -38, 0, 14), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "ENGINE CONTROLLER", TextColor3 = HUD_THEME.EmeraldMint, TextSize = 10.5, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
            local TextLabel7 = createUIElement("TextLabel", {Parent = v31, Position = UDim2.new(0, 10, 0, 24), Size = UDim2.new(1, -20, 0, 36), BackgroundTransparency = 1, Font = HUD_THEME.FontBody, Text = "Idle", TextColor3 = HUD_THEME.TextSub, TextSize = 12.5, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 53})
            local Frame9 = createUIElement("Frame", {Parent = Frame3, Position = UDim2.new(0, 14, 0, 242), Size = UDim2.new(1, -28, 0, 70), BackgroundTransparency = 1, ZIndex = 52})

            local function createStatCard(arg2, arg3, arg4, arg5, arg6)
              local v32 = createDashboardCard(Frame9, UDim2.new(0, arg2, 0, 0), UDim2.new(0, 180, 1, 0), arg3)
              createUIElement("ImageLabel", {Parent = v32, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(0, 13, 0, 13), BackgroundTransparency = 1, Image = arg4, ImageColor3 = arg3, ZIndex = 53})
              createUIElement("TextLabel", {Parent = v32, Position = UDim2.new(0, 28, 0, 8), Size = UDim2.new(1, -38, 0, 14), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = arg5, TextColor3 = arg3, TextSize = 10.5, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
              return createUIElement("TextLabel", {Parent = v32, Position = UDim2.new(0, 12, 0, 24), Size = UDim2.new(1, -24, 0, 36), BackgroundTransparency = 1, Font = HUD_THEME.FontNumbers, Text = arg6, TextColor3 = HUD_THEME.TextPure, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
            end

            local playerLevel = createStatCard(0, HUD_THEME.EmeraldMint, HUD_ICONS.Crown, "PLAYER LEVEL", "0")
            local beliWealth = createStatCard(196, HUD_THEME.AmberGold, HUD_ICONS.Coins, "BELI WEALTH", "$ 0")
            local fragments = createStatCard(392, HUD_THEME.VividPurple, HUD_ICONS.Gem, "FRAGMENTS", "0")
            local v32 = createDashboardCard(Frame3, UDim2.new(0, 14, 0, 320), UDim2.new(1, -28, 0, 95), HUD_THEME.VividPurple)
            createUIElement("ImageLabel", {Parent = v32, Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(0, 14, 0, 14), BackgroundTransparency = 1, Image = HUD_ICONS.Swords, ImageColor3 = HUD_THEME.VividPurple, ZIndex = 53})
            createUIElement("TextLabel", {Parent = v32, Position = UDim2.new(0, 32, 0, 8), Size = UDim2.new(1, -44, 0, 14), BackgroundTransparency = 1, Font = HUD_THEME.FontTitle, Text = "COMBAT MASTERY / ARSENAL", TextColor3 = HUD_THEME.VividPurple, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53})
            local TextLabel8 = createUIElement("TextLabel", {Parent = v32, Position = UDim2.new(0, 14, 0, 26), Size = UDim2.new(1, -28, 0, 62), BackgroundTransparency = 1, Font = HUD_THEME.FontBody, Text = "Scanning melee data...", TextColor3 = HUD_THEME.TextPure, TextSize = 16, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 53})

            for _, v33 in ipairs({v29, v30, v31, v32}) do
              v33.MouseEnter:Connect(function()
                tweenUI(v33, {BackgroundTransparency = 0.28}, HUD_THEME.Quick)
              end)

              v33.MouseLeave:Connect(function()
                tweenUI(v33, {BackgroundTransparency = 0.45}, HUD_THEME.Quick)
              end)
            end

            state.Labels.Task1 = {Lbl = TextLabel5, Card = v29}
            state.Labels.MainTextLabel = state.Labels.Task1
            state.Labels.Task2 = {Lbl = TextLabel6, Card = v30}
            state.Labels.DebugLine = {Lbl = TextLabel7, Card = v31}
            state.Labels.Currencies = {Lbl = playerLevel, Card = Frame9}
            state.Labels.Melees = {Lbl = TextLabel8, Card = v32}
            state.Labels.LiveTime = {Lbl = TextLabel3, Card = v28}
            hudElements.Instances.Task1 = TextLabel5
            hudElements.Instances.MainTextLabel = TextLabel5
            hudElements.Instances.Task2 = TextLabel6
            hudElements.Instances.DebugLine = TextLabel7
            hudElements.Instances.Currencies = playerLevel
            hudElements.Instances.Melees = TextLabel8
            hudElements.Instances.LiveTime = TextLabel3

            local function toggleDashboard(isOpen)
              state.IsOpen = isOpen

              if isOpen then
                Frame3.Visible = true
                Frame3.Position = udim22
                Frame3.Size = udim2
                Frame3.BackgroundTransparency = 0.18
                local uiCorner = Frame4.UICorner
                local uiCorner2 = Frame5.UICorner
                UICorner.CornerRadius = UDim.new(1, 0)
                uiCorner.CornerRadius = UDim.new(1, 0)
                uiCorner2.CornerRadius = UDim.new(1, 0)
                tweenUI(ImageLabel, {Rotation = 180}, HUD_THEME.SpringBouncy)
                playPillPulse(HUD_THEME.ChampagneGold)
                rotatePillGradient()
                tweenUI(Frame3, {Position = udim23, Size = UDim2.new(0, 600, 0, 440)}, HUD_THEME.SpringExpand)
                tweenUI(UICorner, {CornerRadius = UDim.new(0, 24)}, HUD_THEME.SpringExpand)
                tweenUI(Frame4.UICorner, {CornerRadius = UDim.new(0, 24)}, HUD_THEME.SpringExpand)
                tweenUI(Frame5.UICorner, {CornerRadius = UDim.new(0, 23)}, HUD_THEME.SpringExpand)
                tweenUI(BlurEffect, {Size = 24}, HUD_THEME.Quick)

                local function fn33()
                  local tbl30 = {Size = udim2}
                  tweenUI(TextButton, tbl30, HUD_THEME.SpringExpand)
                end

                onTweenCompleted(tweenUI(TextButton, {Size = UDim2.fromOffset(n4 + 18, n5 + 4)}, HUD_THEME.Quick), nil, fn33)
                return
              end

              tweenUI(ImageLabel, {Rotation = 0}, HUD_THEME.SpringBouncy)
              local v33 = tweenUI(Frame3, {Position = udim22, Size = udim2}, HUD_THEME.SpringCollapse)
              tweenUI(UICorner, {CornerRadius = UDim.new(1, 0)}, HUD_THEME.SpringCollapse)
              tweenUI(Frame4.UICorner, {CornerRadius = UDim.new(1, 0)}, HUD_THEME.SpringCollapse)
              tweenUI(Frame5.UICorner, {CornerRadius = UDim.new(1, 0)}, HUD_THEME.SpringCollapse)
              tweenUI(BlurEffect, {Size = 0}, HUD_THEME.Quick)

              local function fn33()
                if state.IsOpen then
                  return
                end
                Frame3.Visible = false

                onTweenCompleted(tweenUI(TextButton, {Size = UDim2.fromOffset(n4 + 22, n5 + 4)}, HUD_THEME.Quick), nil, function()
                  tweenUI(TextButton, {Size = udim2}, HUD_THEME.SpringExpand)
                end)

                playPillPulse(HUD_THEME.EmeraldMint)
                rotatePillGradient()
              end

              onTweenCompleted(v33, nil, fn33)
            end

            local function toggleUI(arg2)
              if arg2 == nil then
                local isOpen = state.IsOpen
                local flag7 = not isOpen

                if not isOpen then
                  arg2 = flag7
                end
              end

              toggleDashboard(arg2)
            end

            TextButton.MouseButton1Down:Connect(function()
              tweenUI(TextButton, {Size = UDim2.fromOffset(n4 - 14, n5 - 4)}, HUD_THEME.Quick)
            end)

            TextButton.MouseButton1Click:Connect(function()
              tweenUI(TextButton, {Size = udim2}, HUD_THEME.SpringBouncy)
              toggleUI()
            end)

            TextButton.MouseEnter:Connect(function()
              tweenUI(TextButton, {Size = UDim2.fromOffset(n4 + 14, n5 + 2)}, HUD_THEME.SpringBouncy)
              tweenUI(ImageLabel, {Position = UDim2.new(1, -10, 0.5, 2)}, HUD_THEME.Quick)
              rotatePillGradient()
            end)

            TextButton.MouseLeave:Connect(function()
              tweenUI(TextButton, {Size = udim2}, HUD_THEME.SpringBouncy)
              tweenUI(ImageLabel, {Position = UDim2.new(1, -10, 0.5, 0)}, HUD_THEME.Quick)
            end)

            TextButton2.MouseButton1Click:Connect(function()
              toggleUI(false)
            end)

            UserInputService.InputBegan:Connect(function(input, gameProcessed)
              if not gameProcessed then
                if input.KeyCode == Enum.KeyCode.RightControl then
                  toggleUI()
                  return
                end

                if input.KeyCode == Enum.KeyCode.Insert then
                  toggleUI()
                  return
                end
              end
            end)

            local function setLabelText(arg2, arg3)
              local v33 = hudElements.Instances[arg2]

              if v33 then
                if v33.Text ~= tostring(arg3 or "n/a") then
                  v33.Text = tostring(arg3 or "n/a")
                  return
                end
                return
              end
            end

            local function getPlayerDataValue(arg2)
              local value

              pcall(function()
                local data = localPlayer3
                local v33

                if localPlayer3 then
                  data = localPlayer3:FindFirstChild("Data")

                  if data then
                    v33 = data:FindFirstChild(arg2)
                    if v33 then
                      value = v33.Value
                      return
                    end
                  end
                elseif data then
                  v33 = data:FindFirstChild(arg2)
                  if v33 then
                    value = v33.Value
                    return
                  end
                end
              end)

              local playerData

              if value ~= nil then
                playerData = value

                if not playerData then
                  playerData = ScriptStorage

                  if playerData then
                    playerData = ScriptStorage.PlayerData
                    if playerData then
                      return ScriptStorage.PlayerData[arg2]
                    end
                  end
                end
              else
                playerData = ScriptStorage

                if playerData then
                  playerData = ScriptStorage.PlayerData
                  if playerData then
                    return ScriptStorage.PlayerData[arg2]
                  end
                end
              end

              return playerData
            end

            local n9 = 0

            local function syncRuntimeUI()
              local n11 = math.max(0, os.time() - (startTime or os.time()))
              local n12 = n11 + (oldSessionTime or 0)
              local now4 = os.time()

              if (now4 - n9) >= 10 then
                n9 = now4

                pcall(function()
                  writefile("AndepzaiHubKaitunGodMax/.tdif-" .. localPlayer3.Name, tostring(n12))
                end)
              end

              local str4 = tostring(n11) .. "s"

              if type(DispTime) == "function" then
                local ok, result = pcall(DispTime, n11, true)

                if ok then
                  str4 = result or str4
                end
              end

              local str5 = tostring(n12) .. "s"

              if type(DispTime) == "function" then
                local ok, result = pcall(DispTime, n12, true)

                if ok then
                  str5 = result or str5
                end
              end

              setLabelText("LiveTime", "Session: " .. (str4 .. (" | Total: " .. str5)))
              playerLevel.Text = formatNumberWithCommas(getPlayerDataValue("Level") or 0)
              beliWealth.Text = "$ " .. formatNumberWithCommas(getPlayerDataValue("Beli") or 0)
              fragments.Text = formatNumberWithCommas(getPlayerDataValue("Fragments") or 0)

              if (Config["Buy Haki"] and Config["Buy Haki"].Skyjump) and (not hasBoughtSkyjump) and (tonumber(getPlayerDataValue("Beli") or 0) >= 10000) then
                local buyresult = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyHaki", "Geppo")
                if (buyresult == 1) or (buyresult == 2) then hasBoughtSkyjump = true end
              end

              if (Config["Buy Haki"] and Config["Buy Haki"].Buso) and (not hasBoughtBuso) and (tonumber(getPlayerDataValue("Beli") or 0) >= 25000) then
                local buyresult = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyHaki", "Buso")
                if (buyresult == 1) or (buyresult == 2) then hasBoughtBuso = true end
              end

              if (Config["Buy Haki"] and Config["Buy Haki"].Soru) and (not hasBoughtSoru) and (tonumber(getPlayerDataValue("Beli") or 0) >= 100000) then
                local buyresult = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("BuyHaki", "Soru")
                if (buyresult == 1) or (buyresult == 2) then hasBoughtSoru = true end
              end

              if (Config["Buy Haki"] and Config["Buy Haki"].Observation) and (not hasBoughtObservation) and (tonumber(getPlayerDataValue("Beli") or 0) >= 750000) then
                local buyresult = game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("KenTalk", "Buy")
                if (buyresult == 1) or (buyresult == 2) then hasBoughtObservation = true end
              end

              if ScriptStorage then
                local task_ = ScriptStorage.Task or {}
                local str6 = tostring(task_.MainTask or "Idle")

                if task_.QuestDebug then
                  if task_.QuestDebug ~= "" then
                    str6 ..= "\n<font color=\"#7DD3FC\">" .. (tostring(task_.QuestDebug) .. "</font>")
                  end
                end

                setLabelText("Task1", str6)
                setLabelText("Task2", tostring(task_.SideTask or "None"))
                local str7 = tostring(task_.MainTask or "Active")
                local str8 = str7:lower()
                local emeraldMint = HUD_THEME.EmeraldMint

                if str8:find("error") then
                  emeraldMint = HUD_THEME.ErrorRed
                elseif str8:find("loi") then
                  emeraldMint = HUD_THEME.ErrorRed
                elseif str8:find("fail") then
                  emeraldMint = HUD_THEME.ErrorRed
                elseif str8:find("danger") then
                  emeraldMint = HUD_THEME.ErrorRed
                elseif str8:find("die") then
                  emeraldMint = HUD_THEME.ErrorRed
                elseif str8:find("raid") then
                  emeraldMint = HUD_THEME.VividPurple
                elseif str8:find("boss") then
                  emeraldMint = HUD_THEME.VividPurple
                elseif str8:find("mirage") then
                  emeraldMint = HUD_THEME.VividPurple
                elseif str8:find("kitsune") then
                  emeraldMint = HUD_THEME.VividPurple
                elseif str8:find("v4") then
                  emeraldMint = HUD_THEME.VividPurple
                elseif str8:find("hop") then
                  emeraldMint = HUD_THEME.AmberGold
                elseif str8:find("wait") then
                  emeraldMint = HUD_THEME.AmberGold
                elseif str8:find("server") then
                  emeraldMint = HUD_THEME.AmberGold
                elseif str8:find("loading") then
                  emeraldMint = HUD_THEME.AmberGold
                end

                setIslandTask(str7, emeraldMint)
                local stroke = v29:FindFirstChild("Stroke")

                if stroke then
                  local errorRed

                  if str8:find("error") then
                    errorRed = HUD_THEME.ErrorRed

                    if not errorRed then
                      if str8:find("waiting") then
                        errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                      elseif str8:find("loading") then
                        errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                      else
                        errorRed = Color3.new(1, 1, 1)
                      end
                    end
                  elseif str8:find("loi") then
                    errorRed = HUD_THEME.ErrorRed

                    if not errorRed then
                      if str8:find("waiting") then
                        errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                      elseif str8:find("loading") then
                        errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                      else
                        errorRed = Color3.new(1, 1, 1)
                      end
                    end
                  elseif str8:find("fail") then
                    errorRed = HUD_THEME.ErrorRed

                    if not errorRed then
                      if str8:find("waiting") then
                        errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                      elseif str8:find("loading") then
                        errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                      else
                        errorRed = Color3.new(1, 1, 1)
                      end
                    end
                  elseif str8:find("waiting") then
                    errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                  elseif str8:find("loading") then
                    errorRed = HUD_THEME.AmberGold or Color3.new(1, 1, 1)
                  else
                    errorRed = Color3.new(1, 1, 1)
                  end

                  stroke.Color = errorRed
                end

                local v33 = nil

                pcall(function()
                  if type(RefreshMelees) ~= "function" then
                    return
                  end
                  v33 = RefreshMelees(true)
                end)

                if v33 then
                  if v33 ~= "" then
                    setLabelText("Melees", tostring(v33))
                  end
                end

                return
              end
            end

            local function setText(arg2, arg3)
              local v33, v34, labels, str4, match, str5, emeraldMint, stroke, v35, errorRed
              v33 = arg2
              v34 = arg3

              if not state.Labels[v33] then
                labels = state.Labels

                if v33 == "MainTextLabel" then
                  str4 = "Task1"
                else
                  str4 = v33
                end

                if not labels[str4] then
                  return
                end
              end

              if v34 and ((v34 ~= "") and (v34 ~= "n/a")) then
                setLabelText(v33, v34)

                if v33 ~= "Task1" then
                  if v33 ~= "MainTextLabel" then
                    return
                  end
                end

                match = tostring(v34):gsub("<[^>]+>", ""):match("^[^\n]+")

                if not match then
                  match = tostring(v34)
                end

                str5 = tostring(v34):lower()
                emeraldMint = HUD_THEME.EmeraldMint

                if str5:find("error") or (str5:find("loi") or (str5:find("fail") or (str5:find("danger") or str5:find("die")))) then
                  emeraldMint = HUD_THEME.ErrorRed
                elseif str5:find("raid") or (str5:find("boss") or (str5:find("mirage") or (str5:find("kitsune") or str5:find("v4")))) then
                  emeraldMint = HUD_THEME.VividPurple
                elseif str5:find("hop") or (str5:find("wait") or (str5:find("server") or str5:find("loading"))) then
                  emeraldMint = HUD_THEME.AmberGold
                end

                setIslandTask(match, emeraldMint)
                stroke = v29:FindFirstChild("Stroke")

                if stroke then
                  if str5:find("error") or (str5:find("loi") or str5:find("fail")) then
                    v35 = HUD_THEME

                    if v35 then
                      errorRed = v35.ErrorRed
                      if errorRed then
                        stroke.Color = errorRed
                        return
                      end
                    end
                  end

                  if str5:find("waiting") or str5:find("loading") then
                    errorRed = HUD_THEME.AmberGold
                    if errorRed then
                      stroke.Color = errorRed
                      return
                    end
                  end

                  errorRed = Color3.new(1, 1, 1)
                  stroke.Color = errorRed
                end
              else
                syncRuntimeUI()
              end

              return
            end

            toggleDashboard(true)
            hudElements.SetText = setText
            hudElements.SyncRuntimeUI = syncRuntimeUI
            hudElements.ToggleUI = toggleUI
            hudElements.ToggleInterface = toggleUI
            hudElements.BlurManager = {}
            hudElements.State = state
            hudElements.GUI = ScreenGui
            return hudElements
          end

          local function startKaitunBot()
            local CurrentTask
            local lastIdleTick, runtimeUI, fn22, ItemReplicationService, fn23, submergedWaitTick, canUseBypass, checkBypassCond, getBypassSpawn, v15
            local cframe, n4, cframe2, questAllowMap, questNameOverrides, normQuestName, matchQuestTitle, stripQuestSpaces, resetCurrentQuest, QuestController
            local safeInstanceCFrame, questTargetMatches, stopTween, ensureCombatHaki

            do
              _G.Stop = false

              if not isfolder("AndepzaiHubKaitunGodMax") then
                makefolder("AndepzaiHubKaitunGodMax")
              end

              now3 = os.time()
              lastIdleTick = os.time()
              submergedWaitTick = os.clock()
              local n5

              if isfile("AndepzaiHubKaitunGodMax" .. ("/.tdif-" .. game.Players.LocalPlayer.Name)) then
                n5 = tonumber(readfile("AndepzaiHubKaitunGodMax" .. ("/.tdif-" .. game.Players.LocalPlayer.Name))) or 0
              else
                n5 = 0
              end

              OldSessionTime = n5
              runtimeUI = createDashboardUI({StartTime = now3, OldSessionTime = OldSessionTime})
              while not game.Players.LocalPlayer.Character do
                task.wait(0.1)
              end

              StartTick = tick()
              ScriptStorage = {IsInitalized = false, PlayerData = {}, Melees = {}, MeleesOwned = {}, TargetMelee = nil, MeleesLiveScanDone = false, CurrentMeleeData = {}, Enemies = {}, Tools = {}, Backpack = {}, IgnoreStoreFruits = {}, Connections = {LocalPlayer = {}}, Task = {}, Tracebacks = {}, TaskController = {}, TracebackUpdater = {}, Interface = runtimeUI, NPCs = {}, Map = {}}
              Players = game.Players
              LocalPlayer = Players.LocalPlayer
              do
                local deadline = os.clock() + 30
                repeat
                  Character = LocalPlayer.Character
                  Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
                  HumanoidRootPart = Character and Character:FindFirstChild("HumanoidRootPart")
                  if Humanoid and Humanoid.Health > 0 and HumanoidRootPart then break end
                  if os.clock() >= deadline then error("Không tải được nhân vật sau 30 giây") end
                  task.wait(0.15)
                until false
              end
              PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
              Lighting = game:GetService("Lighting")
              Services = {}

              setmetatable(Services, {__index = function(arg, arg2)
                return game:GetService(arg2)
              end})

              if Config.FpsBoost then
                if not _G.FPSB then
                  _G.FPSB = true

                  local obj = setmetatable({}, {__index = function(arg, arg2)
                    local ok, result = pcall(game.GetService, game, arg2)
                    if ok then
                      rawset(arg, arg2, result)
                      return result
                    end
                  end})

                  obj.RunService:Set3dRenderingEnabled(not _G.NR)
                  obj.Lighting.GlobalShadows = false
                  obj.Lighting.FogEnd = 9000000000
                  obj.Lighting.FogStart = 9000000000
                  obj.Lighting.Brightness = 1
                  obj.Lighting.ClockTime = 14
                  obj.Lighting.EnvironmentDiffuseScale = 0
                  obj.Lighting.EnvironmentSpecularScale = 0

                  pcall(function()
                    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
                  end)

                  pcall(function()
                    sethiddenproperty(obj.Lighting, "Technology", 2)
                  end)

                  pcall(function()
                    local terrain = workspace.Terrain
                    terrain.WaterWaveSize = 0
                    terrain.WaterWaveSpeed = 0
                    terrain.WaterReflectance = 0
                    terrain.WaterTransparency = 0
                    terrain.Decoration = false
                  end)

                  for _, descendant in ipairs(obj.Lighting:GetDescendants()) do
                    pcall(function()
                      if descendant:IsA("Sky") then
                        descendant.SkyboxBk = ""
                        descendant.SkyboxDn = ""
                        descendant.SkyboxFt = ""
                        descendant.SkyboxLf = ""
                        descendant.SkyboxRt = ""
                        descendant.SkyboxUp = ""
                        descendant.StarCount = 0
                        descendant.MoonSize = 0
                        descendant.SunAngularSize = 0
                        return
                      end

                      if descendant:IsA("Atmosphere") then
                        descendant.Density = 0
                        descendant.Glare = 0
                        descendant.Haze = 0
                        return
                      end

                      if descendant:IsA("Clouds") then
                        descendant.Enabled = false
                        return
                      end

                      if descendant:IsA("PostEffect") then
                        descendant.Enabled = false
                        return
                      end
                    end)
                  end

                  local function isCharacterOrHumanoidAncestor(arg)
                    local model = arg:FindFirstAncestorWhichIsA("Model")

                    if model then
                      local humanoid = model:FindFirstChildOfClass("Humanoid")
                      if humanoid then
                        return humanoid
                      end
                      local flag6 = model.Name == "Characters"
                      if flag6 then
                        return flag6
                      end
                      local flag7 = model.Name == "Enemies"
                      if flag7 then
                        return flag7
                      end
                      return model.Name == "NPCs"
                    end

                    return model
                  end

                  local function isDescendantOfAnyPlayer(arg)
                    local players, v16 = obj.Players:GetPlayers()

                    for _, v17 in next, players, v16 do
                      if v17.Character then
                        if arg:IsDescendantOf(v17.Character) then
                          return true
                        end
                      end
                    end

                    return false
                  end

                  local function optimizeWorkspaceInstance(arg)
                    if arg then
                      if arg.Parent then
                        pcall(function()
                          if not arg:IsA("Humanoid") then
                            if not arg:IsA("ProximityPrompt") then
                              if not arg:IsA("ClickDetector") then
                                if not arg:IsA("Camera") then
                                  if not arg:IsA("SpawnLocation") then
                                    if not arg:IsA("Tool") then
                                      if not arg:IsA("BaseScript") then
                                        if not arg:IsA("RemoteEvent") then
                                          if not arg:IsA("RemoteFunction") then
                                            if arg:IsA("BillboardGui") then
                                              return
                                            end

                                            if arg:IsA("ScreenGui") then
                                              return
                                            end

                                            if arg:IsA("SurfaceGui") then
                                              return
                                            end

                                            if isDescendantOfAnyPlayer(arg) then
                                              return
                                            end

                                            if arg:IsA("ParticleEmitter") then
                                              arg.Enabled = false
                                              arg.Rate = 0
                                              arg.Lifetime = NumberRange.new(0, 0)
                                              return
                                            end

                                            if not arg:IsA("Fire") then
                                              if not arg:IsA("Smoke") then
                                                if not arg:IsA("Sparkles") then
                                                  if arg:IsA("Trail") then
                                                    arg.Enabled = false
                                                    return
                                                  end

                                                  if arg:IsA("Beam") then
                                                    arg.Enabled = false
                                                    return
                                                  end

                                                  if arg:IsA("Highlight") then
                                                    arg.Enabled = false
                                                    return
                                                  end

                                                  if arg:IsA("SelectionBox") then
                                                    arg.Enabled = false
                                                    return
                                                  end

                                                  if arg:IsA("Explosion") then
                                                    arg.Visible = false
                                                    return
                                                  end

                                                  if arg:IsA("Light") then
                                                    arg.Enabled = false
                                                    return
                                                  end

                                                  if arg:IsA("Decal") then
                                                    arg.Transparency = 1
                                                    return
                                                  end

                                                  if arg:IsA("Texture") then
                                                    arg.Transparency = 1
                                                    return
                                                  end

                                                  if arg:IsA("Sound") then
                                                    local str4 = arg.Name:lower()

                                                    if not str4:find("ambient") then
                                                      if not str4:find("music") then
                                                        if not str4:find("wind") then
                                                          if not str4:find("water") then
                                                            if not str4:find("bgm") then
                                                              if not str4:find("background") then
                                                                if not str4:find("ocean") then
                                                                  if str4:find("rain") then
                                                                    arg.Volume = 0
                                                                    arg.Playing = false
                                                                    return
                                                                  end

                                                                  return
                                                                end
                                                              end
                                                            end
                                                          end
                                                        end
                                                      end
                                                    end

                                                    arg.Volume = 0
                                                    arg.Playing = false
                                                    return
                                                  end

                                                  if arg:IsA("BasePart") then
                                                    if not arg:FindFirstAncestor("FX") then
                                                      if not arg:FindFirstAncestor("Effects") then
                                                        if not arg:FindFirstAncestor("Debris") then
                                                          if isCharacterOrHumanoidAncestor(arg) then
                                                            return
                                                          end

                                                          if arg.Name == "HumanoidRootPart" then
                                                            return
                                                          end

                                                          if arg.Name == "Head" then
                                                            return
                                                          end
                                                        end
                                                      end
                                                    end

                                                    arg.Transparency = 1
                                                    arg.CastShadow = false
                                                    arg.Reflectance = 0
                                                    arg.Material = Enum.Material.SmoothPlastic

                                                    if arg:IsA("MeshPart") then
                                                      pcall(function()
                                                        arg.TextureID = ""
                                                      end)
                                                    end

                                                    return
                                                  end

                                                  return
                                                end
                                              end
                                            end

                                            arg.Enabled = false
                                            return
                                          end
                                        end
                                      end
                                    end
                                  end
                                end
                              end
                            end
                          end
                        end)

                        return
                      end
                    end
                  end

                  task.spawn(function()
                    local descendants = workspace:GetDescendants()

                    for i = 1, #descendants do
                      optimizeWorkspaceInstance(descendants[i])

                      if (i % 300) == 0 then
                        task.wait()
                      end
                    end

                    for _, descendant in ipairs(obj.ReplicatedStorage:GetDescendants()) do
                      pcall(function()
                        if descendant:IsA("ParticleEmitter") then
                          descendant.Enabled = false
                          descendant.Rate = 0
                          descendant.Lifetime = NumberRange.new(0, 0)
                          return
                        end

                        if descendant:IsA("Fire") then
                          descendant.Enabled = false
                          return
                        end

                        if descendant:IsA("Smoke") then
                          descendant.Enabled = false
                          return
                        end

                        if descendant:IsA("Sparkles") then
                          descendant.Enabled = false
                          return
                        end

                        if descendant:IsA("Trail") then
                          descendant.Enabled = false
                          return
                        end

                        if descendant:IsA("Beam") then
                          descendant.Enabled = false
                          return
                        end
                      end)
                    end
                  end)

                  if _G.FPSBConn then
                    pcall(function()
                      _G.FPSBConn:Disconnect()
                    end)
                  end

                  _G.FPSBConn = workspace.DescendantAdded:Connect(function(descendant)
                    task.defer(optimizeWorkspaceInstance, descendant)
                  end)
                end
              end

              shared.AndepzaiEnemyWeaponCleanupVersion = (shared.AndepzaiEnemyWeaponCleanupVersion or 0) + 1

              setmetatable(ScriptStorage.Enemies, {__index = function(arg, arg2)
                local folder = Services.Workspace:FindFirstChild("Enemies")
                local v16 = folder and folder:FindFirstChild(arg2)
                if v16 then
                  return v16
                end
                return (Services.ReplicatedStorage:FindFirstChild(arg2))
              end})

              setmetatable(ScriptStorage.Map, {__index = function(arg, arg2)
                local map = Services.Workspace:FindFirstChild("Map")
                local v16 = map and map:FindFirstChild(arg2)
                if v16 then
                  return v16
                end
                return (Services.Workspace:FindFirstChild(arg2))
              end})

              setmetatable(ScriptStorage.Tools, {__index = function(arg, arg2)
                local character = LocalPlayer.Character
                local backpack = LocalPlayer:FindFirstChild("Backpack")

                if character then
                  local v16 = character:FindFirstChild(arg2)
                  if v16 then
                    return v16
                  end
                end

                if backpack then
                  return (backpack:FindFirstChild(arg2))
                end
                return backpack
              end})

              MeleeDataFile = "AndepzaiHubKaitunGodMax" .. ("/" .. (tostring(LocalPlayer.Name) .. "MeleeData"))

              setmetatable(ScriptStorage.NPCs, {__index = function(arg, arg2)
                local npCs, v16, v17

                if workspace:FindFirstChild("NPCs") then
                  npCs = workspace.NPCs:FindFirstChild(arg2, true)

                  if npCs then
                    if not npCs then
                      v16 = workspace

                      if v16:FindFirstChild("Map") then
                        npCs = workspace.Map:FindFirstChild(arg2, true)
                        if npCs then
                          return npCs
                        end
                      end

                      v17 = workspace
                      return (v17:FindFirstChild(arg2, true))
                    end
                  else
                    npCs = game.ReplicatedStorage:FindFirstChild("NPCs")

                    if npCs then
                      npCs = game.ReplicatedStorage.NPCs:FindFirstChild(arg2, true)

                      if not npCs then
                        v16 = workspace

                        if v16:FindFirstChild("Map") then
                          npCs = workspace.Map:FindFirstChild(arg2, true)
                          if npCs then
                            return npCs
                          end
                        end

                        v17 = workspace
                        return (v17:FindFirstChild(arg2, true))
                      end
                    elseif not npCs then
                      v16 = workspace

                      if v16:FindFirstChild("Map") then
                        npCs = workspace.Map:FindFirstChild(arg2, true)
                        if npCs then
                          return npCs
                        end
                      end

                      v17 = workspace
                      return (v17:FindFirstChild(arg2, true))
                    end
                  end
                else
                  npCs = game.ReplicatedStorage:FindFirstChild("NPCs")

                  if npCs then
                    npCs = game.ReplicatedStorage.NPCs:FindFirstChild(arg2, true)

                    if not npCs then
                      v16 = workspace

                      if v16:FindFirstChild("Map") then
                        npCs = workspace.Map:FindFirstChild(arg2, true)
                        if npCs then
                          return npCs
                        end
                      end

                      v17 = workspace
                      return (v17:FindFirstChild(arg2, true))
                    end
                  elseif not npCs then
                    if workspace:FindFirstChild("Map") then
                      npCs = workspace.Map:FindFirstChild(arg2, true)
                      if npCs then
                        return npCs
                      end
                    end

                    return (workspace:FindFirstChild(arg2, true))
                  end
                end

                return npCs
              end})

              local function addTracebackLog(arg, arg2)
                local v16 = DispTime
                table.insert(ScriptStorage.Tracebacks, GetCurrentDateTime() .. (" ( " .. (v16(os.time() - now3, true) .. (" ) after execution | " .. (arg .. (" | " .. arg2))))))
                if #ScriptStorage.Tracebacks > 30 then
                  table.remove(ScriptStorage.Tracebacks, 1)
                  return
                end
              end

              CreateTraceback = addTracebackLog

              task.spawn(function()
                while task.wait(60) do
                  if not _G.Stop then
                    if ScriptStorage then
                      if ScriptStorage.Tracebacks then
                        if #ScriptStorage.Tracebacks > 30 then
                          while #ScriptStorage.Tracebacks > 20 do
                            table.remove(ScriptStorage.Tracebacks, 1)
                          end
                        end
                      end
                    end

                    continue
                  end

                  break
                end
              end)

              SetTask = function(arg, arg2)
                if arg2 ~= nil then
                  if ScriptStorage.Task[arg] ~= tostring(arg2) then
                    ScriptStorage.Task[arg] = tostring(arg2)
                    return
                  end
                  return
                end
              end

              Remotes = {}

              setmetatable(Remotes, {__index = function(arg, arg2)
                if arg2 ~= "CommF_" then
                  return Services.ReplicatedStorage.Remotes[arg2]
                end

                return {InvokeServer = function(...)
                  return Services.ReplicatedStorage.Remotes.CommF_:InvokeServer(select(2, ...))
                end}
              end})

              Tasks = {}

              AddPoint = function(statName)
                if not Config.AutoStats or _G.Stop then return false end
                local data = LocalPlayer:FindFirstChild("Data")
                local points = data and data:FindFirstChild("Points")
                local stats = data and data:FindFirstChild("Stats")
                local available=points and Progression.number(points.Value)
                if not stats or not available or available<1 then return false end
                if Config.BananaStats then
                  statName=nil
                else
                  if not Config.SelectStats[statName] then return false end
                  available=math.min(available,Config.StatPointBatch)
                end
                local cap=Progression.number(LocalPlayer:GetAttribute("LevelCap")) or Progression.number(MaxLevel)
                if not cap or cap>Config.MaxLevel then return false end
                local name,amount=Progression.statPlan(stats,Progression.number(GetLiveLevel()),cap,available,statName)
                if not name or _G.Stop or not Config.AutoStats then return false end
                local result=Remotes.CommF_:InvokeServer("AddPoint",name,amount)
                return result~=false
              end

              GetLiveLevel = function()
                local ok, result = pcall(function()
                  return LocalPlayer.Data.Level.Value
                end)

                if ok then
                  if tonumber(result) then
                    return result
                  end
                end

                local level = ScriptStorage.PlayerData.Level
                if level then
                  return level
                end
                return 0
              end

              RefreshPlayerData = function()
                local data = LocalPlayer:FindFirstChild("Data")

                if data then
                  for _, v16 in data:GetChildren() do
                    pcall(function()
                      ScriptStorage.PlayerData[v16.Name] = v16.Value
                    end)
                  end

                  ScriptStorage.PlayerData.Level = GetLiveLevel()
                  return
                end
              end

              local function syncPlayerDataValue(arg)
                if arg then
                  if arg:IsA("ValueBase") then
                    ScriptStorage.PlayerData[arg.Name] = arg.Value

                    if ScriptStorage.Interface then
                      if ScriptStorage.Interface.SyncRuntimeUI then
                        pcall(ScriptStorage.Interface.SyncRuntimeUI)
                        return
                      end
                    end

                    return
                  end

                  return
                end
              end

              bindPlayerDataChild = function(child)
                if child then
                  if child:IsA("ValueBase") then
                    syncPlayerDataValue(child)
                    local str4 = "Data_" .. child.Name

                    if ScriptStorage.Connections.LocalPlayer[str4] then
                      pcall(function()
                        ScriptStorage.Connections.LocalPlayer[str4]:Disconnect()
                      end)
                    end

                    ScriptStorage.Connections.LocalPlayer[str4] = child.Changed:Connect(function()
                      syncPlayerDataValue(child)
                    end)

                    return
                  end
                end
              end

              local function refreshRaceLevel()
                ScriptStorage.PlayerData.RaceLevel = 1
                if LocalPlayer.Character:FindFirstChild("RaceTransformed") then
                  ScriptStorage.PlayerData.RaceLevel = 4
                  return
                end
              end

              RefreshRace = refreshRaceLevel
              local ReplicatedStorage = game:GetService("ReplicatedStorage")

              if pcall(function()
                return require(ReplicatedStorage.ItemReplicationService)
              end) then
                ItemReplicationService = require(ReplicatedStorage.ItemReplicationService) or nil
              else
                ItemReplicationService = nil
              end

              local ItemId

              if pcall(function()
                return require(ReplicatedStorage.Economy.ItemId)
              end) then
                ItemId = require(ReplicatedStorage.Economy.ItemId) or nil
              else
                ItemId = nil
              end

              local tbl9 = {}
              local n6 = 0

              fn23 = function(arg)
                if arg then
                  if (os.clock() - n6) > 300 then
                    pcall(function()
                      local response = Remotes.CommF_:InvokeServer("GetFruits")
                      if type(response) ~= "table" then
                        return
                      end

                      for _, v16 in ipairs(response) do
                        if v16 then
                          if v16.Name then
                            if v16.Price then
                              tbl9[v16.Name] = v16.Price
                              local v17 = string.gsub(v16.Name, "%-.*", "")
                              tbl9[v17] = v16.Price
                              tbl9[v17 .. " Fruit"] = v16.Price
                            end
                          end
                        end
                      end

                      n6 = os.clock()
                    end)
                  elseif not next(tbl9) then
                    pcall(function()
                      local response = Remotes.CommF_:InvokeServer("GetFruits")
                      if type(response) ~= "table" then
                        return
                      end

                      for _, v16 in ipairs(response) do
                        if v16 then
                          if v16.Name then
                            if v16.Price then
                              tbl9[v16.Name] = v16.Price
                              local v17 = string.gsub(v16.Name, "%-.*", "")
                              tbl9[v17] = v16.Price
                              tbl9[v17 .. " Fruit"] = v16.Price
                            end
                          end
                        end
                      end

                      n6 = os.clock()
                    end)
                  end

                  local str4 = tostring(arg)
                  if tbl9[str4] then
                    return tbl9[str4]
                  end
                  local v16 = tbl9[string.gsub(string.gsub(str4, " Fruit", ""), "%-.*", "")]

                  if not v16 then
                    v16 = tbl9[str4]
                    if not v16 then
                      return 0
                    end
                  end

                  return v16
                end

                return 0
              end

              local function fn33()
                local inventoryOK = false
                local backpack = {}

                if not ItemId then
                  pcall(function()
                    ItemId = require(ReplicatedStorage.Economy.ItemId)
                  end)
                end

                if not ItemReplicationService then

                  local function fn34()
                    ItemReplicationService = require(ReplicatedStorage.ItemReplicationService)
                  end

                  pcall(fn34)
                end

                if ItemId then
                  if ItemReplicationService then
                    local ok, result = pcall(function()
                      return ItemId._IDS:unwrap()
                    end)

                    if ok then
                      if type(result) == "table" then
                        local n7, storageKey, v16

                        for _, v17 in ipairs(result) do
                          local id = v17 and v17.Id
                          local v18, type_, n8, tbl10, v19, flag6

                          if not ((type(id) ~= "table") or not id.ItemId) then
                            n7 = tonumber(ItemReplicationService:ReadItem(ItemReplicationService.KEYS.QUANTITY, id.ItemId)) or 0

                            if ItemReplicationService:ReadItem(ItemReplicationService.KEYS.IS_OWNED, id.ItemId) == true then
                              storageKey = (id.StorageKey or v17.Name) or tostring(id.ItemId)
                              v18 = tostring
                              type_ = id.Type or "Material"
                              v16 = v18(type_)

                              if v16 ~= "PhysicalMoveset" then
                                n8 = n7
                              else
                                n8 = fn23(storageKey)
                                flag6 = n8 > 0

                                if flag6 then
                                  n8 = n8 or 1
                                else
                                  n8 = 1
                                end
                              end

                              tbl10 = {Name = storageKey, Count = n7, Value = n8, Amount = n7, Type = v16, ItemId = id.ItemId}
                              backpack[storageKey] = tbl10

                              if v16 ~= "PhysicalMoveset" then
                              elseif FruitIdToName then
                                if pcall(FruitIdToName, storageKey) then
                                  v19 = FruitIdToName(storageKey)

                                  if v19 then
                                    if v19 ~= storageKey then
                                      backpack[v19] = tbl10
                                    end
                                  end
                                end
                              end
                            elseif n7 > 0 then
                              storageKey = (id.StorageKey or v17.Name) or tostring(id.ItemId)
                              v18 = tostring
                              type_ = id.Type or "Material"
                              v16 = v18(type_)

                              if v16 ~= "PhysicalMoveset" then
                                n8 = n7
                                tbl10 = {Name = storageKey, Count = n7, Value = n8, Amount = n7, Type = v16, ItemId = id.ItemId}
                                backpack[storageKey] = tbl10

                                if not ((v16 ~= "PhysicalMoveset") or not (FruitIdToName and pcall(FruitIdToName, storageKey))) then
                                  v19 = FruitIdToName(storageKey)

                                  if v19 then
                                    if v19 ~= storageKey then
                                      backpack[v19] = tbl10
                                    end
                                  end
                                end
                              else
                                n8 = fn23(storageKey)
                                flag6 = n8 > 0

                                if flag6 then
                                  if n8 then
                                    tbl10 = {Name = storageKey, Count = n7, Value = n8, Amount = n7, Type = v16, ItemId = id.ItemId}
                                    backpack[storageKey] = tbl10

                                    if not ((v16 ~= "PhysicalMoveset") or not (FruitIdToName and pcall(FruitIdToName, storageKey))) then
                                      v19 = FruitIdToName(storageKey)

                                      if v19 then
                                        if v19 ~= storageKey then
                                          backpack[v19] = tbl10
                                        end
                                      end
                                    end
                                  else
                                    break
                                  end
                                else
                                  n8 = 1
                                  tbl10 = {Name = storageKey, Count = n7, Value = n8, Amount = n7, Type = v16, ItemId = id.ItemId}
                                  backpack[storageKey] = tbl10

                                  if not ((v16 ~= "PhysicalMoveset") or not (FruitIdToName and pcall(FruitIdToName, storageKey))) then
                                    v19 = FruitIdToName(storageKey)

                                    if v19 then
                                      if v19 ~= storageKey then
                                        backpack[v19] = tbl10
                                      end
                                    end
                                  end
                                end
                              end
                            end
                          end
                        end
                      end
                    end
                  end
                end

                pcall(function()
                  local response = Remotes.CommF_:InvokeServer("getInventoryWeapons")
                  if type(response) ~= "table" then
                    return
                  end

                  for _, v16 in ipairs(response) do
                    if v16 then
                      if v16.Name then
                        local name2 = v16.Name
                        local tbl10 = backpack[v16.Name]

                        if not tbl10 then
                          tbl10 = {Name = v16.Name, Count = 1, Value = 1, Amount = 1, Type = v16.Type or "Weapon", Rarity = v16.Rarity or 1}
                        end

                        backpack[name2] = tbl10
                        Progression.merge(backpack,v16)
                      end
                    end
                  end
                end)

                pcall(function()
                  local response = Remotes.CommF_:InvokeServer("getInventoryFruits")
                  if type(response) ~= "table" then
                    return
                  end

                  for _, v16 in ipairs(response) do
                    if v16 then
                      if v16.Name then
                        local price = (v16.Price or fn23(v16.Name)) or 1
                        local tbl10 = {Name = v16.Name, Count = v16.Count or 1, Value = price, Amount = v16.Count or 1, Type = "Blox Fruit", Price = price, Rarity = v16.Rarity or 1}
                        backpack[v16.Name] = backpack[v16.Name] or tbl10
                        local str4 = v16.Name:gsub("%-.*", "")
                        backpack[str4 .. " Fruit"] = backpack[str4 .. " Fruit"] or tbl10
                        backpack[str4] = backpack[str4] or tbl10
                      end
                    end
                  end
                end)

                if LocalPlayer then
                  if LocalPlayer:FindFirstChild("Backpack") then
                    for _, child in ipairs(LocalPlayer.Backpack:GetChildren()) do
                      backpack[child.Name] = backpack[child.Name] or {Name = child.Name, Count = 1, Value = 1, Amount = 1, Type = child.ClassName}
                    end
                  end
                end

                if LocalPlayer then
                  if LocalPlayer.Character then
                    for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
                      if child:IsA("Tool") then
                        backpack[child.Name] = backpack[child.Name] or {Name = child.Name, Count = 1, Value = 1, Amount = 1, Type = child.ClassName}
                      end
                    end
                  end
                end

                pcall(function()
                  local response = Remotes.CommF_:InvokeServer("getInventory")
                  if type(response) ~= "table" then
                    return
                  end

                  for _, v16 in ipairs(response) do
                    if v16 then
                      if v16.Name then
                        Progression.merge(backpack,v16)
                      end
                    end
                  end
                  inventoryOK = true
                end)

                local replicatedBag=Progression.readItems(ReplicatedStorage)
                if replicatedBag then
                  for _,row in pairs(replicatedBag) do Progression.merge(backpack,row) end
                end
                ScriptStorage.HuntInventoryReady = inventoryOK or replicatedBag~=nil
                ScriptStorage.Backpack = backpack
              end

              RefreshInventory = fn33

              ResearchMoves = function(arg)
                if arg then
                  if tostring(arg) == "V" then
                    if ScriptStorage.Connections.BurstCheck then
                      ScriptStorage.Connections.BurstCheck:Disconnect()
                      task.wait(1)
                    end

                    ScriptStorage.Connections.BurstCheck = arg.Cooldown:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                      if EnablingBurstDebounce then
                        local v16 = EnablingBurstDebounce
                        if (os.time() - v16) < 10 then
                          return
                        end
                      end

                      if arg.Cooldown.AbsoluteSize.X < 3 then
                        EnablingBurstDebounce = os.time()
                        task.wait(5)
                        SendKey("V", 0)
                        return
                      end
                    end)

                    return
                  end
                end
              end

              CheckMeleeBurstMove = function(arg)
                if arg.Name ~= "Black Leg" then
                  if arg.Name ~= "Death Step" then
                    return
                  end
                end

                local main = PlayerGui and PlayerGui:FindFirstChild("Main")
                local skills = main and main:FindFirstChild("Skills")
                local moves = skills and skills:WaitForChild(arg.Name, 9)
                local move = moves and moves:WaitForChild("V", 3)
                if move then ResearchMoves(move) end
              end

              local function getNonFruitItemId(arg)
                if ItemId then
                  local ok, result = pcall(function()
                    return ItemId.getId(arg, "NonFruitItem"):unwrap()
                  end)

                  if ok then
                    if result then
                      return result
                    end
                  end

                  return nil
                end

                return nil
              end

              local function getItemMasteryAndOwnership(arg)
                if ItemReplicationService then
                  local v16 = getNonFruitItemId(arg)

                  if v16 then
                    local n7 = tonumber(ItemReplicationService:ReadItem(ItemReplicationService.KEYS.MASTERY, v16)) or 0
                    local flag6 = ItemReplicationService:ReadItem(ItemReplicationService.KEYS.IS_OWNED, v16) == true
                    if flag6 then
                      return n7, flag6, v16
                    end
                    return n7, n7 > 0, v16
                  end

                  return 0, false
                end

                return 0, false
              end

              RefreshMelees = function(arg)
                if ApplyMeleeDerivedProgress then
                  pcall(ApplyMeleeDerivedProgress)
                end

                local str4 = ""

                for k, melee in pairs(ScriptStorage.Melees) do
                  if ScriptStorage.MeleesOwned[k] then
                    str4 ..= k .. (": " .. (melee .. " "))
                  else
                    local num = tonumber(melee)

                    if num then
                      if num > 0 then
                        str4 ..= k .. (": " .. (melee .. " "))
                      end
                    end
                  end
                end

                if str4 == "" then
                  str4 = "[0]"
                end

                if arg then
                  return str4
                end
              end

              LoadMeleeData = function()
                if MeleesTable then
                  for _, v16 in ipairs(MeleesTable) do
                    local v17, v18 = getItemMasteryAndOwnership(v16)

                    if v18 or (v17 > 0) then
                      local v19 = (NormalizeMeleeName and NormalizeMeleeName(v16)) or v16
                      ScriptStorage.Melees[v19] = math.max(tonumber(ScriptStorage.Melees[v19]) or 0, v17)
                      ScriptStorage.MeleesOwned[v19] = true
                    end
                  end
                end
              end

              MeleeNameAliases = {["Dark Step"] = "Black Leg", ["Water Kung Fu"] = "Fishman Karate", ["Water Kung-fu"] = "Fishman Karate", Electric = "Electro", ["Dragon Breath"] = "Dragon Claw"}

              NormalizeMeleeName = function(arg)
                local str4 = tostring(arg or "")
                local v16 = MeleeNameAliases[str4]
                if v16 then
                  return v16
                end
                return str4
              end

              MeleeDerivedProgress = {["Death Step"] = {{"Black Leg", 400}}, ["Electric Claw"] = {{"Electro", 400}}, ["Sharkman Karate"] = {{"Fishman Karate", 400}}, ["Dragon Talon"] = {{"Dragon Claw", 400}}, Godhuman = {{"Black Leg", 400}, {"Electro", 400}, {"Fishman Karate", 400}, {"Dragon Claw", 400}, {"Superhuman", 400}, {"Death Step", 400}, {"Electric Claw", 400}, {"Sharkman Karate", 400}, {"Dragon Talon", 400}}}

              ApplyMeleeDerivedProgress = function()
                for k, melee in pairs(ScriptStorage.Melees) do
                  if tonumber(melee) then
                    if tonumber(melee) > 0 then
                      ScriptStorage.MeleesOwned[k] = true
                    end
                  end
                end

                for k, v16 in pairs(MeleeDerivedProgress) do
                  local num = tonumber(ScriptStorage.Melees[k])

                  if num and (num > 0) then
                    ScriptStorage.MeleesOwned[k] = true

                    for _, v17 in ipairs(v16) do
                      local v18 = v17[1]
                      local v19 = v17[2]
                      local num2 = tonumber(ScriptStorage.Melees[v18])

                      if num2 then
                        if num2 < v19 then
                          ScriptStorage.Melees[v18] = v19
                        end
                      elseif v19 > 0 then
                        ScriptStorage.Melees[v18] = v19
                      end

                      ScriptStorage.MeleesOwned[v18] = true
                    end
                  else
                    continue
                  end

                  break
                end
              end

              MeleeCheck = function(arg)
                local v16, v17, level, melees, n7
                v16 = arg

                if v16 and ((typeof(v16) == "Instance") and v16:IsA("Tool")) then
                  if v16.ToolTip ~= "Melee" then
                    if string.find(tostring(v16), "Fruit") then
                      task.spawn(function()
                        local ignoreStoreFruits = ScriptStorage.IgnoreStoreFruits
                        if table.find(ignoreStoreFruits, v16:GetAttribute("OriginalName")) then
                          return
                        end
                        Remotes.CommF_:InvokeServer("StoreFruit", v16:GetAttribute("OriginalName"), v16)
                      end)
                    end
                  else
                    if ScriptStorage.Connections.Melees then
                      ScriptStorage.Connections.Melees:Disconnect()
                    end

                    v17 = NormalizeMeleeName(v16.Name)
                    ScriptStorage.CurrentMeleeData.Name = v17

                    pcall(function()
                      ScriptStorage.Connections.Melees:Destroy()
                    end)

                    level = v16:FindFirstChild("Level")

                    if not level then
                      if LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild(v16.Name) then
                        level = LocalPlayer.Backpack[v16.Name]:FindFirstChild("Level")

                        if not level then
                          level = LocalPlayer.Character

                          if level then
                            level = LocalPlayer.Character:FindFirstChild(v16.Name)

                            if level then
                              level = LocalPlayer.Character[v16.Name]:FindFirstChild("Level")

                              if level then
                                if level:IsA("ValueBase") then
                                  local function fn36(arg2)
                                    ScriptStorage.Melees[v17] = arg2
                                    ScriptStorage.MeleesOwned[v17] = true
                                    RefreshMelees()

                                    if ScriptStorage.Interface then
                                      if ScriptStorage.Interface.SyncRuntimeUI then
                                        pcall(ScriptStorage.Interface.SyncRuntimeUI)
                                        return
                                      end
                                    end
                                  end

                                  ScriptStorage.Connections.Melees = level.Changed:Connect(fn36)
                                  ScriptStorage.Melees[v17] = level.Value
                                  ScriptStorage.MeleesOwned[v17] = true
                                  RefreshMelees()

                                  if ScriptStorage.Interface then
                                    if ScriptStorage.Interface.SyncRuntimeUI then
                                      pcall(ScriptStorage.Interface.SyncRuntimeUI)
                                    end
                                  end

                                  return
                                end
                              end

                              melees = ScriptStorage.Melees
                              n7 = ScriptStorage.Melees[v17]

                              if not n7 then
                                n7 = 0
                              end

                              melees[v17] = n7
                              ScriptStorage.MeleesOwned[v17] = true
                              RefreshMelees()

                              if ScriptStorage.Interface then
                                if ScriptStorage.Interface.SyncRuntimeUI then
                                  pcall(ScriptStorage.Interface.SyncRuntimeUI)
                                end
                              end

                              return
                            end
                          end
                        end
                      else
                        level = LocalPlayer.Character

                        if level then
                          level = LocalPlayer.Character:FindFirstChild(v16.Name)

                          if level then
                            level = LocalPlayer.Character[v16.Name]:FindFirstChild("Level")

                            if level then
                              if level:IsA("ValueBase") then
                                local function fn36(arg2)
                                  ScriptStorage.Melees[v17] = arg2
                                  ScriptStorage.MeleesOwned[v17] = true
                                  RefreshMelees()

                                  if ScriptStorage.Interface then
                                    if ScriptStorage.Interface.SyncRuntimeUI then
                                      pcall(ScriptStorage.Interface.SyncRuntimeUI)
                                      return
                                    end
                                  end
                                end

                                ScriptStorage.Connections.Melees = level.Changed:Connect(fn36)
                                ScriptStorage.Melees[v17] = level.Value
                                ScriptStorage.MeleesOwned[v17] = true
                                RefreshMelees()

                                if ScriptStorage.Interface then
                                  if ScriptStorage.Interface.SyncRuntimeUI then
                                    pcall(ScriptStorage.Interface.SyncRuntimeUI)
                                  end
                                end

                                return
                              end
                            end

                            melees = ScriptStorage.Melees
                            n7 = ScriptStorage.Melees[v17]

                            if not n7 then
                              n7 = 0
                            end

                            melees[v17] = n7
                            ScriptStorage.MeleesOwned[v17] = true
                            RefreshMelees()

                            if ScriptStorage.Interface then
                              if ScriptStorage.Interface.SyncRuntimeUI then
                                pcall(ScriptStorage.Interface.SyncRuntimeUI)
                              end
                            end

                            return
                          end
                        end
                      end
                    end

                    if level then
                      if level:IsA("ValueBase") then
                        local function fn36(arg2)
                          ScriptStorage.Melees[v17] = arg2
                          ScriptStorage.MeleesOwned[v17] = true
                          RefreshMelees()

                          if ScriptStorage.Interface then
                            if ScriptStorage.Interface.SyncRuntimeUI then
                              pcall(ScriptStorage.Interface.SyncRuntimeUI)
                              return
                            end
                          end
                        end

                        ScriptStorage.Connections.Melees = level.Changed:Connect(fn36)
                        ScriptStorage.Melees[v17] = level.Value
                        ScriptStorage.MeleesOwned[v17] = true
                        RefreshMelees()

                        if ScriptStorage.Interface then
                          if ScriptStorage.Interface.SyncRuntimeUI then
                            pcall(ScriptStorage.Interface.SyncRuntimeUI)
                          end
                        end

                        return
                      end
                    end

                    melees = ScriptStorage.Melees
                    n7 = ScriptStorage.Melees[v17]

                    if not n7 then
                      n7 = 0
                    end

                    melees[v17] = n7
                    ScriptStorage.MeleesOwned[v17] = true
                    RefreshMelees()

                    if ScriptStorage.Interface then
                      if ScriptStorage.Interface.SyncRuntimeUI then
                        pcall(ScriptStorage.Interface.SyncRuntimeUI)
                      end
                    end
                  end
                end

                return
              end

              SyncLiveMeleeTools = function()
                local toolContainers = {LocalPlayer.Character, LocalPlayer.Backpack}
                local hasScannedAny = false
                local hasChanged = false

                for _, container in ipairs(toolContainers) do
                  if container then
                    for _, child in ipairs(container:GetChildren()) do
                      if child:IsA("Tool") and child.ToolTip == "Melee" then
                        local meleeName = NormalizeMeleeName(child.Name)
                        local levelObj = child:FindFirstChild("Level")
                        local currentMastery = 0

                        if levelObj then
                          currentMastery = tonumber(levelObj.Value) or tonumber(ScriptStorage.Melees[meleeName]) or 0
                        else
                          currentMastery = tonumber(ScriptStorage.Melees[meleeName]) or 0
                        end

                        if (tonumber(ScriptStorage.Melees[meleeName]) or 0) ~= currentMastery or not ScriptStorage.MeleesOwned[meleeName] then
                          ScriptStorage.Melees[meleeName] = currentMastery
                          ScriptStorage.MeleesOwned[meleeName] = true
                          hasChanged = true
                        end
                      end
                    end
                    hasScannedAny = true
                  end
                end

                if MeleesTable then
                  for _, meleeRaw in ipairs(MeleesTable) do
                    local mastery, isOwned = getItemMasteryAndOwnership(meleeRaw)
                    if not isOwned and mastery > 0 then
                      local normalized = (NormalizeMeleeName and NormalizeMeleeName(meleeRaw)) or meleeRaw
                      local currentVal = tonumber(ScriptStorage.Melees[normalized]) or 0
                      if currentVal < mastery or not ScriptStorage.MeleesOwned[normalized] then
                        ScriptStorage.Melees[normalized] = math.max(currentVal, mastery)
                        ScriptStorage.MeleesOwned[normalized] = true
                        hasChanged = true
                      end
                    end
                  end
                end

                if hasScannedAny then
                  ScriptStorage.MeleesLiveScanDone = true
                end

                if hasChanged then
                  pcall(ApplyMeleeDerivedProgress)
                  if MeleeBuyRefreshCache then
                    MeleeBuyRefreshCache.CheckedAt = 0
                    MeleeBuyRefreshCache.Result = nil
                  end
                  RefreshMelees()
                  if ScriptStorage.Interface and ScriptStorage.Interface.SyncRuntimeUI then
                    pcall(ScriptStorage.Interface.SyncRuntimeUI)
                  end
                end

                return hasChanged
              end

              HasLightningBolt = function(arg)
                if ScriptStorage then
                  if ScriptStorage.Backpack then
                    if ScriptStorage.Backpack["Lightning Bolt"] then
                      return true
                    end

                    if ScriptStorage.Backpack["Material-1588"] then
                      return true
                    end
                  end
                end

                if ScriptStorage then
                  if ScriptStorage.Tools then
                    if ScriptStorage.Tools["Lightning Bolt"] then
                      return true
                    end
                  end
                end

                if LocalPlayer then
                  if LocalPlayer:FindFirstChild("Backpack") then
                    if LocalPlayer.Backpack:FindFirstChild("Lightning Bolt") then
                      return true
                    end
                  end
                end

                if LocalPlayer then
                  if LocalPlayer.Character then
                    if LocalPlayer.Character:FindFirstChild("Lightning Bolt") then
                      return true
                    end
                  end
                end

                if ItemReplicationService then
                  local ok, result = pcall(function()
                    return ItemReplicationService:ReadItem(ItemReplicationService.KEYS.QUANTITY, 1588)
                  end)

                  if ok then
                    if tonumber(result) then
                      if tonumber(result) > 0 then
                        return true
                      end
                    end
                  end

                  local ok2, result2 = pcall(function()
                    return ItemReplicationService:ReadItem(ItemReplicationService.KEYS.IS_OWNED, 1588)
                  end)

                  if ok2 then
                    if result2 == true then
                      return true
                    end
                  end
                end

                local n7, fn36, ok, result

                if canUseBypass then
                  if not arg then
                    return true
                  end

                  if (os.clock() - submergedWaitTick) >= 0.5 then
                    submergedWaitTick = os.clock()

                    fn36 = function()
                      return Remotes.CommF_:InvokeServer("ElectroQuestState")
                    end

                    ok, result = pcall(fn36)
                    ok = ok and (((result == 2) or (result == 3)) or (result == 4))
                    canUseBypass = ok
                  end
                elseif arg then
                  if (os.clock() - submergedWaitTick) >= 0.5 then
                    submergedWaitTick = os.clock()

                    fn36 = function()
                      return Remotes.CommF_:InvokeServer("ElectroQuestState")
                    end

                    ok, result = pcall(fn36)
                    canUseBypass = ok and (((result == 2) or (result == 3)) or (result == 4))
                  end
                end

                return canUseBypass
              end

              IsMeleePurchaseComplete = function(meleeName)
                if not meleeName then
                  return false
                end

                if ScriptStorage then
                  if ScriptStorage.MeleesOwned and ScriptStorage.MeleesOwned[meleeName] then
                    return true
                  end
                  local storedMastery = tonumber(ScriptStorage.Melees and ScriptStorage.Melees[meleeName]) or 0
                  if storedMastery > 0 then
                    return true
                  end
                  if ScriptStorage.Tools and ScriptStorage.Tools[meleeName] then
                    return true
                  end
                end

                if LocalPlayer then
                  local backpack = LocalPlayer:FindFirstChild("Backpack")
                  if backpack and backpack:FindFirstChild(meleeName) then
                    return true
                  end
                  local character = LocalPlayer.Character
                  if character and character:FindFirstChild(meleeName) then
                    return true
                  end
                end

                return false
              end

                            MeleesTable = {"Black Leg", "Electro", "Fishman Karate", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon", "Godhuman", "SanguineArt"}
              MeleesId = {"BlackLeg", "Electro", "FishmanKarate", "DragonClaw", "Superhuman", "DeathStep", "SharkmanKarate", "ElectricClaw", "DragonTalon", "Godhuman", "SanguineArt"}

              local function fn36()
                return true
              end

              MeleePrices = {["Black Leg"] = {Price = {Beli = 150000}, Id = "BlackLeg", NextLevelRequirement = 400, Requirements = function()
                return true
              end, Buy = function(arg)
                return BuyMelee("BlackLeg", arg)
              end}, Electro = {Price = {Beli = 500000}, Id = "Electro", NextLevelRequirement = 400, Requirements = function()
                return HasLightningBolt(true)
              end, Buy = function(arg)
                if arg then
                  local response = Remotes.CommF_:InvokeServer("BuyElectro", true)
                  local flag6 = response == 1
                  if flag6 then
                    return flag6, response
                  end
                  return response == true, response
                end

                return Remotes.CommF_:InvokeServer("BuyElectro")
              end}, ["Fishman Karate"] = {Price = {Beli = 750000}, NextLevelRequirement = 400, Requirements = fn36, Buy = function(arg)
                return BuyMelee("FishmanKarate", arg)
              end}, ["Dragon Claw"] = {Price = {Fragments = 1500}, NextLevelRequirement = 400, Requirements = function()
                return (ScriptStorage.PlayerData.Fragments or 0) >= 1500
              end, Buy = function(arg)
                if arg then
                  local response = game.ReplicatedStorage.Remotes.CommF_:InvokeServer("BlackbeardReward", "DragonClaw", "1")
                  local flag6 = response == true

                  if not flag6 then
                    flag6 = response == 1
                    if not flag6 then
                      return response == 2, response
                    end
                  end

                  return flag6, response
                end

                return Remotes.CommF_:InvokeServer("BlackbeardReward", "DragonClaw", "2")
              end}, Superhuman = {Price = {Beli = 3000000}, NextLevelRequirement = 400, Requirements = function()
                local flag6 = (tonumber(ScriptStorage.Melees["Black Leg"]) or 0) >= 300

                if flag6 then
                  flag6 = (tonumber(ScriptStorage.Melees.Electro) or 0) >= 300

                  if flag6 then
                    flag6 = (tonumber(ScriptStorage.Melees["Fishman Karate"]) or 0) >= 300
                    if flag6 then
                      return (tonumber(ScriptStorage.Melees["Dragon Claw"]) or 0) >= 300
                    end
                  end
                end

                return flag6
              end, Buy = function(arg)
                return BuyMelee("Superhuman", arg)
              end}, ["Death Step"] = {Price = {Beli = 2500000, Fragments = 5000}, NextLevelRequirement = 400, Requirements = function()
                local flag6 = (tonumber(ScriptStorage.Melees["Black Leg"]) or 0) >= 400
                if flag6 then
                  return (ScriptStorage.PlayerData.Fragments or 0) >= 5000
                end
                return flag6
              end, Buy = function(arg)
                return BuyMelee("DeathStep", arg)
              end}, ["Electric Claw"] = {Price = {Beli = 2500000, Fragments = 5000}, NextLevelRequirement = 400, Requirements = function()
                local flag6 = SeaIndex == 3

                if flag6 then
                  flag6 = (tonumber(ScriptStorage.Melees.Electro) or 0) >= 400
                  if flag6 then
                    return (ScriptStorage.PlayerData.Fragments or 0) >= 5000
                  end
                end

                return flag6
              end, Buy = function(arg)
                return BuyMelee("ElectricClaw", arg)
              end}, ["Sharkman Karate"] = {Price = {Beli = 2500000, Fragments = 5000}, NextLevelRequirement = 400, Requirements = function()
                local flag6 = (tonumber(ScriptStorage.Melees["Fishman Karate"]) or 0) >= 400
                if flag6 then
                  return (ScriptStorage.PlayerData.Fragments or 0) >= 5000
                end
                return flag6
              end, Buy = function(arg)
                return BuyMelee("SharkmanKarate", arg)
              end}, ["Dragon Talon"] = {Price = {Beli = 3000000, Fragments = 5000}, NextLevelRequirement = 400, Requirements = function()
                local flag6 = SeaIndex == 3

                if flag6 then
                  flag6 = (tonumber(ScriptStorage.Melees["Dragon Claw"]) or 0) >= 400
                  if flag6 then
                    return (ScriptStorage.PlayerData.Fragments or 0) >= 5000
                  end
                end

                return flag6
              end, Buy = function(arg)
                return BuyMelee("DragonTalon", arg)
              end}, Godhuman = {Price = {Beli = 5000000, Fragments = 5000}, NextLevelRequirement = 350, Requirements = function()
                local flag6 = SeaIndex == 3

                if flag6 then
                  flag6 = (tonumber(ScriptStorage.Melees.Superhuman) or 0) >= 400

                  if flag6 then
                    flag6 = (tonumber(ScriptStorage.Melees["Death Step"]) or 0) >= 400

                    if flag6 then
                      flag6 = (tonumber(ScriptStorage.Melees["Sharkman Karate"]) or 0) >= 400

                      if flag6 then
                        flag6 = (tonumber(ScriptStorage.Melees["Electric Claw"]) or 0) >= 400

                        if flag6 then
                          flag6 = (tonumber(ScriptStorage.Melees["Dragon Talon"]) or 0) >= 400
                          if flag6 then
                            return (ScriptStorage.PlayerData.Fragments or 0) >= 5000
                          end
                        end
                      end
                    end
                  end
                end

                return flag6
              end, Buy = function(arg)
                return BuyMelee("Godhuman", arg)
              end}}

              GodhumanMaterials = {["Fish Tail"] = {20, 3, {"Fishman Raider", "Fishman Captain"}, {"DeepForestIsland3", 1, 1775, "Turtle Adventure Quest Giver"}}, ["Dragon Scale"] = {10, 3, {"Dragon Crew Warrior", "Dragon Crew Archer"}, {"DragonCrewQuest", 1, 1575, "Dragon Crew Quest Giver"}}, ["Magma Ore"] = {20, 2, {"Magma Ninja"}, {"FireSideQuest", 1, 1100, "Fire Quest Giver"}}, ["Mystic Droplet"] = {10, 2, {"Sea Soldier", "Water Fighter"}, {"ForgottenQuest", 2, 1425, "Forgotten Quest Giver"}}}
              SeaIndexes = {"Main", "Dressrosa", "Zou"}
              TasksOrder = {"Tushita", "CannonBuyController", "MeleeBuyController", "SpecialBossesTask", "RaidController",
                "Trevor", "UtillyItemsActivitation", "ColosseumPuzzle", "ThirdSeaPuzzle", "PirateRaid",
                "SecondSeaPuzzle", "CollectDrops", "Yama", "CursedDualKatana", "SoulGuitar",
                "ItemHunt", "BossesTask", "LevelFarm"}

              MaxLevel = tonumber(Config.MaxLevel) or 3000
              placeId = game.PlaceId

              if placeId ~= 2753915549 then
                if placeId ~= 85211729168715 then
                  if placeId ~= 4442272183 then
                    if placeId ~= 79091703265657 then
                      if placeId ~= 7449423635 then
                        if placeId ~= 100117331123089 then
                          error("Andepzai: unsupported PlaceId "..tostring(placeId))
                        else
                          Sea = "Zou"
                          SeaIndex = 3
                        end
                      else
                        Sea = "Zou"
                        SeaIndex = 3
                      end
                    else
                      Sea = "Dressrosa"
                      SeaIndex = 2
                    end
                  else
                    Sea = "Dressrosa"
                    SeaIndex = 2
                  end
                else
                  Sea = "Main"
                  SeaIndex = 1
                end
              else
                Sea = "Main"
                SeaIndex = 1
              end

              getBypassSpawn = function()
                local worldOrigin = workspace:FindFirstChild("_WorldOrigin")

                if worldOrigin then
                  local playerSpawns = worldOrigin:FindFirstChild("PlayerSpawns")

                  if playerSpawns then
                    if LocalPlayer.Team then
                      local name2 = LocalPlayer.Team.Name

                      if name2 then
                        if playerSpawns:FindFirstChild(name2) then
                          return playerSpawns[name2]
                        end
                      end
                    end

                    local pirates = playerSpawns:FindFirstChild("Pirates")
                    if pirates then
                      return pirates
                    end
                    return (playerSpawns:FindFirstChild("Marines"))
                  end
                end

                return nil
              end

              v15 = getBypassSpawn()
              Portals = ({{Vector3.new(-7894.6201171875, 5545.4917, -380.246337890625), Vector3.new(-4607.82275390625, 872.5422973632812, -1667.556884765625), Vector3.new(61163.8515625, 11.759522438049316, 1819.7841796875), Vector3.new(3876.280517578125, 35.10614013671875, -1939.3201904296875)}, {Vector3.new(-288.46246337890625, 306.130615234375, 597.9988403320312), Vector3.new(2284.912109375, 15.152046203613281, 905.48291015625), Vector3.new(923.2125244140625, 126.97600555419922, 32852.83203125), Vector3.new(-6508.55810546875, 89.03499603271484, -132.83953857421875)}, {}})[SeaIndex]
              Sea3Entrances = {mansion = {pos = Vector3.new(-12500, 337, -7480), item_required = "Valkyrie Helm", island = "Mansion", verified = true, direct_radius = 3600, spawn_groups = {"BigMansion", "PineappleTown"}}, hydra = {pos = Vector3.new(5710, 1015, -255), item_required = "Valkyrie Helm", island = "Hydra Island", verified = true, direct_radius = 3600, spawn_groups = {"Hydra1", "Hydra2", "Hydra3"}}, sea_castle = {pos = Vector3.new(-5050, 315, -3150), item_required = "Valkyrie Helm", island = "Castle on the Sea", verified = true, direct_radius = 2600, spawn_groups = {"SeaCastle"}}, great_tree = {pos = Vector3.new(3000, 2295, -7325), island = "Great Tree", direct_radius = 3000, spawn_groups = {"GreatTree"}}, tiki = {pos = Vector3.new(-16800, 60, 290), item_required = "Feathered Visage", island = "Tiki Outpost", direct_radius = 3600, spawn_groups = {"Tiki"}}, submarine = {pos = Vector3.new(11520, 0, 9830), item_required = "Feathered Visage", island = "Submerged Island", direct_radius = 3600, spawn_groups = {"SubmergedIsland"}}}
              local vector = Vector3.new(11256, -2138, 9888)
              local n7 = 4200
              cframe = CFrame.new(-16269.4082, 23.9799957, 1371.66235, -0.999388933, 0, -0.0349550731, 0, 1, 0, 0.0349550731, 0, -0.999388933)
              n4 = 0
              cframe2 = CFrame.new(11427, -2157, 9726)
              questAllowMap = {SubmergedQuest1 = true, SubmergedQuest2 = true, SubmergedQuest3 = true}
              questNameOverrides = {SubmergedQuest1 = "Submerged Quest Giver 1", SubmergedQuest2 = "Submerged Quest Giver 2", SubmergedQuest3 = "Submerged Quest Giver 3"}
              BossesOrder = {"Awakened Ice Admiral", "Tide Keeper", "Deandre", "Urban", "Diablo", "Soul Reaper", "Cake Prince"}
              ScriptStorage.BaseBosses = table.clone(BossesOrder)
              BossesOrderLevel = {["Awakened Ice Admiral"] = 700, ["Tide Keeper"] = 700, Deandre = 1500, Urban = 1500, Diablo = 1500, ["Cake Prince"] = 1500, ["Soul Reaper"] = 1500}
              BossesOrderWL = {Deandre = 1500, Urban = 1500, Diablo = 1500, ["Cake Prince"] = 1500, ["Don Swan"] = 1100, ["Awakened Ice Admiral"] = 700, ["Tide Keeper"] = 700}
              SpecialBossesOrder = {Core = 700, Darkbeard = 700, ["rip_indra True Form"] = 1500, ["Dough King"] = 1500}
              BlankTablets = {"Segment6", "Segment2", "Segment8", "Segment9", "Segment5"}
              Trophy = {Segment1 = "Trophy1", Segment3 = "Trophy2", Segment4 = "Trophy3", Segment7 = "Trophy4", Segment10 = "Trophy5"}
              Pipes = {Part1 = "Really black", Part2 = "Really black", Part3 = "Dusty Rose", Part4 = "Storm blue", Part5 = "Really black", Part6 = "Parsley green", Part7 = "Really black", Part8 = "Dusty Rose", Part9 = "Really black", Part10 = "Storm blue"}

              GenerateUUID = function()
                return string.gsub("xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx", "[xy]", function(c)
                  local n8 = (c == "x") and math.random(0, 15) or math.random(8, 11)
                  return string.format("%x", n8)
                end)
              end

              CheckIsPlayerAlive = function(arg)
                if not arg then
                  arg = LocalPlayer
                  if not arg then
                    return arg
                  end
                end

                local character = arg.Character

                if character then
                  character = arg.Character.Humanoid

                  if character then
                    character = arg.Character.HumanoidRootPart

                    if character then
                      character = arg.Character.Head
                      if character then
                        return arg.Character.Humanoid.Health > 0
                      end
                    end
                  end
                end

                return character
              end

              ConvertTo = function(arg, arg2)
                return arg.new(arg2.X, arg2.Y, arg2.Z)
              end

              CaculateDistance = function(arg, arg2)
                if arg then
                  arg2 = arg2 or game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame
                  return (ConvertTo(Vector3, arg) - ConvertTo(Vector3, arg2)).magnitude
                end
                return 0
              end

              safeInstanceCFrame = function(instance)
                if not instance or typeof(instance) ~= "Instance" then
                  return nil
                end

                if instance:IsA("BasePart") then
                  return instance.CFrame
                end

                if instance:IsA("Model") then
                  local ok, pivot = pcall(function()
                    return instance:GetPivot()
                  end)
                  if ok and pivot then
                    return pivot
                  end
                end

                local root = instance:FindFirstChild("HumanoidRootPart", true)
                  or instance:FindFirstChild("Handle", true)
                if root and root:IsA("BasePart") then
                  return root.CFrame
                end

                return nil
              end

              normQuestName = function(arg)
                if SeaIndex ~= 3 then
                  return false
                end

                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  return (arg - vector).Magnitude <= n7
                end

                return false
              end

              matchQuestTitle = function(arg, arg2)
              if ScriptStorage and ScriptStorage.NPCs then
                local v16 = ScriptStorage.NPCs[arg]
                if v16 then
                  local ok, result = pcall(function()
                    if v16:IsA("Model") then
                      return safeInstanceCFrame(v16)
                    end
                    return (v16:FindFirstChild("HumanoidRootPart") and v16.HumanoidRootPart.CFrame) or v16.CFrame
                  end)
                  if ok and result then
                    return result
                  end
                end
              end

              if workspace:FindFirstChild("NPCs") then
                local targetName = tostring(arg):lower()
                for _, child in ipairs(workspace.NPCs:GetChildren()) do
                  local cname = child.Name:lower()
                  if cname == targetName or cname:find(targetName, 1, true) then
                    local ok, result = pcall(function()
                      if child:IsA("Model") then
                        return safeInstanceCFrame(child)
                      end
                      return child.CFrame
                    end)
                    if ok and result then
                      return result
                    end
                  end
                end
              end

              return arg2
            end

              stripQuestSpaces = function()
                if LocalPlayer then
                  local character = LocalPlayer.Character

                  if character then
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      local v16 = normQuestName(humanoidRootPart.Position)
                      if v16 then
                        return v16
                      end
                    end
                  end
                end

                return false
              end

              DispTime = function(arg, arg2)
                local num = tonumber(arg)

                if num then
                  local n8 = math.floor(num / 86400)
                  local n9 = math.floor(math.fmod(num, 86400) / 3600)
                  local n10 = math.floor(math.fmod(num, 3600) / 60)
                  local n11 = math.floor(math.fmod(num, 60))
                  if arg2 then
                    return n8 .. ("day, " .. (n9 .. ("hrs, " .. (n10 .. ("min, " .. (n11 .. "sec."))))))
                  end
                  return n8 .. ("day, " .. (n9 .. "hrs."))
                end

                return "[err]"
              end

              GetCurrentDateTime = function()
                local v16 = os.date("*t")
                local day = v16.day
                local month = v16.month
                local year = v16.year
                local v17 = ({"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"})[v16.wday]
                return string.format("%02d:%02d ", v16.hour, v16.min) .. string.format("%s, %s %d %d", v17, ({"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"})[month], day, year)
              end

              RandomArguments = function(...)
                local tbl10 = {...}
                return tbl10[math.random(0, #tbl10)]
              end

              RoundVector3Down = function(arg)
                return Vector3.new(math.floor(arg.X / 10) * 10, math.floor(arg.Y / 10) * 10, math.floor(arg.Z / 10) * 10)
              end

              local n8 = 30
              lastChange = tick()

              CaculateCircreDirection = function(arg)
                local v16 = n8

                if v16 > 50000 then
                  (not v16)[0] = nil
                end

                local v17 = n8
                local v18 = lastChange
                local n9 = (((tick() - v18) > 0.4) and 80) or 0
                n8 = v17 + n9
                local v19 = lastChange

                if (tick() - v19) > 0.4 then
                  lastChange = tick()
                end

                return CFrame.new(RoundVector3Down((arg + Vector3.new(math.cos(math.rad(n8)) * 40, 0, math.sin(math.rad(n8)) * 40)).p))
              end

              GetMonAsSortedRange = function()
                local tbl10 = {}
                local enemies = Services.Workspace:FindFirstChild("Enemies")
                local flag6 = false

                pcall(function()
                  if SeaIndex ~= 1 then
                    local character = LocalPlayer.Character

                    if character then
                      character = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                      if character then
                        character = (math.abs(character.Position.X) > 40000) or (math.abs(character.Position.Z) > 40000)
                      end
                    end

                    flag6 = character
                    return
                  end
                end)

                if enemies then
                  for _, child in ipairs(enemies:GetChildren()) do
                    local humanoid = child:FindFirstChild("Humanoid")
                    local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")
                    if child:FindFirstChild("Ignored") then continue end
                    if humanoid then
                      if humanoidRootPart then
                        if humanoid.Health > 0 then
                          local flag7 = flag6 and (humanoidRootPart.Position.Y < -5)
                          local flag8 = not flag6
                          local n9

                          if not flag8 then
                            flag8 = math.abs(humanoidRootPart.Position.X) > 40000

                            if not flag8 then
                              flag8 = math.abs(humanoidRootPart.Position.Z) > 40000
                            end
                          end

                          if flag7 then
                          elseif flag8 then
                            n9 = #tbl10 + 1
                            tbl10[n9] = child
                          end
                        end
                      end
                    end
                  end
                end

                local ReplicatedStorage2 = game:GetService("ReplicatedStorage")

                if not flag6 then
                  if ReplicatedStorage2 then
                    for _, child in ipairs(ReplicatedStorage2:GetChildren()) do
                      local humanoid = child:FindFirstChild("Humanoid")
                      local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")
                      if child:FindFirstChild("Ignored") then continue end
                      if humanoid then
                        if humanoidRootPart then
                          if humanoid.Health > 0 then
                            tbl10[#tbl10 + 1] = child
                          end
                        end
                      end
                    end
                  end
                end

                local position, n9, fn37

                if LocalPlayer.Character then
                  local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    position = humanoidRootPart.Position or Vector3.new(0, 0, 0)
                  else
                    position = Vector3.new(0, 0, 0)

                    fn37 = function(arg, arg2)
                      local humanoidRootPart2 = arg:FindFirstChild("HumanoidRootPart")
                      local humanoidRootPart3 = arg2:FindFirstChild("HumanoidRootPart")

                      if humanoidRootPart2 then
                        if humanoidRootPart3 then
                          return (humanoidRootPart2.Position - position).Magnitude < (humanoidRootPart3.Position - position).Magnitude
                        end
                        return false
                      end

                      return false
                    end

                    table.sort(tbl10, fn37)
                    return tbl10
                  end
                else
                  position = Vector3.new(0, 0, 0)

                  fn37 = function(arg, arg2)
                    local humanoidRootPart = arg:FindFirstChild("HumanoidRootPart")
                    local humanoidRootPart2 = arg2:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      if humanoidRootPart2 then
                        return (humanoidRootPart.Position - position).Magnitude < (humanoidRootPart2.Position - position).Magnitude
                      end
                      return false
                    end

                    return false
                  end

                  table.sort(tbl10, fn37)
                  return tbl10
                end

                fn37 = function(arg, arg2)
                  local humanoidRootPart = arg:FindFirstChild("HumanoidRootPart")
                  local humanoidRootPart2 = arg2:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    if humanoidRootPart2 then
                      return (humanoidRootPart.Position - position).Magnitude < (humanoidRootPart2.Position - position).Magnitude
                    end
                    return false
                  end

                  return false
                end

                table.sort(tbl10, fn37)
                return tbl10
              end

              GetMeleeIdByName = function(arg)
                for k, v16 in pairs(MeleesTable) do
                  if v16 ~= arg then
                    continue
                  end
                  return MeleesId[k]
                end
              end

              BuyMelee = function(arg, arg2)
                if arg2 then
                  local response = Remotes.CommF_:InvokeServer("Buy" .. arg, true)
                  local flag6 = response == 1
                  if flag6 then
                    return flag6, response
                  end
                  return response == true, response
                end

                local response = Remotes.CommF_:InvokeServer("Buy" .. arg)

                if response ~= 2 then
                  if response ~= "2" then
                    return response
                  end
                end

                return (Remotes.CommF_:InvokeServer("Buy" .. arg, true))
              end

              SendKey = function(arg, arg2)
                local function fn37()
                  game:GetService("VirtualInputManager"):SendKeyEvent(true, arg, false, game)
                  task.wait(arg2)
                  game:GetService("VirtualInputManager"):SendKeyEvent(false, arg, false, game)
                end

                fn37()
              end

              local function formatFruitName(arg)
                local raw = tostring(arg or "")
                local matched = string.match(raw, "(((%u)%-?)([^-.]+))$")
                return (matched and (matched .. " Fruit")) or raw
              end

              FruitIdToName = formatFruitName

              Split = function(arg, arg2)
                if arg2 == nil then
                  arg2 = "%s"
                end

                local tbl10 = {}

                for match in string.gmatch(arg, "([^" .. (arg2 .. "]+)")) do
                  table.insert(tbl10, match)
                end

                return tbl10
              end

              FruitNameToId = function(arg)
                local parts = Split(tostring(arg or ""))
                local v16 = parts[1]
                if not v16 or v16 == "" then
                  return nil
                end
                return v16 .. ("-" .. v16)
              end

              local tbl10 = {}

              resetCurrentQuest = function(arg, ...)
                local now5 = os.clock()

                if tbl10[arg] then
                  if (now5 - tbl10[arg]) < 5 then
                    return
                  end
                end

                tbl10[arg] = now5
                warn(...)
              end

              QuestController = {CurrentLevel = 2, DoubleQuest = true, CurrentQuests = {}, BlacklistedQuestIds = {BartiloQuest = 1, CitizenQuest = 1, ImpelQuest = 1}}
              local replicated = game:GetService("ReplicatedStorage")
              local questsModule = replicated:WaitForChild("Quests",15)
              assert(questsModule, "Quests chưa được tải")
              QuestController.Quests = require(questsModule)
              QuestController.Set = function(self,k,v) self[k]=v end
              do
                -- RealKid 01 lines 113543-113689, world coordinates (studs, Y up). Build unknown.
              local giver={
                  BanditQuest1=CFrame.new(1049.91, 14.76, 1553.69),
                  JungleQuest=CFrame.new(-1682.12, 50.07, 175.15),
                  BuggyQuest1=CFrame.new(-1151.81, 17.3, 3861.56),
                  DesertQuest=CFrame.new(869.77, 5.9, 4454.12),
                  SnowQuest=CFrame.new(1395.42, 78.03, -1305.22),
                  MarineQuest2=CFrame.new(-4688.98, 5.88, 4226.45),
                  SkyQuest=CFrame.new(-4742.24, 967.4, -745.69),
                  PrisonerQuest=CFrame.new(5201.2, 19.55, 735.93),
                  ImpelQuest=CFrame.new(5318.15, 19.55, 862.04),
                  ColosseumQuest=CFrame.new(-1345.07, 12.48, -2916.7),
                  MagmaQuest=CFrame.new(-5309.46, 18.47, 8487.28),
                  FishmanQuest=CFrame.new(61401.22, 24.94, 1619.03),
                  SkyExp1Quest=CFrame.new(-4316.51, 1087.41, -557.15),
                  SkyExp2Quest=CFrame.new(-5953.78, 5469.44, 2092.76),
                  FountainQuest=CFrame.new(5256.22, 76.09, 4088.06),
                  Area1Quest=CFrame.new(-429.54, 71.77, 1836.18),
                  Area2Quest=CFrame.new(638.44, 71.77, 918.28),
                  MarineQuest3=CFrame.new(-2440.8, 71.71, -3216.07),
                  ZombieQuest=CFrame.new(-5497.06, 47.59, -795.24),
                  SnowMountainQuest=CFrame.new(609.86, 400.12, -5372.26),
                  IceSideQuest=CFrame.new(-6064.07, 15.24, -4902.98),
                  FireSideQuest=CFrame.new(-5428.03, 15.06, -5299.43),
                  ShipQuest1=CFrame.new(1037.8, 125.09, 32911.6),
                  ShipQuest2=CFrame.new(968.81, 125.09, 33244.13),
                  FrostQuest=CFrame.new(5667.66, 26.8, -6486.09),
                  ForgottenQuest=CFrame.new(-3054.53, 239.96, -10144.42),
                  PiratePortQuest=CFrame.new(-449.16, 108.62, 5948),
                  DragonCrewQuest=CFrame.new(6737.78, 127.43, -713.23),
                  VenomCrewQuest=CFrame.new(5212.94, 1004.12, 755.67),
                  MarineTreeIsland=CFrame.new(2484.07, 74.28, -6786.64),
                  DeepForestIsland3=CFrame.new(-10581.66, 330.87, -8761.19),
                  DeepForestIsland=CFrame.new(-13234.04, 331.49, -7625.4),
                  DeepForestIsland2=CFrame.new(-12680.38, 389.97, -9902.02),
                  HauntedQuest1=CFrame.new(-9479.22, 141.22, 5566.09),
                  HauntedQuest2=CFrame.new(-9516.99, 172.02, 6078.47),
                  NutsIslandQuest=CFrame.new(-2104.39, 38.1, -10194.22),
                  IceCreamIslandQuest=CFrame.new(-820.65, 65.82, -10965.8),
                  CakeQuest1=CFrame.new(-2021.32, 37.8, -12028.73),
                  CakeQuest2=CFrame.new(-1927.92, 37.8, -12842.54),
                  ChocQuest1=CFrame.new(233.23, 29.88, -12201.23),
                  ChocQuest2=CFrame.new(150.51, 30.69, -12774.5),
                  CandyQuest1=CFrame.new(-1167, 60, -14491),
                  TikiQuest1=CFrame.new(-16547.75, 61.14, -173.41),
                  TikiQuest2=CFrame.new(-16539.08, 55.69, 1051.57),
                  TikiQuest3=CFrame.new(-16666.57, 105.29, 1576.69),
                  SubmergedQuest1=CFrame.new(10778.88, -2087.72, 9265.18),
                  SubmergedQuest2=CFrame.new(10880.69, -2086.2, 10032.62),
                  SubmergedQuest3=CFrame.new(9640.09, -1992.45, 9613.65),
              }

                local function selectRepeatable(book, blocked, level, sea, team)
                  local best
                  for id,group in pairs(book) do
                    if type(id)=="string" and not blocked[id] and type(group)=="table" then
                      for index,row in pairs(group) do
                        local req=type(row)=="table" and tonumber(row.LevelReq)
                        if req and req>=1 and req<=level and type(index)=="number" and type(row.Task)=="table"
                           and (req<700 and 1 or req<1500 and 2 or 3)==sea then
                          for mob,count in pairs(row.Task) do
                            if type(mob)=="string" and (tonumber(count) or 0)>1 and
                              (level>=10 or mob:lower():find(team=="Marines" and "trainee" or "bandit",1,true)) then
                              if not best or req>best.req or (req==best.req and (id<best.id or
                                  (id==best.id and (index<best.index or (index==best.index and mob<best.mob))))) then
                                best={id=id,index=index,req=req,mob=mob,title=row.Name or mob}
                              end
                            end
                          end
                        end
                      end
                    end
                  end
                  return best
                end
                local function findGiver(q)
                  local override=questNameOverrides[q.id]
                  if override and matchQuestTitle then
                    local ok,cf=pcall(matchQuestTitle,override)
                    if ok and typeof(cf)=="CFrame" then return cf end
                  end
                  local guide=replicated:FindFirstChild("GuideModule")
                  local ok,data=pcall(require,guide)
                  local list=ok and data and data.Data and data.Data.NPCList
                  local best,distance=nil,math.huge
                  local anchor=giver[q.id]
                  if type(list)=="table" then
                    for npc,meta in pairs(list) do
                      if type(meta)=="table" and type(meta.Levels)=="table" and table.find(meta.Levels,q.req) then
                        local cf
                        if typeof(meta.Position)=="Vector3" then cf=CFrame.new(meta.Position)
                        elseif typeof(meta.Position)=="CFrame" then cf=meta.Position
                        elseif typeof(npc)=="Instance" and (npc:IsA("Model") or npc:IsA("BasePart")) then cf=npc:GetPivot() end
                        if cf and cf.Position.Magnitude<250000 then
                          local d=anchor and (cf.Position-anchor.Position).Magnitude or 0
                          if d<distance then best,distance=cf,d end
                        end
                      end
                    end
                  end
                  return best or anchor
                end
                function QuestController:RefreshQuest()
                  local level=tonumber(GetLiveLevel())
                  self.CurrentNpc,self.CurrentQuestId,self.Selected=nil,nil,nil
                  self.CurrentQuests={} self.NextLookup=os.clock()+2
                  if not level or level<1 then return end
                  local team=LocalPlayer.Team and LocalPlayer.Team.Name or Config.Team
                  local q=selectRepeatable(self.Quests,self.BlacklistedQuestIds,level,SeaIndex,team)
                  if not q then resetCurrentQuest("no_route","Không có nhiệm vụ cấp "..level) return end
                  self.CurrentNpc=findGiver(q)
                  self.Selected,self.CurrentLevel,self.CurrentQuestId=q,q.index,q.id
                  self.CurrentQuests=self.Quests[q.id]
                  self.LastRefreshLevel=level
                  ScriptStorage.PlayerData.Level=level
                  ScriptStorage.Task.QuestDebug=q.id.." #"..q.index.." • "..q.mob
                end
                function QuestController:GetCurrentQuest()
                  local level=tonumber(GetLiveLevel())
                  if not level or level<1 then return end
                  if self.LastRefreshLevel~=level or not self.CurrentNpc then
                    if (self.Selected and self.LastRefreshLevel~=level) or os.clock()>=(self.NextLookup or 0) then self:RefreshQuest() end
                  end
                  local q=self.Selected
                  if q and self.LastRefreshLevel==level then return q.mob,self.CurrentNpc,q.id,q.index,q.title end
                end
              end

              QuestController.GetNextQuestId = function(arg, arg2)
                local v16 = arg2 or GetLiveLevel()
                local v17 = nil
                local huge = math.huge
                local str4 = "n/a"

                for k, v18 in pairs(QuestController.Quests) do
                  if not QuestController.BlacklistedQuestIds[k] then
                    if v18[1] then
                      if v16 < v18[1].LevelReq then
                        if v18[1].LevelReq < huge then
                          huge = v18[1].LevelReq
                          str4 = k
                        end
                      end
                    end
                  end
                end

                return str4, huge
              end

              QuestController.IsUnderWaterQuest = function(arg)
                local v16 = GetLiveLevel()

                if arg.CurrentQuestId then
                  if arg.LastRefreshLevel then
                    if math.abs(v16 - arg.LastRefreshLevel) >= 1 then
                      pcall(function()
                        arg:RefreshQuest()
                      end)
                    end
                  else
                    pcall(function()
                      arg:RefreshQuest()
                    end)

                    return questAllowMap[tostring(arg.CurrentQuestId)] == true
                  end
                else
                  pcall(function()
                    arg:RefreshQuest()
                  end)

                  return questAllowMap[tostring(arg.CurrentQuestId)] == true
                end

                return questAllowMap[tostring(arg.CurrentQuestId)] == true
              end

              QuestController.MarkAsCompleted = function(self)
                self.LastRefreshLevel = nil
                self.NextLookup = 0
              end

              QuestController.AbandonQuest = function()
                local ok, result = pcall(function()
                  return Remotes.CommF_:InvokeServer("AbandonQuest")
                end)
                return ok, result
              end

              local function normalizeQuestTarget(name)
                local normalized = tostring(name or ""):gsub("<[^>]+>", ""):lower()
                normalized = normalized:gsub("^%s*defeat%s+", ""):gsub("^%d+%s+", "")
                normalized = normalized:gsub("%s*%[%s*[Ll]v[^%]]*%]", ""):gsub("%s*%d+%s*/%s*%d+%s*$", "")
                normalized = normalized:gsub("%s*%b()", "")
                normalized = normalized:gsub("military%s+", "mil. ")
                normalized = normalized:gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1")
                return normalized
              end

              questTargetMatches = function(currentTarget, expectedTarget)
                local current = normalizeQuestTarget(currentTarget)
                local expected = normalizeQuestTarget(expectedTarget)
                if current == "" or expected == "" then
                  return false
                end
                if current == expected then
                  return true
                end
                if current == (expected .. "s") or expected == (current .. "s") then
                  return true
                end
                return false
              end

              local function getCurrentClaimQuest()
                local playerGui = game.Players.LocalPlayer:FindFirstChild("PlayerGui")
                -- RealKid/Banana both expose the authoritative quest through GuideData.
                local guideModule = game:GetService("ReplicatedStorage"):FindFirstChild("GuideModule")
                local guideData = guideModule and guideModule:FindFirstChild("GuideData")
                if guideData then
                  local ok, guide = pcall(require, guideData)
                  local questData = ok and guide and guide.Data and guide.Data.QuestData
                  local info = questData and questData.Info
                  if info and type(info.Task)=="table" then
                    for mobName, required in pairs(info.Task) do
                      return tostring(mobName):gsub("Military ", "Mil. "), tostring(info.CustomTitle or info.Name or ""), tonumber(required)
                    end
                  end
                end

                if not playerGui then
                  return nil, nil
                end

                -- 1. Match RealKid's current HUD quest path.
                local hudRoot = playerGui:FindFirstChild("HUDRoot")
                local hud = hudRoot and hudRoot:FindFirstChild("Root")
                hud = hud and hud:FindFirstChild("HUD")
                local safeArea = hud and hud:FindFirstChild("CoreSafeArea")
                local questWindow = safeArea and safeArea:FindFirstChild("QuestWindow")
                local title1 = questWindow and questWindow:FindFirstChild("Title_1")
                if questWindow and questWindow.Visible and title1 and title1.Visible and title1.Text and title1.Text ~= "" then
                  local rawTitle = tostring(title1.Text)
                  local targetText = rawTitle:match("[Dd]efeat%s*%d*%s*(.-)%s*%b()")
                    or rawTitle:match("[Dd]efeat%s*(.-)$")
                    or rawTitle
                  targetText = targetText:gsub("%s*%b()", ""):gsub("^%s*(.-)%s*$", "%1")
                  if targetText ~= "" then
                    return targetText:gsub("Military ", "Mil. "), rawTitle
                  end
                end

                -- 2. Check TrackedQuestFrame.
                local trackedQuestFrame = playerGui:FindFirstChild("TrackedQuestFrame")
                if trackedQuestFrame and ((trackedQuestFrame:IsA("ScreenGui") and trackedQuestFrame.Enabled) or (trackedQuestFrame:IsA("GuiObject") and trackedQuestFrame.Visible)) and trackedQuestFrame:FindFirstChild("Frame") and trackedQuestFrame.Frame.Visible then
                  local frame = trackedQuestFrame.Frame
                  local headerContainer = frame:FindFirstChild("header")
                  local headerLabel = headerContainer and headerContainer:FindFirstChild("textLabel")
                  local headerText = nil
                  if headerLabel then
                    local innerLabel = headerLabel:FindFirstChild("textLabel")
                    headerText = (innerLabel and innerLabel.Text) or headerLabel.Text
                  end

                  local descLabel = frame:FindFirstChild("description")
                  local descText = (descLabel and descLabel.Text ~= "" and descLabel.Text) or nil

                  local targetText = descText
                  if not targetText and headerText then
                    targetText = headerText:match("[Dd]efeat%s*%d*%s*(.-)$") or headerText:match("[Dd]efeat%s*(.-)$") or headerText
                  end

                  if targetText and targetText ~= "" then
                    local cleanName = targetText:gsub("%s*%b()", ""):gsub("^%s*(.-)%s*$", "%1")
                    local formattedName = string.gsub(cleanName, "Military ", "Mil. ")
                    return formattedName, descText or headerText or cleanName
                  end
                end

                -- 3. Check Main.Quest.
                local mainGui = playerGui:FindFirstChild("Main")
                if mainGui then
                  local quest = mainGui:FindFirstChild("Quest")
                  if quest and quest.Visible and quest:FindFirstChild("Container") then
                    local questTitle = quest.Container:FindFirstChild("QuestTitle")
                    local title = questTitle and questTitle:FindFirstChild("Title")
                    local titleText = title and title.Text
                    if titleText and titleText ~= "" and titleText ~= "QUEST" then
                      local mobName = titleText:gsub("%s*[Dd]efeat%s*(%d*)%s*(.-)%s*%b()", "%2")
                      if mobName == titleText then mobName = titleText:match("[Dd]efeat%s*%d*%s*(.+)$") end
                      if mobName and mobName ~= "" and mobName ~= titleText then
                        local formattedName = string.gsub(mobName, "Military ", "Mil. ")
                        return formattedName, titleText
                      end
                    end
                  end
                end

                return nil, nil
              end

              QuestController.GetCurrentClaimQuest = getCurrentClaimQuest

              local function getExpectedQuestTarget(questId, questIndex)
                local family = QuestController.Quests[questId]
                local index = tonumber(questIndex)
                local quest = family and index and family[index]
                if not quest or not quest.Task then
                  return nil
                end

                for mobName in pairs(quest.Task) do
                  return tostring(mobName):gsub("Military ", "Mil. ")
                end

                return nil
              end

              QuestController.StartQuest = function(arg, arg2)
                local result
                local expectedTarget = getExpectedQuestTarget(arg, arg2)
                if arg == "BartiloQuest" then expectedTarget = "Swan Pirate" end
                if expectedTarget then
                  local currentTarget = getCurrentClaimQuest()
                  if currentTarget and questTargetMatches(currentTarget, expectedTarget) then
                    return nil, true
                  end
                  if currentTarget then
                    QuestController.AbandonQuest()
                    task.wait(0.35)
                  end
                end
                for attempt = 1, 3 do
                  local ok, response = pcall(function()
                    return Remotes.CommF_:InvokeServer("StartQuest", arg, arg2)
                  end)
                  if ok then
                    result = response
                  end

                  task.wait(0.35)
                  local claimedTarget = getCurrentClaimQuest()
                  if claimedTarget then
                    if expectedTarget and questTargetMatches(claimedTarget, expectedTarget) then
                      return result, true
                    elseif not expectedTarget then
                      return result, false
                    end

                    if arg == "BartiloQuest" then return result, false end
                    -- Banana abandons a stale claim before retrying the requested quest.
                    QuestController.AbandonQuest()
                    task.wait(0.35)
                  end
                end
                return result, false
              end
            end

            ScriptStorage.MobRegions = {}
            ScriptStorage.SpecialClusterMobs = {["Dangerous Prisoner"] = true, Gladiator = true, Raider = true, Mercenary = true}

            do
              local function fn30(arg)
                if not arg then return end
                for _, child in ipairs(arg:GetChildren()) do
                  local cFrame
                  if child:IsA("BasePart") then
                    cFrame = child.CFrame
                  elseif child:IsA("Model") then
                    cFrame = safeInstanceCFrame(child)
                  end
                  if cFrame then
                    local str4 = tostring(child.Name)
                    ScriptStorage.MobRegions[str4] = ScriptStorage.MobRegions[str4] or {}
                    table.insert(ScriptStorage.MobRegions[str4], cFrame)
                    local str5 = str4:gsub("%s*%[.-%]", ""):gsub("%s+$", "")
                    if str5 ~= str4 and str5 ~= "" then
                      ScriptStorage.MobRegions[str5] = ScriptStorage.MobRegions[str5] or {}
                      table.insert(ScriptStorage.MobRegions[str5], cFrame)
                    end
                  end
                end
              end

              fn30(game:GetService("ReplicatedStorage"):FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder"))
              local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
              worldOrigin = worldOrigin and workspace._WorldOrigin:FindFirstChild("EnemySpawns")
              fn30(worldOrigin)
            end

            do
              local function fn30(arg)
                if arg:find("Part") then
                  return
                end

                if arg:find("Root") then
                  return
                end
                local v16 = ScriptStorage.MobRegions[arg]

                if v16 then
                  if #v16 < 4 then
                    return
                  end
                  local v17 = v16[1]
                  local huge = math.huge

                  for _, v18 in ipairs(v16) do
                    local position

                    if typeof(v18) == "CFrame" then
                      position = v18.Position or v18
                    else
                      position = v18
                    end

                    local v19, v20, v22 = ipairs(v16)
                    local n5 = 0

                    for _, v23 in ipairs(v16) do
                      local position2

                      if typeof(v23) == "CFrame" then
                        position2 = v23.Position or v23
                      else
                        position2 = v23
                      end

                      n5 += (position - position2).Magnitude
                    end

                    if n5 < huge then
                      huge = n5
                      v17 = position
                    end
                  end

                  local n5 = 0
                  local n6 = 0

                  for _, v18 in ipairs(v16) do
                    local position

                    if typeof(v18) == "CFrame" then
                      position = v18.Position or v18
                    else
                      position = v18
                    end

                    local magnitude = (position - v17).Magnitude

                    if n5 < magnitude then
                      n5 = magnitude

                      if magnitude > 350 then
                        n6 += 1
                      end
                    elseif magnitude > 350 then
                      n6 += 1
                    end
                  end

                  if n6 >= 2 then
                    if n5 > 350 then
                      ScriptStorage.SpecialClusterMobs[arg] = true
                      return
                    end
                  end

                  return
                end
              end

              for k, mobRegion in pairs(ScriptStorage.MobRegions) do
                local v16 = mobRegion[1]

                if v16 then
                  local y = ((typeof(v16) == "CFrame") and v16.Position.Y) or ((typeof(v16) == "Vector3") and v16.Y)

                  if y and (y > -500) then
                    fn30(k)
                  end
                else
                  fn30(k)
                end
              end
            end

            TweenController = {}
            local tweenTargetInstance
            tweenTargetInstance = nil
            local n5
            n5 = 0
            TweenController.HeartbeatConn = nil
            TweenController.Playing = false
            TweenController.Hovering = false
            TweenController.HoverCFrame = nil
            TweenController.CollisionPrepared = false
            TweenController.CollisionCharacter = nil
            TweenController.CollisionConnection = nil
            TweenController.CollisionParts = {}
            local prepareNoclip, calculateTweenSpeed
            local speedSlowUntilTick = 0

            prepareNoclip = function()
              local character = LocalPlayer.Character

              if character then
                if TweenController.CollisionCharacter ~= character then
                  if TweenController.CollisionConnection then
                    TweenController.CollisionConnection:Disconnect()
                  end

                  TweenController.CollisionCharacter = character
                  TweenController.CollisionPrepared = false
                  table.clear(TweenController.CollisionParts)
                  local descendantAdded = character.DescendantAdded
                  local connect = descendantAdded.Connect

                  local function fn33(arg)
                    if arg:IsA("BasePart") then
                      table.insert(TweenController.CollisionParts, arg)
                      if TweenController.CollisionPrepared then
                        arg.CanCollide = false
                        return
                      end
                    end
                  end

                  TweenController.CollisionConnection = connect(descendantAdded, fn33)
                end

                if TweenController.CollisionPrepared then
                  return
                end
                TweenController.CollisionPrepared = true
                table.clear(TweenController.CollisionParts)

                for _, descendant in ipairs(character:GetDescendants()) do
                  if descendant:IsA("BasePart") then
                    table.insert(TweenController.CollisionParts, descendant)
                    descendant.CanCollide = false
                  end
                end

                return
              end
            end

            stopTween = function(arg)
              if TweenController.HeartbeatConn then
                pcall(function()
                  TweenController.HeartbeatConn:Disconnect()
                end)

                TweenController.HeartbeatConn = nil
              end

              TweenController.Playing = false

              if not arg then
                TweenController.Hovering = false
                TweenController.HoverCFrame = nil
              end

              if LocalPlayer.Character then
                local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                if humanoid then
                  humanoid.AutoRotate = true
                end
              end

              if TweenInstance then
                pcall(function()
                  TweenInstance:Cancel()
                  TweenInstance:Destroy()
                end)

                TweenInstance = nil
                return
              end
            end

            TweenController.Stop = stopTween

            calculateTweenSpeed = function(currentPos, targetPos, moveDirection)
              local nowClock = os.clock()

              if targetPos and moveDirection then
                if (targetPos - currentPos):Dot(moveDirection) > 8 then
                  speedSlowUntilTick = nowClock + 5
                end
              end

              if nowClock < speedSlowUntilTick then
                return 220
              end
              return 300
            end

            do
              local connection2 = nil

              local function fn33()
                if connection2 then
                  return
                end

                connection2 = Services.RunService.Stepped:Connect(function()
                  if LocalPlayer.Character then
                    local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      if not TweenController.Playing then
                        if not TweenController.Hovering then
                          return
                        end
                      end

                      humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                      humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

                      if TweenController.Hovering then
                        if TweenController.HoverCFrame then
                          if not TweenController.Playing then
                            humanoidRootPart.CFrame = TweenController.HoverCFrame
                          end
                        end
                      end

                      for i = #TweenController.CollisionParts, 1, -1 do
                        local v17 = TweenController.CollisionParts[i]

                        if v17 then
                          if v17.Parent then
                            if v17.CanCollide then
                              v17.CanCollide = false
                            end
                          else
                            table.remove(TweenController.CollisionParts, i)
                          end
                        else
                          table.remove(TweenController.CollisionParts, i)
                        end
                      end

                      return
                    end

                    return
                  end
                end)
              end

              fn33()

              TweenController.Update = function()
                local character = LocalPlayer.Character
                local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
                if not humanoidRootPart then return end
                HumanoidRootPart = humanoidRootPart

                if CaculateDistance(humanoidRootPart.CFrame) > 250 then
                  stopTween()
                  TweenDebounce = true
                  humanoidRootPart.CFrame = HumanoidRootPart.CFrame
                  TweenDebounce = false
                end

                HumanoidRootPart.CFrame = humanoidRootPart.CFrame + Vector3.new(0, 3, 0)
              end

              TweenController.Tween2 = function(arg, arg2)
                if TweenInstance2 then
                  pcall(function()
                    TweenInstance2:Cancel()
                    TweenInstance2:Destroy()
                  end)

                  TweenInstance2 = nil
                end

                TweenInstance2 = Services.TweenService:Create(arg, TweenInfo.new(CaculateDistance(arg.CFrame, arg2) / 50, Enum.EasingStyle.Linear), {CFrame = ConvertTo(CFrame, arg2) - Vector3.new(0, 0, 0)})
                TweenInstance2:Play()
              end

              local function clearGhost()
                stopTween(false)
                tweenTargetInstance = nil
                TweenController.CollisionPrepared = false
                local character = LocalPlayer.Character

                if character then
                  local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    local muse = humanoidRootPart:FindFirstChild("muse")

                    if muse then
                      muse:Destroy()
                    end

                    humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                  end

                  local head = character:FindFirstChild("Head")

                  if head then
                    local muse = head:FindFirstChild("muse")

                    if muse then
                      muse:Destroy()
                    end
                  end

                  local humanoid = character:FindFirstChildOfClass("Humanoid")

                  if humanoid then
                    pcall(function()
                      humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end)
                  end

                  for _, child in ipairs(character:GetChildren()) do
                    if child:IsA("BasePart") then
                      if child.Name ~= "HumanoidRootPart" then
                        if child.Name:find("Torso") then
                          child.CanCollide = true
                        end
                      else
                        child.CanCollide = true
                      end
                    end
                  end

                  return
                end
              end

              TweenController.ClearGhost = clearGhost

              LocalPlayer.CharacterAdded:Connect(function(character)
                TweenController.ClearGhost()
                fn33()

                task.spawn(function()
                  local humanoid = character:WaitForChild("Humanoid", 4)
                  local humanoidRootPart = character:WaitForChild("HumanoidRootPart", 4)

                  if humanoid then
                    if humanoidRootPart then
                      local deadline = os.clock() + 10
                      while humanoid.Health <= 0 do
                        if character ~= LocalPlayer.Character or os.clock() >= deadline or _G.Stop then return end
                        task.wait(0.15)
                      end

                      task.wait(0.15)
                      if RefreshTasksData then
                        pcall(RefreshTasksData)
                        return
                      end
                    end
                  end
                end)
              end)
            end

            GetBypassSpawn = function(arg)
              local character = LocalPlayer.Character
              if not character or not character:FindFirstChild("HumanoidRootPart") then
                warn("No character/HRP found")
                return nil, math.huge
              end
              local position = character.HumanoidRootPart.Position
              local magnitude = (arg - position).Magnitude
              if magnitude < 3000 then
                warn("Distance to target < 3000, no bypass needed")
                return nil, math.huge
              end
              local v17 = (getBypassSpawn and getBypassSpawn()) or v15
              if not v17 then
                warn(" Spawns folder not found")
                return nil, math.huge
              end
              local attribute = character:GetAttribute("SpawnPoint")
              local huge = math.huge
              local v18 = nil

              for _, child in ipairs(v17:GetChildren()) do
                local part2 = (child:FindFirstChild("Part") or child:FindFirstChildWhichIsA("BasePart")) or (child:IsA("BasePart") and child)

                if part2 then
                  local magnitude2 = (part2.Position - position).Magnitude
                  local magnitude3 = (part2.Position - arg).Magnitude

                  if (((magnitude2 <= 10000) and (magnitude3 < magnitude)) and (child.Name ~= attribute)) and (magnitude3 < huge) then
                    huge = magnitude3
                    v18 = child
                  end
                end
              end

              if not v18 then
                warn("No spawn satisfies conditions")
              end

              return v18, huge
            end

            local fn33

            do
              local function fn34(arg)
                if arg then
                  local part2 = arg:FindFirstChild("Part")
                  if part2 then
                    return part2
                  end
                  return (arg:FindFirstChildWhichIsA("BasePart", true))
                end

                return nil
              end

              local function fn35(arg, arg2)
                if arg then
                  if arg2 then
                    local huge = math.huge

                    for _, descendant in ipairs(arg:GetDescendants()) do
                      if descendant:IsA("BasePart") then
                        huge = math.min(huge, (descendant.Position - arg2).Magnitude)
                      end
                    end

                    return huge
                  end

                  return math.huge
                end

                return math.huge
              end

              fn33 = function(arg)
                if arg then
                  local itemRequired = arg.item_required

                  if not itemRequired then
                    itemRequired = arg.time_required
                    if not itemRequired then
                      return true
                    end
                  end

                  local flag6 = ScriptStorage.Backpack[itemRequired] ~= nil

                  if not flag6 then
                    flag6 = ScriptStorage.Tools[itemRequired] ~= nil

                    if not flag6 then
                      if LocalPlayer.Character then
                        flag6 = LocalPlayer.Character:FindFirstChild(itemRequired) ~= nil

                        if not flag6 then
                          flag6 = LocalPlayer.Backpack
                          if flag6 then
                            local backpack = LocalPlayer.Backpack
                            return backpack:FindFirstChild(itemRequired) ~= nil
                          end
                        end
                      else
                        flag6 = LocalPlayer.Backpack
                        if flag6 then
                          return LocalPlayer.Backpack:FindFirstChild(itemRequired) ~= nil
                        end
                      end
                    end
                  end

                  return flag6
                end

                return false
              end

              local function fn36(arg, arg2)
                if arg then
                  if arg2 then
                    if arg.spawn_groups then
                      for _, spawnGroup in ipairs(arg.spawn_groups) do
                        if spawnGroup ~= arg2 then
                          continue
                        end
                        return true
                      end

                      return false
                    end

                    return false
                  end

                  return false
                end

                return false
              end

              local function fn37(arg, arg2, arg3)
                if arg then
                  if arg2 then
                    local magnitude = (arg.pos - arg2).Magnitude
                    local v17, v18

                    if arg.spawn_groups then
                      if v15 then
                        for _, spawnGroup in ipairs(arg.spawn_groups) do
                          magnitude = math.min(magnitude, fn35(v15:FindFirstChild(spawnGroup), arg2))
                        end

                        if arg3 then
                          if fn36(arg, arg3.Name) then
                            v17 = fn34
                            v18 = fn34(arg3)
                            if v18 then
                              return (math.min(magnitude, (arg.pos - v18.Position).Magnitude))
                            end
                          end
                        end
                      elseif arg3 then
                        if fn36(arg, arg3.Name) then
                          v17 = fn34
                          v18 = fn34(arg3)
                          if v18 then
                            return (math.min(magnitude, (arg.pos - v18.Position).Magnitude))
                          end
                        end
                      end
                    elseif arg3 then
                      if fn36(arg, arg3.Name) then
                        v17 = fn34
                        v18 = fn34(arg3)
                        if v18 then
                          return (math.min(magnitude, (arg.pos - v18.Position).Magnitude))
                        end
                      end
                    end

                    return magnitude
                  end

                  return math.huge
                end

                return math.huge
              end

              GetSea3EntranceCandidate = function(arg, arg2, arg3)
                if SeaIndex ~= 3 then
                  return nil, math.huge
                end

                if arg then
                  local character = LocalPlayer.Character

                  if character then
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      local magnitude = (arg - humanoidRootPart.Position).Magnitude
                      local n7 = math.min(magnitude, arg3 or math.huge)
                      local v17 = nil
                      local v18 = nil

                      for _, v19 in pairs(Sea3Entrances) do
                        if v19.verified then
                          if fn33(v19) then
                            local magnitude2 = (v19.pos - humanoidRootPart.Position).Magnitude
                            local v20 = fn37(v19, arg, arg2)

                            if magnitude2 >= 450 then
                              if v20 < (n7 - 300) then
                                if v20 < (magnitude - 500) then
                                  if v17 then
                                    if v20 < v17 then
                                      v17 = v20
                                      v18 = v19
                                    end
                                  else
                                    v17 = v20
                                    v18 = v19
                                  end
                                end
                              end
                            end
                          end
                        end
                      end

                      if v18 then
                        return v18, v17
                      end
                      return nil, math.huge
                    end
                  end

                  return nil, math.huge
                end

                return nil, math.huge
              end
            end

            local n7
            n7 = 0
            local safeInvokeRemote, trySubmarineTravel, isSubmergedPos

            do
              local v17 = nil

              safeInvokeRemote = function(arg, arg2, ...)
                if not arg then
                  return false
                end
                local tbl9 = {...}
                local flag6 = false
                local flag7 = false
                local v18 = nil

                task.spawn(function()
                  local ok, result = pcall(function()
                    return arg:InvokeServer(table.unpack(tbl9))
                  end)

                  flag7 = ok
                  v18 = result
                  flag6 = true
                end)

                local now5 = os.clock()

                while not flag6 do
                  local n8 = os.clock() - now5

                  if arg2 then
                    if n8 < arg2 then
                      task.wait()
                      continue
                    end
                  elseif n8 < 3 then
                    task.wait()
                    continue
                  end

                  break
                end

                return flag6 and flag7, v18
              end

              local function fn37(arg)
                local Net

                pcall(function()
                  Net = require(game.ReplicatedStorage.Modules.Net)
                end)

                local modules

                if Net then
                  modules = Net:RemoteFunction(arg)

                  if not modules then
                    modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")

                    if modules then
                      modules = game.ReplicatedStorage.Modules:FindFirstChild("Net")
                      if modules then
                        return (modules:FindFirstChild("RF/" .. arg))
                      end
                    end
                  end
                else
                  modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")

                  if modules then
                    modules = game.ReplicatedStorage.Modules:FindFirstChild("Net")
                    if modules then
                      return (modules:FindFirstChild("RF/" .. arg))
                    end
                  end
                end

                return modules
              end

              local function fn38(arg)
                local SubmarineTransportation = fn37("SubmarineTransportation")

                if SubmarineTransportation then
                  local getAvailableLocations, v18 = safeInvokeRemote(SubmarineTransportation, 4, "GetAvailableLocations")

                  if getAvailableLocations then
                    if v18 ~= -1 then
                      if typeof(v18) ~= "table" then
                        return false
                      end

                      if typeof(arg) == "CFrame" then
                        arg = arg.Position or arg
                      end

                      local v19, v20, v22 = ipairs(v18)
                      local huge = math.huge
                      local v23 = nil

                      for _, v24 in v19, v20, v22 do
                        local endLocation = v24 and v24.EndLocation
                        local position

                        if typeof(endLocation) == "CFrame" then
                          position = endLocation.Position or endLocation
                        else
                          position = endLocation
                        end

                        if typeof(position) == "Vector3" then
                          local magnitude

                          if arg then
                            magnitude = (position - arg).Magnitude

                            if not magnitude then
                              magnitude = math.huge
                            end
                          else
                            magnitude = math.huge
                          end

                          if magnitude < huge then
                            huge = magnitude
                            v23 = v24
                          end
                        end
                      end

                      if v23 then
                        local initiateTeleport, v24 = safeInvokeRemote(SubmarineTransportation, 4, "InitiateTeleport", v23.Name)

                        if initiateTeleport then
                          if typeof(v24) == "table" then
                            return true
                          end
                        end
                      end

                      local initiateTeleport, v24 = safeInvokeRemote(SubmarineTransportation, 4, "InitiateTeleport", "Tiki Outpost")

                      if initiateTeleport then
                        if typeof(v24) == "table" then
                          return true
                        end
                      end

                      return false
                    end

                    return false
                  end

                  return false
                end

                return false
              end

              trySubmarineTravel = function(arg)
                if SeaIndex ~= 3 then
                  return false
                end

                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  local v18 = normQuestName(arg)

                  if v18 ~= stripQuestSpaces() then
                    if v18 then
                      SetTask("MainTask", "Level Farming | Under Water | Entering Submerged")
                      if CaculateDistance(cframe) >= 8 then
                        TweenController.Create(cframe)
                        return true
                      end
                      local modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")

                      if modules then
                        local net = modules:FindFirstChild("Net")

                        if net then
                          local rfSubmarineWorkerSpeak = net:FindFirstChild("RF/SubmarineWorkerSpeak")

                          if rfSubmarineWorkerSpeak then
                            if n4 <= os.clock() then
                              n4 = os.clock() + 5

                              pcall(function()
                                rfSubmarineWorkerSpeak:InvokeServer("TravelToSubmergedIsland")
                              end)

                              pcall(function()
                                Remotes.CommF_:InvokeServer("SetLastSpawnPoint", "SubmergedIsland")
                              end)

                              stopTween(false)
                              return true
                            end
                          end
                        end
                      end

                      return true
                    end

                    SetTask("MainTask", "Level Farming | Under Water | Leaving Submerged")
                    local submarineWorker2 = matchQuestTitle("Submarine Worker2", cframe2)
                    if CaculateDistance(submarineWorker2) > 25 then
                      TweenController.Create(submarineWorker2 + Vector3.new(0, 5, 3))
                      return true
                    end

                    if stripQuestSpaces() then
                      local v19 = fn38(arg)
                      task.wait(2)

                      if stripQuestSpaces() then
                        local v20 = fn38(arg)

                        if not v19 then
                          if not v20 then
                            SetTask("MainTask", "Submerged | Surface travel unavailable or in combat")
                            return true
                          end
                        end
                      end
                    end

                    return true
                  end

                  return false
                end

                return false
              end

              local function fn39(arg)
                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  local flag6 = arg.X > 50000
                  if flag6 then
                    return arg.X < 70000
                  end
                  return flag6
                end

                return false
              end

              local function fn40()
                if LocalPlayer.Character then
                  local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    local v18 = fn39(humanoidRootPart.Position)
                    if v18 then
                      return v18
                    end
                  end
                end

                return false
              end

              local cframe3 = CFrame.new(4050.31, 5, -1814.12)
              local cframe4 = CFrame.new(61170.05, 5, 1952.83)
              local cframe5 = CFrame.new(61726.28, 528, -1559.27)

              local function fn41(arg, arg2)
                if arg then
                  if arg2 then
                    pcall(function()
                      if typeof(firetouchinterest) ~= "function" then
                        return
                      end
                      firetouchinterest(arg, arg2, 0)
                      firetouchinterest(arg, arg2, 1)
                    end)

                    pcall(function()
                      if typeof(firesignal) ~= "function" then
                        return
                      end
                      firesignal(arg2.Touched, arg)
                    end)

                    pcall(function()
                      if typeof(getconnections) ~= "function" then
                        return
                      end

                      for _, v18 in ipairs(getconnections(arg2.Touched)) do
                        if v18.Function then
                          v18.Function(arg)
                        else
                          v18:Fire(arg)
                        end
                      end
                    end)

                    return
                  end
                end
              end

              local function fn42(arg)
                if SeaIndex ~= 1 then
                  return false
                end

                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  local v18 = fn39(arg)
                  if v18 == fn40() then
                    return false
                  end

                  if LocalPlayer.Character then
                    local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      if v18 then
                        SetTask("MainTask", "Entering Underwater Island (Whirlpool)")
                        if (humanoidRootPart.Position - cframe3.Position).Magnitude > 25 then
                          TweenController.Create(cframe3)
                          return true
                        end
                        fn41(humanoidRootPart, workspace.Map:FindFirstChild("TeleportSpawn") and workspace.Map.TeleportSpawn:FindFirstChild("Entrance"))

                        pcall(function()
                          Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(61163.8515625, 11.75, 1819.780029296875))
                        end)

                        task.wait(1.5)
                        return true
                      end

                      SetTask("MainTask", "Leaving Underwater Island")

                      if humanoidRootPart.Position.Y > 300 then
                        if humanoidRootPart.Position.X > 61500 then
                          if (humanoidRootPart.Position - cframe5.Position).Magnitude > 25 then
                            TweenController.Create(cframe5)
                            return true
                          end
                          fn41(humanoidRootPart, (workspace.Map:FindFirstChild("Fishmen") and workspace.Map.Fishmen:FindFirstChild("FishmanCavern")) and workspace.Map.Fishmen.FishmanCavern:FindFirstChild("Entrance"))
                          task.wait(1.5)
                          return true
                        end
                      end

                      if (humanoidRootPart.Position - cframe4.Position).Magnitude > 25 then
                        TweenController.Create(cframe4)
                        return true
                      end
                      fn41(humanoidRootPart, workspace.Map:FindFirstChild("TeleportSpawn") and workspace.Map.TeleportSpawn:FindFirstChild("Exit"))

                      pcall(function()
                        Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(3864.679931640625, 6.74, -1926.2099609375))
                      end)

                      task.wait(1.5)
                      return true
                    end
                  end

                  return false
                end

                return false
              end

              local function fn43(arg)
                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  local flag6 = arg.Y > 3000

                  if flag6 then
                    flag6 = arg.X < -5000
                    if flag6 then
                      return arg.X > -9000
                    end
                  end

                  return flag6
                end

                return false
              end

              local function fn44()
                if LocalPlayer.Character then
                  local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    local v18 = fn43(humanoidRootPart.Position)
                    if v18 then
                      return v18
                    end
                  end
                end

                return false
              end

              CFrame.new(-4208.15, 1089.88, -373.05)
              CFrame.new(-6022.23, 5470.49, 2217.33)

              local function fn45(arg)
                if SeaIndex ~= 1 then
                  return false
                end

                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  local v18 = fn43(arg)

                  if v18 ~= fn44() then
                    if LocalPlayer.Character then
                      if LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                        if v18 then
                          SetTask("MainTask", "Entering Upper Skylands")
                          TweenController.Create(CFrame.new(arg), true)
                          return true
                        end

                        SetTask("MainTask", "Leaving Upper Skylands")
                        TweenController.Create(CFrame.new(arg), true)
                        return true
                      end

                      return false
                    end

                    return false
                  end

                  return false
                end

                return false
              end

              isSubmergedPos = function(arg)
                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  local flag6 = arg.Z > 25000

                  if flag6 then
                    flag6 = arg.X > -2000
                    if flag6 then
                      return arg.X < 3000
                    end
                  end

                  return flag6
                end

                return false
              end

              local cframe6 = CFrame.new(-6496.89, 89.03, -116.51)
              local cframe7 = CFrame.new(920.48, 154.9, 32838.96)

              local function fn46(arg)
                if typeof(arg) == "CFrame" then
                  arg = arg.Position or arg
                end

                if typeof(arg) ~= "Vector3" then
                  return false
                end

                if workspace:FindFirstChild("Map") then
                  local ghostShipInterior = workspace.Map:FindFirstChild("GhostShipInterior")

                  if ghostShipInterior then
                    if ghostShipInterior:IsA("Model") then
                      local ok, result, result2 = pcall(function()
                        return ghostShipInterior:GetBoundingBox()
                      end)

                      if ok then
                        local v18 = result:PointToObjectSpace(arg)
                        local n8 = (result2.X / 2) + 60
                        local flag6 = math.abs(v18.X) <= n8

                        if flag6 then
                          local n9 = (result2.Y / 2) + 60
                          flag6 = math.abs(v18.Y) <= n9
                          if flag6 then
                            local n10 = (result2.Z / 2) + 60
                            return math.abs(v18.Z) <= n10
                          end
                        end

                        return flag6
                      end
                    end
                  end
                end

                return (arg - cframe7.Position).Magnitude <= 1000
              end

              local function fn47(arg)
                if SeaIndex ~= 2 then
                  return false
                end

                if arg then
                  if typeof(arg) == "CFrame" then
                    arg = arg.Position or arg
                  end

                  if LocalPlayer.Character then
                    local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      local v18 = fn46(arg)

                      if v18 ~= fn46(humanoidRootPart.Position) then
                        if v18 then
                          SetTask("MainTask", "Entering Cursed Ship")
                          if (humanoidRootPart.Position - cframe6.Position).Magnitude > 25 then
                            TweenController.Create(cframe6)
                            return true
                          end
                          fn41(humanoidRootPart, workspace.Map:FindFirstChild("GhostShip") and workspace.Map.GhostShip:FindFirstChild("Teleport"))

                          pcall(function()
                            Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(923.2100219726562, 126.97000122070312, 32852.828125))
                          end)

                          task.wait(1.5)
                          return true
                        end

                        SetTask("MainTask", "Leaving Cursed Ship")
                        if (humanoidRootPart.Position - cframe7.Position).Magnitude > 25 then
                          TweenController.Create(cframe7)
                          return true
                        end
                        fn41(humanoidRootPart, workspace.Map:FindFirstChild("GhostShipInterior") and workspace.Map.GhostShipInterior:FindFirstChild("Teleport"))

                        pcall(function()
                          Remotes.CommF_:InvokeServer("requestEntrance", Vector3.new(-6508.5498046875, 89.02999877929688, -132.83999633789062))
                        end)

                        task.wait(1.5)
                        return true
                      end

                      return false
                    end
                  end

                  return false
                end

                return false
              end

              GetSea3DirectEntrance = function(arg)
                if SeaIndex ~= 3 then
                  return nil
                end

                if arg then
                  if normQuestName(arg) then
                    return nil
                  end

                  if stripQuestSpaces() then
                    return nil
                  end
                  local character = LocalPlayer.Character

                  if character then
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      local magnitude = (arg - humanoidRootPart.Position).Magnitude
                      local v18 = nil
                      local v19 = nil

                      for _, v20 in pairs(Sea3Entrances) do
                        local directRadius = v20.direct_radius

                        if v20.verified then
                          if directRadius then
                            if fn33(v20) then
                              local magnitude2 = (arg - v20.pos).Magnitude
                              local magnitude3 = (v20.pos - humanoidRootPart.Position).Magnitude

                              if magnitude2 <= directRadius then
                                if magnitude3 >= 450 then
                                  if magnitude > 3000 then
                                    if v18 then
                                      if magnitude2 < v18 then
                                        v18 = magnitude2
                                        v19 = v20
                                      end
                                    else
                                      v18 = magnitude2
                                      v19 = v20
                                    end
                                  end
                                end
                              end
                            end
                          end
                        end
                      end

                      return v19
                    end
                  end

                  return nil
                end

                return nil
              end

              TrySea3DirectEntrance = function(arg)
                local v18 = GetSea3DirectEntrance(arg)
                if not v18 then
                  return false
                end
                local str4 = tostring(v18.island or v18.pos)

                if v17 == str4 then
                  if (os.clock() - n7) < 1.5 then
                    return true
                  end
                end

                if LocalPlayer.Character then
                  local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    local magnitude = (arg - humanoidRootPart.Position).Magnitude
                    local magnitude2 = (v18.pos - humanoidRootPart.Position).Magnitude

                    local ok = pcall(function()
                      Remotes.CommF_:InvokeServer("requestEntrance", v18.pos)
                    end)

                    task.wait(0.25)
                    local character = LocalPlayer.Character

                    if character then
                      character = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                      if ok then
                        n7 = os.clock()
                        v17 = str4
                        warn("requestEntrance direct -> " .. str4)
                        return true
                      end
                    elseif ok then
                      n7 = os.clock()
                      v17 = str4
                      warn("requestEntrance direct -> " .. str4)
                      return true
                    end

                    if character then
                      local magnitude3 = (arg - character.Position).Magnitude

                      if (v18.pos - character.Position).Magnitude >= math.min(magnitude2 - 250, 650) then
                        if magnitude3 >= (magnitude - 250) then
                          warn("requestEntrance direct failed -> " .. str4)
                          return false
                        end
                      end

                      n7 = os.clock()
                      v17 = str4
                      warn("requestEntrance direct -> " .. str4)
                      return true
                    end

                    warn("requestEntrance direct failed -> " .. str4)
                    return false
                  end
                end

                return false
              end

              TrySea3EntranceBridge = function(arg, arg2, arg3)
                if normQuestName(arg) then
                  return false
                end

                if stripQuestSpaces() then
                  return false
                end
                local v18 = GetSea3EntranceCandidate(arg, arg2, arg3)
                if not v18 then
                  return false
                end
                local magnitude

                if LocalPlayer.Character then
                  local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    magnitude = (arg - humanoidRootPart.Position).Magnitude or math.huge
                  else
                    magnitude = math.huge
                  end
                else
                  magnitude = math.huge
                end

                local ok = pcall(function()
                  Remotes.CommF_:InvokeServer("requestEntrance", v18.pos)
                end)

                task.wait(0.25)
                local magnitude2, v19

                if LocalPlayer.Character then
                  local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                  local island, v20, v22, island2

                  if humanoidRootPart then
                    magnitude2 = (arg - humanoidRootPart.Position).Magnitude

                    if not magnitude2 then
                      magnitude2 = math.huge
                    end
                  else
                    magnitude2 = math.huge
                  end

                  if ok then
                    if magnitude2 < (magnitude - 250) then
                      n7 = os.clock()
                      v19 = tostring
                      island = v18.island or v18.pos
                      v17 = v19(island)
                      v20 = warn
                      v22 = tostring
                      island2 = v18.island or v18.pos
                      v20("requestEntrance bridge -> " .. v22(island2))
                      return true
                    end
                  end
                else
                  magnitude2 = math.huge

                  if ok then
                    if magnitude2 < (magnitude - 250) then
                      n7 = os.clock()
                      v19 = tostring
                      v17 = v19(v18.island or v18.pos)
                      warn("requestEntrance bridge -> " .. tostring(v18.island or v18.pos))
                      return true
                    end
                  end
                end

                return false
              end

              GetPortalCandidate = function(arg)
                local v18 = nil
                local n8 = 9000000000
                local v19 = nil

                for _, v20 in ipairs(Portals) do
                  local v22 = CaculateDistance(v20, arg)

                  if v22 < (CaculateDistance(arg) - 300) then
                    if v22 < n8 then
                      n8 = v22
                      v19 = v20
                    end
                  end
                end

                return v19, n8
              end

              GetPortal = function(arg)
                local n8 = 9000000000
                local v18

                for _, v19 in ipairs(Portals) do
                  local v20 = CaculateDistance(v19, arg)

                  if v20 < (CaculateDistance(arg) - 300) then
                    if v20 < n8 then
                      n8 = v20
                      v18 = v19
                    end
                  end
                end

                if v18 then
                  Remotes.CommF_:InvokeServer("requestEntrance", v18)
                  return task.wait()
                end
              end

              TweenController.Create = function(arg, arg2, arg3)
                local v18, v19, v20, v22, character, humanoidRootPart, flag6, position, flag7, muse, head, cframe8, position2, v23, v24, humanoid
                v18 = arg
                v19 = arg2
                v20 = arg3

                if v18 then
                  if not TweenDebounce then
                    if typeof(v18) ~= "CFrame" then
                      v22 = ConvertTo(CFrame, v18)

                      if v22 then
                        v18 = v22
                      end
                    end

                    character = LocalPlayer.Character

                    if character then
                      humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                    else
                      humanoidRootPart = character
                    end

                    if not not humanoidRootPart then
                      flag6 = SeaIndex ~= 1

                      if flag6 then
                        flag6 = CombatController.IsRaidActive()
                      end

                      if typeof(v18) ~= "CFrame" then
                        position = v18
                      else
                        position = v18.Position

                        if not position then
                          position = v18
                        end
                      end

                      flag7 = math.abs(position.X) < 25000

                      if flag7 then
                        flag7 = math.abs(position.Z) < 25000
                      end

                      if flag6 then
                        if flag7 then
                          return
                        end
                      end

                      if TweenController.Playing then
                        if tweenTargetInstance then
                          if (tweenTargetInstance.Position - v18.Position).Magnitude < 8 then
                            return
                          end
                        end
                      end

                      stopTween()
                      tweenTargetInstance = v18
                      n5 = os.clock()
                      muse = humanoidRootPart:FindFirstChild("muse")

                      if not muse then
                        muse = Instance.new("BodyVelocity")
                      end

                      muse.Name = "muse"
                      muse.MaxForce = Vector3.new(0, math.huge, 0)
                      muse.Velocity = Vector3.new(0, 0, 0)
                      muse.Parent = humanoidRootPart
                      head = LocalPlayer.Character:FindFirstChild("Head")

                      if head then
                        if head:FindFirstChild("muse") then
                          head.muse:Destroy()
                        end
                      end

                      humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                      humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

                      if not v19 then
                        if trySubmarineTravel(v18.Position) then
                          return
                        end

                        if fn42(v18.Position) then
                          return
                        end

                        if fn45(v18.Position) then
                          return
                        end

                        if fn47(v18.Position) then
                          return
                        end
                      end

                      cframe8 = CFrame.new(v18.Position)
                      position2 = cframe8.Position
                      v23 = nil
                      v24 = nil
                      TweenController.Playing = true
                      prepareNoclip()

                      if LocalPlayer.Character then
                        humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                        if humanoid then
                          humanoid.AutoRotate = false
                        end
                      end

                      local function fn48(deltaTime)
                        if TweenController.Playing then
                          if humanoidRootPart then
                            if humanoidRootPart.Parent then
                              if LocalPlayer.Character then
                                local position3 = humanoidRootPart.Position
                                local n8 = position2 - position3
                                local magnitude = n8.Magnitude
                                local n9

                                if Config.FastTween then
                                  n9 = calculateTweenSpeed(position3, v23, v24)

                                  if magnitude < 18 then
                                    n9 = 25
                                  end
                                elseif Config.TweenFast then
                                  n9 = calculateTweenSpeed(position3, v23, v24)

                                  if magnitude < 18 then
                                    n9 = 25
                                  end
                                elseif magnitude < 18 then
                                  n9 = 100
                                elseif magnitude <= 80 then
                                  n9 = 160
                                else
                                  n9 = 220
                                end

                                local n10 = n9 * math.min(deltaTime, 0.07)

                                if magnitude <= math.max(n10, 1.5) then
                                  humanoidRootPart.CFrame = cframe8
                                  if v20 then
                                    stopTween(false)
                                    return
                                  end
                                  TweenController.Hovering = true
                                  TweenController.HoverCFrame = cframe8
                                  stopTween(true)
                                  return
                                end

                                local unit = n8.Unit
                                local n11 = position3 + (unit * n10)
                                v23 = n11
                                v24 = unit
                                humanoidRootPart.CFrame = CFrame.new(n11, position2)
                                return
                              end

                              stopTween(false)
                              return
                            end

                            stopTween(false)
                            return
                          end

                          stopTween(false)
                          return
                        end

                        stopTween(false)
                      end

                      TweenController.HeartbeatConn = Services.RunService.Heartbeat:Connect(fn48)
                    end
                  end
                end

                return
              end

              TweenController.CreateDirect = function(arg, arg2, arg3)
                if arg then
                  if TweenDebounce then
                    return
                  end

                  if typeof(arg) ~= "CFrame" then
                    arg = ConvertTo(CFrame, arg) or arg
                  end

                  if LastDirectTweenAt then
                    local v18 = LastDirectTweenAt

                    if (os.clock() - v18) < 0.06 then
                      if LastDirectTweenPosition then
                        if CaculateDistance(LastDirectTweenPosition, arg) < 3 then
                          return
                        end
                      end
                    end
                  end

                  LastDirectTweenAt = os.clock()
                  LastDirectTweenPosition = arg
                  tweenTargetInstance = arg
                  stopTween()
                  local humanoidRootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                  if not humanoidRootPart then
                    return
                  end
                  local flag6 = (SeaIndex ~= 1) and CombatController.IsRaidActive()
                  local flag7 = math.abs(arg.Position.X) < 25000
                  local muse, v18, position, v19, v20, humanoid, n8, fn48

                  if flag7 then
                    flag7 = math.abs(arg.Position.Z) < 25000
                  end

                  if not flag6 then
                    if not arg2 then
                      if trySubmarineTravel(arg.Position) then
                        return
                      end

                      if fn42(arg.Position) then
                        return
                      end

                      if fn45(arg.Position) then
                        return
                      end

                      if fn47(arg.Position) then
                        return
                      end
                    end

                    muse = humanoidRootPart:FindFirstChild("muse") or Instance.new("BodyVelocity")
                    muse.Name = "muse"
                    muse.MaxForce = Vector3.new(0, math.huge, 0)
                    muse.Velocity = Vector3.new(0, 0, 0)
                    muse.Parent = humanoidRootPart
                    humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                    v18 = arg
                    position = arg.Position
                    v19 = nil
                    v20 = nil
                    TweenController.Playing = true
                    prepareNoclip()

                    if LocalPlayer.Character then
                      humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                      if humanoid then
                        humanoid.AutoRotate = false
                      end
                    end

                    fn48 = function(deltaTime)
                      if TweenController.Playing then
                        if humanoidRootPart then
                          if humanoidRootPart.Parent then
                            if LocalPlayer.Character then
                              local position2 = humanoidRootPart.Position
                              local n9 = position - position2
                              local magnitude = n9.Magnitude
                              local n10

                              if Config.FastTween then
                                n10 = calculateTweenSpeed(position2, v19, v20)

                                if magnitude < 18 then
                                  n10 = 25
                                end
                              elseif Config.TweenFast then
                                n10 = calculateTweenSpeed(position2, v19, v20)

                                if magnitude < 18 then
                                  n10 = 25
                                end
                              elseif magnitude < 18 then
                                n10 = 100
                              elseif magnitude <= 80 then
                                n10 = 160
                              else
                                n10 = 220
                              end

                              local n11 = n10 * math.min(deltaTime, 0.07)

                              if magnitude <= math.max(n11, 1.5) then
                                humanoidRootPart.CFrame = v18
                                if arg3 then
                                  stopTween(false)
                                  return
                                end
                                TweenController.Hovering = true
                                TweenController.HoverCFrame = v18
                                stopTween(true)
                                return
                              end

                              local unit = n9.Unit
                              local n12 = position2 + (unit * n11)
                              v19 = n12
                              v20 = unit
                              humanoidRootPart.CFrame = CFrame.new(n12, position)
                              return
                            end

                            stopTween(false)
                            return
                          end

                          stopTween(false)
                          return
                        end

                        stopTween(false)
                        return
                      end

                      stopTween(false)
                    end

                    TweenController.HeartbeatConn = Services.RunService.Heartbeat:Connect(fn48)
                    return
                  end

                  if flag7 then
                    return
                  end

                  if not arg2 then
                    if trySubmarineTravel(arg.Position) then
                      return
                    end

                    if fn42(arg.Position) then
                      return
                    end

                    if fn45(arg.Position) then
                      return
                    end

                    if fn47(arg.Position) then
                      return
                    end
                  end

                  muse = humanoidRootPart:FindFirstChild("muse") or Instance.new("BodyVelocity")
                  muse.Name = "muse"
                  muse.MaxForce = Vector3.new(0, math.huge, 0)
                  muse.Velocity = Vector3.new(0, 0, 0)
                  muse.Parent = humanoidRootPart
                  humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                  humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                  v18 = arg
                  position = arg.Position
                  v19 = nil
                  v20 = nil
                  TweenController.Playing = true
                  prepareNoclip()

                  if LocalPlayer.Character then
                    humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                    if humanoid then
                      humanoid.AutoRotate = false
                    end
                  end

                  fn48 = function(arg4)
                    if TweenController.Playing then
                      if humanoidRootPart then
                        if humanoidRootPart.Parent then
                          if LocalPlayer.Character then
                            local position2 = humanoidRootPart.Position
                            local n9 = position - position2
                            local magnitude = n9.Magnitude
                            local n10

                            if Config.FastTween then
                              n10 = calculateTweenSpeed(position2, v19, v20)

                              if magnitude < 18 then
                                n10 = 25
                              end
                            elseif Config.TweenFast then
                              n10 = calculateTweenSpeed(position2, v19, v20)

                              if magnitude < 18 then
                                n10 = 25
                              end
                            elseif magnitude < 18 then
                              n10 = 100
                            elseif magnitude <= 80 then
                              n10 = 160
                            else
                              n10 = 220
                            end

                            local n11 = n10 * math.min(arg4, 0.07)

                            if magnitude <= math.max(n11, 1.5) then
                              humanoidRootPart.CFrame = v18
                              if arg3 then
                                stopTween(false)
                                return
                              end
                              TweenController.Hovering = true
                              TweenController.HoverCFrame = v18
                              stopTween(true)
                              return
                            end

                            local unit = n9.Unit
                            local n12 = position2 + (unit * n11)
                            v19 = n12
                            v20 = unit
                            humanoidRootPart.CFrame = CFrame.new(n12, position)
                            return
                          end

                          stopTween(false)
                          return
                        end

                        stopTween(false)
                        return
                      end

                      stopTween(false)
                      return
                    end

                    stopTween(false)
                  end

                  TweenController.HeartbeatConn = Services.RunService.Heartbeat:Connect(fn48)
                  return
                end
              end
            end

            local FastAttack
            FastAttack = {}
            local PlayersService
            PlayersService = game:GetService("Players")
            local VirtualInputMgr

            do
              local ReplicatedStorage = game:GetService("ReplicatedStorage")
              VirtualInputMgr = game:GetService("VirtualInputManager")
              local function initializeCombat()
                local modules = assert(ReplicatedStorage:WaitForChild("Modules", 10), "Modules missing")
                local net = assert(modules:WaitForChild("Net", 10), "Net missing")
                assert(net:WaitForChild("RE/RegisterHit", 8), "RegisterHit missing")
                assert(net:WaitForChild("RE/RegisterAttack", 8), "RegisterAttack missing")
                local tbl11 = {}

                local function fn37()
                  local tbl12 = {}
                  local character = LocalPlayer.Character
                  local position

                  if character then
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      position = humanoidRootPart.Position or Vector3.new(0, 0, 0)
                    else
                      position = Vector3.new(0, 0, 0)
                    end
                  else
                    position = Vector3.new(0, 0, 0)
                  end

                  local enemies = Services.Workspace:FindFirstChild("Enemies")

                  if enemies then
                    for _, child in ipairs(enemies:GetChildren()) do
                      local humanoid = child:FindFirstChild("Humanoid")
                      local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")

                      if humanoid then
                        if humanoidRootPart then
                          if humanoid.Health > 0 then
                            if (humanoidRootPart.Position - position).Magnitude <= 75 then
                              table.insert(tbl12, child)
                            end
                          end
                        end
                      end
                    end

                    return tbl12
                  end

                  return tbl12
                end

                GetAllBladeHits = fn37

                local function fn38()
                  local tbl12 = {}
                  local character = LocalPlayer.Character
                  local position

                  if character then
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      position = humanoidRootPart.Position or Vector3.new(0, 0, 0)
                    else
                      position = Vector3.new(0, 0, 0)
                    end
                  else
                    position = Vector3.new(0, 0, 0)
                  end

                  local characters = Services.Workspace:FindFirstChild("Characters")

                  if characters then
                    for _, child in ipairs(characters:GetChildren()) do
                      if child ~= character then
                        if child:FindFirstChild("Humanoid") then
                          if child:FindFirstChild("HumanoidRootPart") then
                            if child.Humanoid.Health > 0 then
                              if (child.HumanoidRootPart.Position - position).Magnitude <= 75 then
                                table.insert(tbl12, child)
                              end
                            end
                          end
                        end
                      end
                    end

                    return tbl12
                  end

                  return tbl12
                end

                Getplayerhit = fn38
                local net3 = net
                local RegisterAttack = require(net3):RemoteEvent("RegisterAttack", true)
                local RegisterHit = require(net3):RemoteEvent("RegisterHit", true)

                local function attack(_, locked, expected, checkQuest)
                  local hitTargets = {}

                  if expected then
                    local folder = Services.Workspace:FindFirstChild("Enemies")
                    if checkQuest and not questTargetMatches(QuestController:GetCurrentClaimQuest(), expected) then return end
                    if not folder or not locked or locked.Parent ~= folder or locked.Name ~= expected then return end
                    local hum, root = CombatController.GetAliveMob(locked)
                    local character = LocalPlayer.Character
                    local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
                    if not hum or not playerRoot or (root.Position - playerRoot.Position).Magnitude > 75 then return end
                    hitTargets[1] = locked
                  else
                    for _, bladeHit in ipairs(GetAllBladeHits()) do
                      table.insert(hitTargets, bladeHit)
                    end

                    for _, playerHit in ipairs(Getplayerhit()) do
                      table.insert(hitTargets, playerHit)
                    end

                  end

                  if #hitTargets ~= 0 then
                    local primaryTarget = hitTargets[1]

                    if primaryTarget then
                      local head = primaryTarget:FindFirstChild("Head")
                      local targetRootPart = head or primaryTarget:FindFirstChild("HumanoidRootPart")
                      if not targetRootPart then
                        return
                      end

                      local hitPayload = {targetRootPart, {}, [4] = "078da341"}

                      for _, enemy in ipairs(hitTargets) do
                        local enemyRootPart = enemy:FindFirstChild("HumanoidRootPart")
                        if enemyRootPart then
                          table.insert(hitPayload[2], {enemy, enemyRootPart})
                          table.insert(hitPayload[2], enemy)
                        end
                      end

                      RegisterAttack:FireServer(0)
                      RegisterHit:FireServer(unpack(hitPayload))
                      return
                    end
                  end
                end

                tbl11.Attack = attack

                if _G.AndepzaiAttackWorkerThread then
                  pcall(task.cancel, _G.AndepzaiAttackWorkerThread)
                  _G.AndepzaiAttackWorkerThread = nil
                end

                local andepzaiAttackWorkerToken = {}
                _G.AndepzaiAttackWorkerToken = andepzaiAttackWorkerToken

                _G.AndepzaiAttackWorkerThread = task.spawn(function()
                  while not _G.Stop and _G.AndepzaiAttackWorkerToken == andepzaiAttackWorkerToken do
                    if _G.FastAttackTick then
                      local fastAttackTick = _G.FastAttackTick

                      if (os.clock() - fastAttackTick) < 0.35 then
                        pcall(function()
                          tbl11:Attack(FastAttack.Locked, FastAttack.Expected, FastAttack.CheckQuest)
                        end)

                        task.wait(0.025)
                      else
                        task.wait(0.05)
                      end
                    else
                      task.wait(0.05)
                    end
                  end
                end)
              end
              _G.FastAttackTick = nil
              local ready, failure = pcall(initializeCombat)
              if not ready then
                Report("[Kaitun] Combat: "..tostring(failure))
                task.spawn(function()
                  for attempt = 1, 3 do
                    task.wait(5)
                    if _G.Stop then return end
                    ready, failure = pcall(initializeCombat)
                    if ready then return end
                    Report("[Kaitun] Combat: "..tostring(failure))
                  end
                end)
              end

              FastAttack.Attack = function(_, enemy, expected, checkQuest)
                FastAttack.CheckQuest = checkQuest
                FastAttack.Locked = expected and enemy or nil
                FastAttack.Expected = expected
                _G.FastAttackTick = os.clock()
                _G.FastAttack = os.time()
                lastIdleTick = os.time()
              end

              local CombatControllerInstance = {
                GRAB = true,
                GRAB_DISTANCE = 350,
                BRING_LIMIT = 6,
                BRING_FOLLOW_DISTANCE = 45,
                MAX_ATTACK_DURATION = 3,
                MAX_ATTACK_DURATION_2 = 30,
                LEVITATE_TIME = 1,
                CurrentIndex = 1,
                FixedAnchors = {},
                BringSessions = {}
              }
              CombatControllerInstance.SpecialClusterMobs = ScriptStorage.SpecialClusterMobs or {
                ["Dangerous Prisoner"] = true,
                Gladiator = true,
                Raider = true,
                Mercenary = true
              }
              CombatController = CombatControllerInstance
              CombatController.Special1 = CombatController.SpecialClusterMobs
              CombatController.BRING_TEST_VERSION = 3
              LastFound = os.time()
              local GRAB_BODY_MOVERS = {FarmingVelocity = true, FarmingPosition = true}

              CombatController.ReleaseGrab = function(mob)
                if mob then
                  local humanoidRootPart = mob:FindFirstChild("HumanoidRootPart")
                  if not humanoidRootPart and mob:IsA("Model") then
                    humanoidRootPart = mob.PrimaryPart
                  end
                  if humanoidRootPart then
                    for moverName in pairs(GRAB_BODY_MOVERS) do
                      local mover = humanoidRootPart:FindFirstChild(moverName)
                      if mover then
                        mover:Destroy()
                      end
                    end
                  end

                  mob:SetAttribute("IsGrabbed", nil)
                  mob:SetAttribute("MidPoint", nil)
                  return
                end
              end

              CombatController.FreezeMob = function(mob, targetCFrame)
                if mob and mob.Parent then
                  local humanoid = mob:FindFirstChildOfClass("Humanoid")
                  local humanoidRootPart = mob:FindFirstChild("HumanoidRootPart")
                  if not humanoidRootPart and mob:IsA("Model") then
                    humanoidRootPart = mob.PrimaryPart
                  end
                  if not humanoidRootPart then
                    return
                  end

                  if humanoid and humanoid.Health > 0 then
                    for _, child in ipairs(mob:GetChildren()) do
                      if child:IsA("BasePart") then
                        child.CanCollide = false
                      end
                    end

                    humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                    local farmingVelocity = humanoidRootPart:FindFirstChild("FarmingVelocity")

                    if not farmingVelocity then
                      farmingVelocity = Instance.new("BodyVelocity")
                      farmingVelocity.Name = "FarmingVelocity"
                      farmingVelocity.Parent = humanoidRootPart
                    end

                    farmingVelocity.MaxForce = Vector3.new(1000000, 1000000, 1000000)
                    farmingVelocity.Velocity = Vector3.new(0, 0, 0)
                    if targetCFrame then
                      humanoidRootPart.CFrame = targetCFrame
                    end
                  end
                end
              end

              CombatController.CleanupGrabbed = function(targetMobName)
                local character = LocalPlayer.Character
                local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
                local maxDistance = CombatController.GRAB_DISTANCE + 25

                for _, mob in Services.Workspace.Enemies:GetChildren() do
                  if targetMobName and (mob.Name ~= targetMobName) then
                    if mob:GetAttribute("IsGrabbed") then
                      CombatController.ReleaseGrab(mob)
                    end
                  elseif mob:GetAttribute("IsGrabbed") then
                    local humanoid = mob:FindFirstChild("Humanoid")
                    local rootPart = mob:FindFirstChild("HumanoidRootPart")
                    if not rootPart and mob:IsA("Model") then
                      rootPart = mob.PrimaryPart
                    end
                    local failureCount = mob:GetAttribute("FailureCount")

                    if (humanoid and (humanoid.Health <= 0)) or mob:GetAttribute("IgnoreGrab") or (failureCount and (failureCount > 5)) or (playerRoot and rootPart and (maxDistance < (playerRoot.Position - rootPart.Position).Magnitude)) then
                      CombatController.ReleaseGrab(mob)
                    end
                  end

                  if not mob:GetAttribute("IsGrabbed") then
                    local rootPart2 = mob:FindFirstChild("HumanoidRootPart")
                    if not rootPart2 and mob:IsA("Model") then
                      rootPart2 = mob.PrimaryPart
                    end
                    if rootPart2 then
                      for moverName in pairs(GRAB_BODY_MOVERS) do
                        local mover = rootPart2:FindFirstChild(moverName)
                        if mover then
                          mover:Destroy()
                        end
                      end
                    end
                  end
                end
              end

              local function closeDialogueAndDogHouseUI()
                if MeleeBuyBusy then
                  return
                end

                if LocalPlayer then
                  local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
                  if playerGui then
                    pcall(function()
                      require(game.ReplicatedStorage.DialogueController).close()
                    end)

                    local dogHouse = playerGui:FindFirstChild("DogHouse")
                    if dogHouse then
                      pcall(function()
                        dogHouse.Enabled = false
                        for _, descendant in ipairs(dogHouse:GetDescendants()) do
                          if descendant:IsA("GuiObject") and descendant.Visible then
                            descendant.Visible = false
                          end
                        end
                      end)
                    end
                  end
                end
              end

              shared.AndepzaiGrabCleanupVersion = (shared.AndepzaiGrabCleanupVersion or 0) + 1
              local andepzaiGrabCleanupVersion = shared.AndepzaiGrabCleanupVersion

              task.spawn(function()
                while shared.AndepzaiGrabCleanupVersion == andepzaiGrabCleanupVersion do
                  if not _G.Stop then
                    CombatController.CleanupGrabbed()
                    closeDialogueAndDogHouseUI()
                    task.wait(1)
                    continue
                  end
                  break
                end
              end)

              CombatController.SetSimulationRadius = function()
                pcall(function()
                  setscriptable(LocalPlayer, "SimulationRadius", true)
                  sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
                end)
              end

              CombatController.GetAliveMob = function(mob)
                if mob then
                  local humanoid = mob:FindFirstChild("Humanoid")
                  local humanoidRootPart = mob:FindFirstChild("HumanoidRootPart")
                  if humanoid and humanoidRootPart and humanoid.Health > 0 then
                    return humanoid, humanoidRootPart
                  end
                end
                return nil
              end

              CombatController.CanGrabRoot = function(part)
                return part ~= nil and part:IsA("BasePart")
              end

              CombatController.GetSpawnAnchor = function(mobName)
                local targetMobName = tostring(mobName)
                if CombatController.SpecialClusterMobs[targetMobName] then
                  return nil
                end

                if CombatController.Special1 then
                  local special1 = CombatController.Special1
                  if targetMobName then
                    if special1[targetMobName] then
                      return nil
                    end
                    if CombatController.FixedAnchors[targetMobName] then
                      return CombatController.FixedAnchors[targetMobName]
                    end
                  end
                elseif CombatController.FixedAnchors[targetMobName] then
                  return CombatController.FixedAnchors[targetMobName]
                end

                local mobRegions = ScriptStorage.MobRegions and ScriptStorage.MobRegions[targetMobName]
                local character = LocalPlayer.Character
                local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
                local bestAnchorCFrame = nil

                if mobRegions then
                  local parsedSpawnPoints = {}
                  for _, regionPoint in ipairs(mobRegions) do
                    local spawnCFrame
                    if typeof(regionPoint) == "CFrame" then
                      spawnCFrame = regionPoint
                    else
                      spawnCFrame = CFrame.new(regionPoint)
                    end
                    parsedSpawnPoints[#parsedSpawnPoints + 1] = spawnCFrame
                  end

                  local minClusterDispersion = nil
                  local minDistToPlayer = nil
                  bestAnchorCFrame = nil

                  for _, candidatePoint in ipairs(parsedSpawnPoints) do
                    local totalDispersion = 0
                    for _, otherPoint in ipairs(parsedSpawnPoints) do
                      totalDispersion += (candidatePoint.Position - otherPoint.Position).Magnitude
                    end

                    local playerDistance = (playerRoot and (candidatePoint.Position - playerRoot.Position).Magnitude) or 0

                    if minClusterDispersion then
                      if totalDispersion < minClusterDispersion then
                        minClusterDispersion = totalDispersion
                        minDistToPlayer = playerDistance
                        bestAnchorCFrame = candidatePoint
                      elseif math.abs(totalDispersion - minClusterDispersion) < 0.001 then
                        if not minDistToPlayer or playerDistance < minDistToPlayer then
                          minClusterDispersion = totalDispersion
                          minDistToPlayer = playerDistance
                          bestAnchorCFrame = candidatePoint
                        end
                      end
                    else
                      minClusterDispersion = totalDispersion
                      minDistToPlayer = playerDistance
                      bestAnchorCFrame = candidatePoint
                    end
                  end

                  if bestAnchorCFrame then
                    CombatController.FixedAnchors[targetMobName] = bestAnchorCFrame
                    return bestAnchorCFrame
                  end
                end

                local enemies = Services.Workspace:FindFirstChild("Enemies")
                if enemies then
                  for _, child in ipairs(enemies:GetChildren()) do
                    if child.Name == targetMobName and not child:GetAttribute("IgnoreGrab") then
                      local aliveHumanoid, aliveRoot = CombatController.GetAliveMob(child)
                      if aliveRoot then
                        CombatController.FixedAnchors[targetMobName] = aliveRoot.CFrame
                        return aliveRoot.CFrame
                      end
                    end
                  end
                end

                return CombatController.FixedAnchors[targetMobName]
              end

              CombatController.GetSpawnAnchorNear = function(mobName, preferredCFrame)
                if not preferredCFrame then
                  return CombatController.GetSpawnAnchor(mobName)
                end

                local targetMobName = tostring(mobName)
                local preferredPosition = (typeof(preferredCFrame) == "CFrame" and preferredCFrame.Position)
                  or (typeof(preferredCFrame) == "Vector3" and preferredCFrame)
                if not preferredPosition then
                  return CombatController.GetSpawnAnchor(targetMobName)
                end

                local bestAnchor
                local bestDistance = math.huge
                local mobRegions = ScriptStorage.MobRegions and ScriptStorage.MobRegions[targetMobName]
                if mobRegions then
                  for _, regionPoint in ipairs(mobRegions) do
                    local candidate = (typeof(regionPoint) == "CFrame" and regionPoint) or CFrame.new(regionPoint)
                    local distance = (candidate.Position - preferredPosition).Magnitude
                    if distance < bestDistance then
                      bestDistance = distance
                      bestAnchor = candidate
                    end
                  end
                end

                local enemies = Services.Workspace:FindFirstChild("Enemies")
                if enemies then
                  for _, child in ipairs(enemies:GetChildren()) do
                    if child.Name == targetMobName then
                      local _, rootPart = CombatController.GetAliveMob(child)
                      if rootPart then
                        local distance = (rootPart.Position - preferredPosition).Magnitude
                        if distance < bestDistance then
                          bestDistance = distance
                          bestAnchor = rootPart.CFrame
                        end
                      end
                    end
                  end
                end

                -- A quest-anchored farm must never fall back to a global mob anchor.
                -- That fallback is what can send a lower-level quest to a later island.
                return bestAnchor
              end

              local function hasDevilFruit()
                if ScriptStorage and ScriptStorage.PlayerData then
                  local devilFruit = ScriptStorage.PlayerData.DevilFruit
                  if devilFruit and devilFruit ~= "" and devilFruit ~= "None" then
                    return true
                  end
                end

                local data = LocalPlayer:FindFirstChild("Data")
                if data then
                  local devilFruit = data:FindFirstChild("DevilFruit")
                  if devilFruit and devilFruit.Value and devilFruit.Value ~= "" and devilFruit.Value ~= "None" then
                    return true
                  end
                end

                return false
              end

              CombatController.GetAttackOffset = function(anchorCFrame)
                local height = _G.FarmHeight or 15
                if CombatController.IsRaidActive() then
                  return CFrame.new(0, math.max(height, 20), 0)
                end
                return CFrame.new(0, height, 0)
              end

              CombatController.GetStandbyFrame = function(mobName, bringSession)
                local anchor = nil
                if bringSession and bringSession.Anchor then
                  anchor = bringSession.Anchor
                else
                  anchor = CombatController.GetSpawnAnchor(mobName)
                end

                if not anchor then
                  return nil
                end
                return anchor * CombatController.GetAttackOffset(anchor)
              end

              CombatController.HasAliveMob = function(mobName)
                local enemies = Services.Workspace:FindFirstChild("Enemies")
                if enemies then
                  for _, child in ipairs(enemies:GetChildren()) do
                    if child.Name == mobName and CombatController.GetAliveMob(child) then
                      return true
                    end
                  end
                end
                return false
              end

              local function shouldKeepBringMob(mob, bringSession)
                local mobHumanoid, mobRoot = CombatController.GetAliveMob(mob)
                if mobRoot and bringSession and bringSession.Anchor then
                  local distance = (mobRoot.Position - bringSession.Anchor.Position).Magnitude
                  if distance > CombatController.GRAB_DISTANCE then
                    return false
                  end
                  if distance <= CombatController.BRING_FOLLOW_DISTANCE then
                    return true
                  end
                  return CombatController.CanGrabRoot(mobRoot)
                end
                return false
              end

              CombatController.ShouldKeepBringMob = shouldKeepBringMob

              CombatController.GetBringSession = function(mobName)
                local sessionKey = tostring(mobName)
                local session = CombatController.BringSessions[sessionKey]
                local hasValidMob = false

                if session then
                  for i = #session.Mobs, 1, -1 do
                    if CombatController.ShouldKeepBringMob(session.Mobs[i], session) then
                      hasValidMob = true
                    else
                      table.remove(session.Mobs, i)
                    end
                  end
                end

                local isSpecialCluster = CombatController.SpecialClusterMobs[sessionKey]
                if session then
                  if not hasValidMob and #session.Mobs == 0 then
                    local newSession = {Anchor = CombatController.GetSpawnAnchor(sessionKey), Mobs = {}}
                    CombatController.BringSessions[sessionKey] = newSession
                    return newSession
                  end

                  if session.Anchor then
                    if isSpecialCluster and not CombatController.HasAliveMobNearAnchor(sessionKey, session.Anchor) then
                      session.Anchor = CombatController.GetSpawnAnchor(sessionKey)
                    end
                    return session
                  end

                  session.Anchor = CombatController.GetSpawnAnchor(sessionKey)
                  return session
                end

                local newSession = {Anchor = CombatController.GetSpawnAnchor(sessionKey), Mobs = {}}
                CombatController.BringSessions[sessionKey] = newSession
                return newSession
              end

              CombatController.RefreshBringTargets = function(targetMobName, bringSession)
                if not bringSession then
                  return
                end

                bringSession.Mobs = bringSession.Mobs or {}
                for i = #bringSession.Mobs, 1, -1 do
                  if not CombatController.ShouldKeepBringMob(bringSession.Mobs[i], bringSession) then
                    table.remove(bringSession.Mobs, i)
                  end
                end

                local candidateMobs = {}
                local enemies = Services.Workspace:FindFirstChild("Enemies")
                if not enemies then
                  return
                end

                local isSpecialCluster = CombatController.SpecialClusterMobs[targetMobName]
                if bringSession.Anchor then
                  if isSpecialCluster and not CombatController.HasAliveMobNearAnchor(targetMobName, bringSession.Anchor) then
                    bringSession.Anchor = CombatController.GetSpawnAnchor(targetMobName)
                  end
                else
                  bringSession.Anchor = CombatController.GetSpawnAnchor(targetMobName)
                end

                if not bringSession.Anchor or #bringSession.Mobs >= CombatController.BRING_LIMIT then
                  return
                end

                for _, mob in ipairs(enemies:GetChildren()) do
                  if mob.Name == targetMobName and not mob:GetAttribute("IgnoreGrab") then
                    local failureCount = mob:GetAttribute("FailureCount") or 0
                    if failureCount <= 7 and not table.find(bringSession.Mobs, mob) then
                      local mobHumanoid, mobRootPart = CombatController.GetAliveMob(mob)
                      if mobRootPart then
                        local distanceToAnchor = (mobRootPart.Position - bringSession.Anchor.Position).Magnitude
                        if distanceToAnchor <= CombatController.GRAB_DISTANCE then
                          if distanceToAnchor <= CombatController.BRING_FOLLOW_DISTANCE or CombatController.CanGrabRoot(mobRootPart) then
                            candidateMobs[#candidateMobs + 1] = {Mob = mob, Distance = distanceToAnchor}
                          end
                        end
                      end
                    end
                  end
                end

                table.sort(candidateMobs, function(a, b)
                  return a.Distance < b.Distance
                end)

                for _, candidate in ipairs(candidateMobs) do
                  if #bringSession.Mobs >= CombatController.BRING_LIMIT then
                    break
                  end
                  local aliveHumanoid, aliveRootPart = CombatController.GetAliveMob(candidate.Mob)
                  if aliveRootPart then
                    candidate.Mob:SetAttribute("OldPosition", candidate.Mob:GetAttribute("OldPosition") or aliveRootPart.Position)
                    bringSession.Mobs[#bringSession.Mobs + 1] = candidate.Mob
                  end
                end
              end

              CombatController.GetCurrentBringTarget = function(mobName)
                local session = CombatController.GetBringSession(mobName)
                CombatController.RefreshBringTargets(mobName, session)

                if session and session.Anchor then
                  for _, mob in ipairs(session.Mobs) do
                    if CombatController.GetAliveMob(mob) then
                      return mob, session
                    end
                  end
                end
                return nil
              end

              CombatController.GetDistantBringMob = function(bringSession)
                if bringSession and bringSession.Anchor then
                  for _, mob in ipairs(bringSession.Mobs) do
                    local mobHumanoid, mobRootPart = CombatController.GetAliveMob(mob)
                    if mobRootPart then
                      if CombatController.BRING_FOLLOW_DISTANCE < (mobRootPart.Position - bringSession.Anchor.Position).Magnitude then
                        return mob, mobRootPart
                      end
                    end
                  end
                end
                return nil
              end

              CombatController.Grab = function(mobName, bringSession)
                if not CombatController.GRAB or not mobName then
                  return
                end

                if GrabDebounce and (os.clock() - GrabDebounce) < 0.08 then
                  return
                end

                GrabDebounce = os.clock()
                CombatController.SetSimulationRadius()
                CombatController.CleanupGrabbed(mobName)
                bringSession = bringSession or CombatController.GetBringSession(mobName)
                CombatController.RefreshBringTargets(mobName, bringSession)

                if bringSession and bringSession.Anchor then
                  local anchor = bringSession.Anchor
                  local mobs = bringSession.Mobs or {}

                  for _, mob in ipairs(mobs) do
                    local mobHumanoid, mobRootPart = CombatController.GetAliveMob(mob)
                    if mobRootPart and mobHumanoid and CombatController.CanGrabRoot(mobRootPart) then
                      if (mobRootPart.Position - anchor.Position).Magnitude <= CombatController.GRAB_DISTANCE then
                        CombatController.FreezeMob(mob, anchor)
                        mob:SetAttribute("IsGrabbed", true)
                        mob:SetAttribute("MidPoint", anchor)
                      end
                    end
                  end
                end
              end

              CombatController.GrabSpecial = function(mobName, targetCFrameOrPart)
                pcall(function()
                  setscriptable(game.Players.LocalPlayer, "SimulationRadius", true)
                  sethiddenproperty(game.Players.LocalPlayer, "SimulationRadius", math.huge)
                end)

                if not CombatController.GRAB or not mobName or not targetCFrameOrPart then
                  return
                end

                if GrabDebounce and (os.clock() - GrabDebounce) < 0.08 then
                  return
                end

                GrabDebounce = os.clock()
                CombatController.CleanupGrabbed(mobName)

                local targetPosition = (typeof(targetCFrameOrPart) == "CFrame" and targetCFrameOrPart.Position) or (targetCFrameOrPart:IsA("BasePart") and targetCFrameOrPart.Position) or targetCFrameOrPart
                local candidateMobs = {}
                local enemies = Services.Workspace:FindFirstChild("Enemies")

                if enemies then
                  for _, child in ipairs(enemies:GetChildren()) do
                    if child.Name == mobName then
                      local humanoid = child:FindFirstChild("Humanoid")
                      local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")

                      if humanoid and humanoidRootPart and humanoid.Health > 0 and not child:GetAttribute("IgnoreGrab") then
                        local failureCount = child:GetAttribute("FailureCount") or 0
                        if failureCount <= 7 then
                          local mobPos = humanoidRootPart.Position
                          local dist = (mobPos - targetPosition).Magnitude
                          if dist < CombatController.GRAB_DISTANCE then
                            child:SetAttribute("OldPosition", child:GetAttribute("OldPosition") or mobPos)
                            candidateMobs[#candidateMobs + 1] = {
                              Mon = child,
                              Root = humanoidRootPart,
                              Humanoid = humanoid,
                              Position = mobPos,
                              Distance = dist
                            }
                          end
                        end
                      end
                    end
                  end
                end

                if #candidateMobs == 0 then
                  return
                end

                table.sort(candidateMobs, function(a, b)
                  return a.Distance < b.Distance
                end)

                local clusterMobs = {}
                local sumPosition = Vector3.new(0, 0, 0)
                local maxCount = math.min(5, #candidateMobs)

                for i = 1, maxCount do
                  local entry = candidateMobs[i]
                  sumPosition += entry.Position
                  clusterMobs[#clusterMobs + 1] = entry
                end

                local clusterCenterCFrame = CFrame.new(sumPosition / #clusterMobs)

                for _, entry in ipairs(clusterMobs) do
                  local mon = entry.Mon
                  local root = entry.Root
                  local humanoid = entry.Humanoid

                  if mon and root and humanoid and humanoid.Health > 0 then
                    if not mon:GetAttribute("DefaultMidPoint") then
                      mon:SetAttribute("DefaultMidPoint", clusterCenterCFrame)
                    end

                    local originPos = mon:GetAttribute("OriginPosition")
                    if not originPos then
                      originPos = root.CFrame
                      mon:SetAttribute("OriginPosition", originPos)
                    end

                    humanoid.WalkSpeed = 0
                    humanoid.JumpPower = 0
                    humanoid.AutoRotate = false
                    root.CanCollide = false
                    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

                    if (root.Position - clusterCenterCFrame.Position).Magnitude > 140 then
                      clusterCenterCFrame = originPos
                      mon:SetAttribute("FailureCount", (mon:GetAttribute("FailureCount") or 0) + 1)
                    end

                    local farmingPosition = root:FindFirstChild("FarmingPosition")
                    if not farmingPosition then
                      farmingPosition = Instance.new("BodyPosition")
                      farmingPosition.Name = "FarmingPosition"
                      farmingPosition.Parent = root
                    end

                    farmingPosition.MaxForce = Vector3.new(100000, 100000, 100000)
                    farmingPosition.P = 1250
                    farmingPosition.D = 50
                    farmingPosition.Position = clusterCenterCFrame.Position
                    root.CFrame = clusterCenterCFrame
                    mon:SetAttribute("IsGrabbed", true)
                    mon:SetAttribute("MidPoint", clusterCenterCFrame)
                  end
                end
              end

              local function sortMobByDistance(mob)
                if mob then
                  local humanoidRootPart = mob:FindFirstChild("HumanoidRootPart")
                  if humanoidRootPart then
                    return math.floor(CaculateDistance(humanoidRootPart.CFrame))
                  end
                  return humanoidRootPart
                end
                return mob
              end

              CombatController.FindLiveTarget = function(name)
                local folder = Services.Workspace:FindFirstChild("Enemies")
                if not folder then return nil end
                local chosen, best = nil, math.huge
                for _, mob in ipairs(folder:GetChildren()) do
                  if mob.Name == name and not mob:FindFirstChild("Ignored") and (tonumber(mob:GetAttribute("FailureCount")) or 0) < 3 then
                    local _, root = CombatController.GetAliveMob(mob)
                    if root then
                      local distance = CaculateDistance(root.Position)
                      if distance < best then chosen, best = mob, distance end
                    end
                  end
                end
                return chosen
              end

              local CAKE_BOSSES = {["Cake Prince"] = true, ["Dough King"] = true}

              CombatController.IsCakeBossTarget = function(targetList)
                for _, name in ipairs(targetList) do
                  if CAKE_BOSSES[tostring(name)] then
                    return true
                  end
                end
                return false
              end

              CombatController.IsBossTarget = function(targetName)
                local strName = tostring(targetName)
                if BossesOrderLevel[strName] or BossesOrderWL[strName] or SpecialBossesOrder[strName] then
                  return true
                end

                for _, boss in ipairs(BossesOrder) do
                  if boss == strName then
                    return true
                  end
                end
                return false
              end

              CombatController.IsRaidActive = function()
                if SeaIndex ~= 1 then
                  local character = LocalPlayer.Character
                  if character then
                    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
                    if humanoidRootPart then
                      local pos = humanoidRootPart.Position
                      if math.abs(pos.X) > 40000 or math.abs(pos.Z) > 40000 then
                        return true
                      end

                      if LocalPlayer:FindFirstChild("PlayerGui") then
                        local mainGui = LocalPlayer.PlayerGui:FindFirstChild("Main")
                        if mainGui and mainGui:FindFirstChild("Timer") and mainGui.Timer.Visible then
                          local worldOrigin = Services.Workspace:FindFirstChild("_WorldOrigin")
                          local locations = worldOrigin and worldOrigin:FindFirstChild("Locations")
                          if locations then
                            for _, child in ipairs(locations:GetChildren()) do
                              if string.find(child.Name, "Island ") then
                                if (child.Position - Vector3.new(0, 0, 0)).Magnitude > 7000 then
                                  if (child.Position - humanoidRootPart.Position).Magnitude < 3000 then
                                    return true
                                  end
                                end
                              end
                            end
                          end
                        end
                      end
                    end
                  end
                end
                return false
              end

              CombatController.FindCakeBigMirror = function()
                local bestScore = nil
                local bestMirror = nil

                for _, container in ipairs({Services.Workspace:FindFirstChild("Map"), Services.Workspace}) do
                  if container then
                    for _, descendant in ipairs(container:GetDescendants()) do
                      local lowerName = string.lower(tostring(descendant.Name))
                      local cleanName = string.gsub(lowerName, "%W", "")

                      if cleanName == "bigmirror" then
                        local touchParts = {}
                        local score = 0

                        if descendant:IsA("BasePart") then
                          table.insert(touchParts, descendant)
                          score = (descendant:FindFirstChildWhichIsA("TouchTransmitter") and 20) or 5
                        elseif descendant:IsA("Model") then
                          for _, subDescendant in ipairs(descendant:GetDescendants()) do
                            if subDescendant:IsA("BasePart") then
                              table.insert(touchParts, subDescendant)
                              score += ((subDescendant:FindFirstChildWhichIsA("TouchTransmitter") and 20) or 1)
                            end
                          end
                        end

                        if #touchParts > 0 then
                          local totalScore = score + (((lowerName == "bigmirror") and 50) or 10)
                          if not bestScore or totalScore > bestScore then
                            bestMirror = {
                              Instance = descendant,
                              TouchParts = touchParts,
                              CFrame = safeInstanceCFrame(descendant)
                            }
                            bestScore = totalScore
                          end
                        end
                      end
                    end
                  end
                end

                return bestMirror
              end

              CombatController.GetCakeBigMirrorFallbackCFrame = function()
                if ScriptStorage.NPCs then
                  local cakeScientist = ScriptStorage.NPCs["Cake Scientist"]
                  if cakeScientist then
                    local ok, result = pcall(function()
                      return safeInstanceCFrame(cakeScientist)
                    end)
                    if ok and result then
                      return result
                    end
                  end
                end

                local worldOrigin = Services.Workspace:FindFirstChild("_WorldOrigin")
                if worldOrigin then
                  local playerSpawns = worldOrigin:FindFirstChild("PlayerSpawns")
                  if playerSpawns then
                    local teamName = ((Config.Team ~= "Marines") and "Pirates") or "Marines"
                    local teamSpawns = playerSpawns:FindFirstChild(tostring(teamName))
                    if teamSpawns then
                      local loaf = teamSpawns:FindFirstChild("Loaf")
                      if loaf then
                        local ok, result = pcall(function()
                          if loaf:IsA("Model") then
                            return safeInstanceCFrame(loaf)
                          end
                          return loaf.CFrame
                        end)
                        if ok and result then
                          return result
                        end
                      end
                    end
                    return CFrame.new(-2711, 63, -12896)
                  end
                end

                return CFrame.new(-2711, 63, -12896)
              end

              CombatController.GetCakeMirrorDimensionCFrame = function()
                local map = Services.Workspace:FindFirstChild("Map")
                if map then
                  local mirrorDimension = map:FindFirstChild("MirrorDimension")
                  if mirrorDimension then
                    local mainPart = mirrorDimension:FindFirstChild("MAIN", true)
                    if mainPart and mainPart:IsA("BasePart") then
                      return mainPart.CFrame, mainPart:GetFullName()
                    end
                  end
                end

                local worldOrigin = Services.Workspace:FindFirstChild("_WorldOrigin")
                if worldOrigin then
                  local locations = worldOrigin:FindFirstChild("Locations")
                  if locations then
                    local dimensionalShift = locations:FindFirstChild("Dimensional Shift")
                    if dimensionalShift and dimensionalShift:IsA("BasePart") then
                      return dimensionalShift.CFrame, dimensionalShift:GetFullName()
                    end
                  end
                end
                return nil
              end

              CombatController.UseCakeBigMirrorPortal = function(checkOnly)
                if SeaIndex ~= 3 then
                  return false, "wrong-sea"
                end

                local mirrorData = CombatController.FindCakeBigMirror()
                if mirrorData then
                  if checkOnly then
                    return true, mirrorData.Instance:GetFullName(), mirrorData.CFrame.Position
                  end

                  local character = LocalPlayer.Character
                  local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
                  if not humanoidRootPart then
                    return false, "missing-root"
                  end

                  SetTask("MainTask", "Auto Farm Boss - Entering BigMirror")
                  TweenController.Create(mirrorData.CFrame + Vector3.new(0, 4, 0))

                  if CaculateDistance(mirrorData.CFrame) < 35 then
                    for _, touchPart in ipairs(mirrorData.TouchParts or {}) do
                      pcall(function()
                        firetouchinterest(humanoidRootPart, touchPart, 0)
                        task.wait()
                        firetouchinterest(humanoidRootPart, touchPart, 1)
                      end)
                    end
                  end

                  return true, mirrorData.Instance:GetFullName(), mirrorData.CFrame.Position
                end

                if checkOnly then
                  return true, "loading-bigmirror", CombatController.GetCakeBigMirrorFallbackCFrame().Position
                end

                local fallbackCFrame = CombatController.GetCakeBigMirrorFallbackCFrame()
                SetTask("MainTask", "Auto Farm Boss - Loading BigMirror")
                TweenController.Create(fallbackCFrame + Vector3.new(0, 5, 0))
                return true, "loading-bigmirror", fallbackCFrame.Position
              end

              local function executeCombatAttack(targetInput, attackDistanceLimit, maxSearchDistance, customStopCondition, combatOptions)
                local mobList = (type(targetInput) == "string" and {targetInput}) or targetInput or {}
                local maxDist = tonumber(maxSearchDistance) or 500
                local options = combatOptions or {}
                local strict = options.StrictTarget or options.CheckQuest or options.TargetInstance ~= nil or #mobList == 1
                if strict then
                  _G.FastAttackTick = nil
                  FastAttack.Locked, FastAttack.Expected, FastAttack.CheckQuest = nil, nil, nil
                end
                local allowBring = (options.AllowBring == true)
                local isRaid = CombatController.IsRaidActive()
                local firstMob = mobList[1]
                local isBossTarget = firstMob and (CombatController.IsBossTarget(tostring(firstMob)) or (CombatController.SpecialClusterMobs and CombatController.SpecialClusterMobs[tostring(firstMob)]))

                if MeleeEquipBusyName then
                  SetTask("MainTask", "Melee | Loading " .. tostring(MeleeEquipBusyName))
                  return
                end

                if not isBossTarget then
                  if ShouldPreemptForMeleeBuy and ShouldPreemptForMeleeBuy() then
                    SetTask("MainTask", "Auto Melee Buy | Pending " .. tostring(GetMeleeBuyPending()))
                    return
                  end
                end

                pcall(function()
                  setscriptable(game.Players.LocalPlayer, "SimulationRadius", true)
                  sethiddenproperty(game.Players.LocalPlayer, "SimulationRadius", math.huge)
                end)

                for _, mobEntry in ipairs(mobList) do
                  local targetMobName = tostring(mobEntry)
                  if options.CheckQuest and not questTargetMatches(GetCurrentClaimQuest(), targetMobName) then return end
                  local currentEnemy = nil
                  local bringSession = nil

                  local disableBring = isRaid or (not allowBring) or CombatController.IsBossTarget(targetMobName) or (CombatController.SpecialClusterMobs and CombatController.SpecialClusterMobs[targetMobName])

                  -- Elite hunter auto-accept
                  if targetMobName == "Deandre" or targetMobName == "Urban" or targetMobName == "Diablo" then
                    if not ScriptStorage.Backpack.Yama then
                      local eliteCount = tonumber(FunctionsHandler.Yama:Get("EliteCount")) or 0
                      if eliteCount < 30 then
                        local lastEliteCheck = LastFire12 or 0
                        if (os.time() - lastEliteCheck) > 180 then
                          LastFire12 = os.time()
                          Remotes.CommF_:InvokeServer("EliteHunter")
                        end
                      end
                    end
                  end

                  if options.TargetInstance then
                    local targetInstance = options.TargetInstance
                    local enemiesFolder = workspace:FindFirstChild("Enemies")
                    if typeof(targetInstance) == "Instance" and enemiesFolder and targetInstance.Name == targetMobName and targetInstance:IsDescendantOf(enemiesFolder) then
                      local humanoid = targetInstance:FindFirstChildOfClass("Humanoid")
                      if humanoid and humanoid.Health > 0 then
                        currentEnemy = targetInstance
                      end
                    end
                    if not currentEnemy then
                      continue
                    end
                  else
                    local preferredAnchor = options.FarmAnchor and CombatController.GetSpawnAnchorNear(targetMobName, options.FarmAnchor)
                    if preferredAnchor then
                      local enemiesFolder = workspace:FindFirstChild("Enemies")
                      local preferredPosition = preferredAnchor.Position
                      local nearestDistance = math.huge
                      if enemiesFolder then
                        for _, child in ipairs(enemiesFolder:GetChildren()) do
                          if child.Name == targetMobName then
                            local _, rootPart = CombatController.GetAliveMob(child)
                            if rootPart then
                              local distance = (rootPart.Position - preferredPosition).Magnitude
                              if distance <= maxDist and distance < nearestDistance then
                                nearestDistance = distance
                                currentEnemy = child
                              end
                            end
                          end
                        end
                      end
                    end

                    if not currentEnemy and not options.FarmAnchor then
                      currentEnemy = CombatController.FindLiveTarget(targetMobName)
                    end
                    if not currentEnemy then
                      local standby
                      if options.FarmAnchor then
                        standby = CombatController.GetSpawnAnchorNear(targetMobName, options.FarmAnchor)
                      else
                        standby = CombatController.GetStandbyFrame(targetMobName)
                      end
                      if not standby and not options.FarmAnchor and ScriptStorage.MobRegions and ScriptStorage.MobRegions[targetMobName] then
                        standby = ScriptStorage.MobRegions[targetMobName][1]
                      end
                      if standby then
                        TweenController.Create(standby * CFrame.new(0, 25, 0), false, isRaid)
                      end
                      task.wait(0.2)
                      continue
                    end
                  end

                  local enemyRoot = currentEnemy:FindFirstChild("HumanoidRootPart")
                  if CombatController.IsCakeBossTarget(mobList) then
                    if not enemyRoot or CaculateDistance(enemyRoot.CFrame) > 400 then
                      if CombatController.UseCakeBigMirrorPortal() then
                        return
                      end
                    end
                  end

                  LastFound = os.time()
                  local lastAttackTick = os.time()

                  if not disableBring then
                    bringSession = CombatController.GetBringSession(targetMobName)
                    if options.FarmAnchor then
                      bringSession.Anchor = CombatController.GetSpawnAnchorNear(targetMobName, options.FarmAnchor) or bringSession.Anchor
                    end
                    CombatController.RefreshBringTargets(targetMobName, bringSession)
                  end

                  local stopCondition = options.StopCondition
                  local yieldAt = os.clock() + 6
                  local mobAttackDuration, mobStuckCounter = 0, 0
                  local function shouldLeave()
                    if _G.Stop or (CurrentTask == "LevelFarm" and os.clock() >= yieldAt) then return true end
                    if strict and (not currentEnemy.Parent or currentEnemy.Parent ~= Services.Workspace:FindFirstChild("Enemies")
                        or currentEnemy.Name ~= targetMobName or not CombatController.GetAliveMob(currentEnemy)) then return true end
                    if options.CheckQuest and not questTargetMatches(GetCurrentClaimQuest(), targetMobName) then return true end
                    return stopCondition and stopCondition()
                  end
                  local function leaveCombat()
                    _G.FastAttackTick = nil
                    FastAttack.Locked, FastAttack.Expected, FastAttack.CheckQuest = nil, nil, nil
                    TweenController.Hovering = false
                    TweenController.HoverCFrame = nil
                    CombatController.ReleaseGrab(currentEnemy)
                    for _, mob in ipairs((bringSession and bringSession.Mobs) or {}) do
                      if mob ~= currentEnemy then CombatController.ReleaseGrab(mob) end
                    end
                  end

                  while true do
                    if shouldLeave() then leaveCombat() return end

                    if MeleeEquipBusyName then
                      TweenController.ClearGhost()
                      SetTask("MainTask", "Melee | Loading " .. tostring(MeleeEquipBusyName))
                      return
                    end

                    if not disableBring and ShouldPreemptForMeleeBuy and ShouldPreemptForMeleeBuy() then
                      SetTask("MainTask", "Auto Melee Buy | Pending " .. tostring(GetMeleeBuyPending()))
                      return
                    end

                    local character = LocalPlayer.Character
                    if not character then
                      TweenController.ClearGhost()
                      return
                    end

                    local playerHumanoid = character:FindFirstChildOfClass("Humanoid")
                    if not playerHumanoid or playerHumanoid.Health <= 0 then
                      TweenController.ClearGhost()
                      return
                    end

                    local enemyHumanoid = currentEnemy:FindFirstChild("Humanoid")
                    local enemyRootPart = currentEnemy:FindFirstChild("HumanoidRootPart")

                    if not enemyHumanoid or enemyHumanoid.Health <= 0 then
                      CombatController.ReleaseGrab(currentEnemy)

                      local nextTarget = nil
                      if not disableBring then
                        nextTarget = CombatController.GetCurrentBringTarget(targetMobName)
                      end

                      if not nextTarget then
                        if currentEnemy.Name ~= "Don Swan" then
                          TweenController.Hovering = false
                          TweenController.HoverCFrame = nil
                        else
                          Storage:Set("SwanDefeated", true)
                          TweenController.Hovering = false
                          TweenController.HoverCFrame = nil
                          Hop()
                        end
                        break
                      end

                      currentEnemy = nextTarget
                      enemyHumanoid = currentEnemy:FindFirstChild("Humanoid")
                      enemyRootPart = currentEnemy:FindFirstChild("HumanoidRootPart")
                    end

                    if disableBring or not bringSession then
                      if not disableBring then
                        local distantMob, distantMobRoot = CombatController.GetDistantBringMob(bringSession)
                        if distantMobRoot then
                          CombatController.Grab(targetMobName, bringSession)
                        end
                      end
                    else
                      CombatController.RefreshBringTargets(targetMobName, bringSession)
                      CombatController.Grab(targetMobName, bringSession)
                      local distantMob, distantMobRoot = CombatController.GetDistantBringMob(bringSession)
                      if distantMobRoot then
                        CombatController.Grab(targetMobName, bringSession)
                      end
                    end

                    local isSpecialCluster = CombatController.SpecialClusterMobs and CombatController.SpecialClusterMobs[targetMobName]
                    local attackOffset = enemyRootPart.CFrame * CombatController.GetAttackOffset(enemyRootPart.CFrame)

                    local hoverTargetCFrame
                    if disableBring or isSpecialCluster then
                      hoverTargetCFrame = attackOffset
                    else
                      hoverTargetCFrame = CombatController.GetStandbyFrame(targetMobName, bringSession) or attackOffset
                    end

                    if isRaid and CaculateDistance(hoverTargetCFrame) > 1000 then
                      return
                    end

                    local distToFarmPos = CaculateDistance(hoverTargetCFrame)

                    if isRaid and distToFarmPos <= 150 then
                      local playerHRP = character:FindFirstChild("HumanoidRootPart")
                      if playerHRP then
                        stopTween(false)
                        playerHRP.CFrame = hoverTargetCFrame
                      else
                        TweenController.CreateDirect(hoverTargetCFrame, false, true)
                      end
                    elseif distToFarmPos > 150 then
                      TweenController.Create(hoverTargetCFrame, false, isRaid)
                      local tweenTimeout = math.min(12, math.max(3, CaculateDistance(hoverTargetCFrame) / 200))
                      local tweenStartTime = os.clock()

                      while CaculateDistance(hoverTargetCFrame) > 150 and (os.clock() - tweenStartTime) < tweenTimeout do
                        if shouldLeave() then
                          leaveCombat()
                          if strict then stopTween(false) end
                          return
                        end

                        if not LocalPlayer.Character then
                          TweenController.ClearGhost()
                          return
                        end

                        local curHum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                        if not curHum or curHum.Health <= 0 then
                          TweenController.ClearGhost()
                          return
                        end

                        if not TweenController.Playing and CaculateDistance(hoverTargetCFrame) > 150 then
                          TweenController.Create(hoverTargetCFrame, false, isRaid)
                        end

                        task.wait(0.1)
                      end
                    elseif disableBring or isSpecialCluster then
                      TweenController.CreateDirect(hoverTargetCFrame, false, isRaid)
                    elseif CombatController.BRING_FOLLOW_DISTANCE < CaculateDistance(hoverTargetCFrame) then
                      TweenController.Create(hoverTargetCFrame, false, isRaid)
                    else
                      TweenController.Hovering = true
                      TweenController.HoverCFrame = hoverTargetCFrame
                      prepareNoclip()
                    end

                    if CaculateDistance(hoverTargetCFrame) < 150 then
                      if customStopCondition then
                        customStopCondition()
                      end

                      if CombatController.SpecialClusterMobs and CombatController.SpecialClusterMobs[targetMobName] then
                        CombatController.GrabSpecial(targetMobName, enemyRootPart)
                      end

                      if currentEnemy.Name ~= "Core" then
                        if CombatController.MAX_ATTACK_DURATION > mobStuckCounter or (enemyHumanoid.Health - enemyHumanoid.MaxHealth) ~= 0 then
                          local weaponType = Progression.weapon(ScriptStorage,CurrentTask,isRaid)
                          FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(weaponType)

                          if not isRaid then
                            CombatController.FreezeMob(currentEnemy)
                          end

                          if (not disableBring and bringSession) and bringSession.Mobs then
                            for _, mob in ipairs(bringSession.Mobs) do
                              CombatController.FreezeMob(mob, bringSession.Anchor)
                            end
                          end

                          -- Low HP safety retreat in Raid
                          if isRaid and playerHumanoid.Health > 0 and playerHumanoid.Health < (playerHumanoid.MaxHealth * 0.45) then
                            local healStartTime = os.clock()
                            while playerHumanoid.Health > 0 and playerHumanoid.Health < (playerHumanoid.MaxHealth * 0.85) and (os.clock() - healStartTime) < 8 do
                              TweenController.CreateDirect(enemyRootPart.CFrame * CFrame.new(0, 100, 0), false, isRaid)
                              task.wait(0.2)
                            end
                          end

                          if shouldLeave() then leaveCombat() return end
                          if Progression.equipped(LocalPlayer,weaponType) then
                            FastAttack:Attack(currentEnemy, strict and targetMobName or nil, options.CheckQuest)
                          else
                            _G.FastAttackTick=nil
                          end

                          if os.time() ~= lastAttackTick then
                            lastAttackTick = os.time()
                            mobStuckCounter += 1
                            mobAttackDuration += 1
                          end

                          if mobStuckCounter > 30 and currentEnemy.Name ~= "Core" then
                            break
                          end

                          task.wait(0.03)
                          continue
                        else
                          local oldPosition = currentEnemy:GetAttribute("OldPosition")
                          mobStuckCounter = 0

                          if oldPosition then
                            CombatController.ReleaseGrab(currentEnemy)
                            currentEnemy:SetPrimaryPartCFrame(CFrame.new(oldPosition))
                            currentEnemy:SetAttribute("IgnoreGrab", true)
                            currentEnemy:SetAttribute("FailureCount", (currentEnemy:GetAttribute("FailureCount") or 0) + 1)

                            for _=1,15 do
                              if CaculateDistance(currentEnemy.HumanoidRootPart.CFrame, oldPosition) <= 6 then
                                task.wait()
                                return
                              end
                              if not task.wait() then
                                task.wait()
                                return
                              end
                              currentEnemy.HumanoidRootPart.CFrame = CFrame.new(oldPosition)
                            end
                          else
                            local weaponType = Progression.weapon(ScriptStorage,CurrentTask,isRaid)
                            FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(weaponType)

                            if not isRaid then
                              CombatController.FreezeMob(currentEnemy)
                            end

                            if (not disableBring and bringSession) and bringSession.Mobs then
                              for _, mob in ipairs(bringSession.Mobs) do
                                CombatController.FreezeMob(mob, bringSession.Anchor)
                              end
                            end

                            if isRaid and playerHumanoid.Health > 0 and playerHumanoid.Health < (playerHumanoid.MaxHealth * 0.45) then
                              local healStartTime = os.clock()
                              while playerHumanoid.Health > 0 and playerHumanoid.Health < (playerHumanoid.MaxHealth * 0.85) and (os.clock() - healStartTime) < 8 do
                                TweenController.CreateDirect(enemyRootPart.CFrame * CFrame.new(0, 100, 0), false, isRaid)
                                task.wait(0.2)
                              end
                            end

                            if shouldLeave() then leaveCombat() return end
                            if Progression.equipped(LocalPlayer,weaponType) then
                            FastAttack:Attack(currentEnemy, strict and targetMobName or nil, options.CheckQuest)
                          else
                            _G.FastAttackTick=nil
                          end

                            if os.time() ~= lastAttackTick then
                              lastAttackTick = os.time()
                              mobStuckCounter += 1
                              mobAttackDuration += 1
                            end

                            if mobStuckCounter > 30 and currentEnemy.Name ~= "Core" then
                              break
                            end

                            task.wait(0.03)
                            continue
                          end
                        end
                      else
                        local weaponType = Progression.weapon(ScriptStorage,CurrentTask,isRaid)
                        FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(weaponType)

                        if not isRaid then
                          CombatController.FreezeMob(currentEnemy)
                        end

                        if (not disableBring and bringSession) and bringSession.Mobs then
                          for _, mob in ipairs(bringSession.Mobs) do
                            CombatController.FreezeMob(mob, bringSession.Anchor)
                          end
                        end

                        if isRaid and playerHumanoid.Health > 0 and playerHumanoid.Health < (playerHumanoid.MaxHealth * 0.45) then
                          local healStartTime = os.clock()
                          while playerHumanoid.Health > 0 and playerHumanoid.Health < (playerHumanoid.MaxHealth * 0.85) and (os.clock() - healStartTime) < 8 do
                            TweenController.CreateDirect(enemyRootPart.CFrame * CFrame.new(0, 100, 0), false, isRaid)
                            task.wait(0.2)
                          end
                        end

                        if shouldLeave() then leaveCombat() return end
                        if Progression.equipped(LocalPlayer,weaponType) then
                            FastAttack:Attack(currentEnemy, strict and targetMobName or nil, options.CheckQuest)
                          else
                            _G.FastAttackTick=nil
                          end

                        if os.time() ~= lastAttackTick then
                          lastAttackTick = os.time()
                          mobStuckCounter += 1
                          mobAttackDuration += 1
                        end

                        if mobStuckCounter > 30 and currentEnemy.Name ~= "Core" then
                          break
                        end

                        task.wait(0.03)
                        continue
                      end
                    else
                      return
                    end
                  end
                end

                TweenController.Hovering = false
                TweenController.HoverCFrame = nil
                return
              end

              CombatController.Attack = executeCombatAttack
            end
          LevelFarmTTL = 0
          LastTravel = os.time()
          LastQuestRefreshLevel = 0
          LastQuestRefreshTick = 0
          local v14
          v14 = nil
          local fn22

          fn22 = function(arg)
            if arg < 10 then
              return 4
            end

            if arg < 50 then
              return 1
            end

            if arg < 80 then
              return 2
            end
            return 4
          end

          local fn23

          fn23 = function(arg)
            local flag5 = SeaIndex ~= 1
            if flag5 then
              return flag5
            end
            local level

            if GetLiveLevel then
              level = (GetLiveLevel() or ScriptStorage.PlayerData.Level) or 0
            else
              level = ScriptStorage.PlayerData.Level or 0
            end

            return arg == fn22(level)
          end

          DragonTalonNeedsFireEssence = false
          LastUptimeTick = 0
          LastSideTaskTick = 0
          FunctionsHandler = {Initalized = false}
          local tbl7, tbl8, fn24, fn25, fn26, fn27, fn28, fn29, fn30, fn31

          do

            setmetatable(FunctionsHandler, {__index = function(arg, arg2)
              local QueryResult = rawget(arg, arg2)
              if QueryResult then
                return QueryResult
              end

              return {Register = function(arg3)
                if arg3 ~= false then
                  local Result = {CacheListener = {}, RealCache = {}, Methods = {}, Constants = {}, Events = {}, Initalized = true}

                  Result.RegisterMethod = function(arg4, arg5, arg6)
                    arg4.Methods[arg5] = {Name = arg5, Callback = arg6, Call = function(arg7, ...)
                      return arg7.Callback(...)
                    end, Events = {}}

                    return true
                  end

                  local function cannotChangeConstant()
                    assert(false, "cannot change constant value!")
                  end

                  setmetatable(Result.Constants, {__newindex = cannotChangeConstant})

                  Result.SaveConstant = function(arg4, arg5, arg6)
                    if arg4.Constants[arg5] then
                      return assert(false, "constant name was used before!")
                    end
                    rawset(arg4.Constants, arg5, arg6)
                  end

                  Result.Set = function(arg4, arg5, arg6)
                    arg4.CacheListener[arg5] = arg6
                    return arg6
                  end

                  local function get(arg4, arg5)
                    local v15 = arg4.Constants[arg5]
                    if v15 then
                      return v15
                    end
                    return arg4.RealCache[arg5]
                  end

                  Result.Get = get

                  local function addVariableChangeListener(arg4, arg5, arg6)
                    arg4.Events[arg5] = arg6
                  end

                  Result.AddVariableChangeListener = addVariableChangeListener
                  Result.CacheListener.__parent = Result

                  setmetatable(Result.CacheListener, {__newindex = function(arg4, arg5, arg6)
                    _ = arg4.__parent.Events[arg5] and arg4.__parent.Events[arg5](arg5, arg6)
                    arg4.__parent.RealCache[arg5] = arg6
                  end})

                  FunctionsHandler[arg2] = Result
                  return
                end
              end, Initalized = false}
            end})

            FunctionsHandler.SynchorizeUntilModuleLoaded = function(arg, arg2)
              local now4 = os.time()

              while not arg.Initalized do
                task.wait()
                local n3 = os.time() - now4
                assert(not (arg2 and (n3 > arg2)), "timed out")
              end
            end

            GetCurrentClaimQuest = function(...)
              return QuestController.GetCurrentClaimQuest(...)
            end

            FunctionsHandler.LocalPlayerController.Register()
            FunctionsHandler.ExpRedeem:Register()
            FunctionsHandler.LevelFarm:Register()
            FunctionsHandler.Yama:Register()
            FunctionsHandler.Tushita:Register()
            FunctionsHandler.CursedDualKatana:Register()
            FunctionsHandler.SoulGuitar:Register()
            FunctionsHandler.SecondSeaPuzzle:Register()
            FunctionsHandler.ColosseumPuzzle:Register()
            FunctionsHandler.Trevor:Register()
            FunctionsHandler.ThirdSeaPuzzle:Register()
            FunctionsHandler.PirateRaid:Register()
            FunctionsHandler.RaidController:Register()
            FunctionsHandler.MeleeBuyController:Register()
            FunctionsHandler.CannonBuyController:Register()
            FunctionsHandler.MeleesController:Register()
            FunctionsHandler.BossesTask:Register()
            FunctionsHandler.SpecialBossesTask:Register()
            FunctionsHandler.CollectDrops:Register()
            -- Targets from RealKid Auto_SwanGG, AutoKilo and TwinHook. No forced travel.
            FunctionsHandler.SecretQuest:Register()
            do
              local engine, nextTravel, nextStep, readyAt=nil,0,0,nil
              local function close()
                if engine then engine.stop() engine=nil end
              end
              local function phase(level,cap,complete,sea)
                if not Config.SecretQuest or level<2800 or level>=Config.MaxLevel then return end
                if cap and cap>=Config.MaxLevel then
                  if sea==1 then return "return" end
                  return
                end
                if sea==2 then return end
                if complete then return "replication" end
                if cap and level<cap then return end
                if sea~=1 then return "outbound" end
                return "moments"
              end
              FunctionsHandler.SecretQuest:RegisterMethod("Refresh",function()
                local level=tonumber(GetLiveLevel()) or 0
                local cap=tonumber(LocalPlayer:GetAttribute("LevelCap"))
                if cap and (cap<level or cap~=cap or cap==math.huge) then cap=nil end
                local complete=LocalPlayer:GetAttribute("CompletedMap")==true
                local state=phase(level,cap,complete,SeaIndex)
                if state~="moments" then close() end
                if not state then readyAt=nil return end
                if not readyAt then readyAt=os.clock()+5 end
                if os.clock()<readyAt then return "sync" end
                return state
              end)
              FunctionsHandler.SecretQuest:RegisterMethod("Start",function(state)
                if _G.Stop or not Config.SecretQuest then close() return end
                if state=="sync" then SetTask("MainTask","Secret • Đồng bộ cấp") return end
                if state=="replication" then SetTask("MainTask","Secret • Đã giải bản đồ, chờ LevelCap 3000") return end
                if state=="outbound" or state=="return" then
                  local going=state=="outbound"
                  SetTask("MainTask",going and "Secret • Trở về Sea 1" or "Secret • Trở về Sea 3 để lên 3000")
                  if os.clock()>=nextTravel then
                    nextTravel=os.clock()+20
                    Remotes.CommF_:InvokeServer(going and "TravelMain" or "TravelZou")
                  end
                  return
                end
                if os.clock()<nextStep then return end
                nextStep=os.clock()+0.5
                local character=LocalPlayer.Character
                local hum=character and character:FindFirstChildOfClass("Humanoid")
                if not hum or hum.Health<=0 or not character:FindFirstChild("HumanoidRootPart") then close() return end
                local ok,err=pcall(function()
                  if not engine then engine=createSecretEngine(LocalPlayer,FastAttack) end
                  engine.step(tonumber(GetLiveLevel()))
                end)
                if not ok then
                  if engine then engine.skip(20) end
                  nextStep=os.clock()+3
                  SetTask("MainTask","Secret • "..tostring(err):sub(-90))
                  Report("[Secret Quest] "..tostring(err))
                end
              end)
              task.spawn(function()
                while not _G.Stop do
                  task.wait(1)
                  if not Config.SecretQuest or CurrentTask~="SecretQuest" then close() end
                end
                close()
              end)
            end
            FunctionsHandler.ItemHunt:Register()
            do
              local retry, scanAt, cursor, inventoryAt = {}, 0, 1, 0
              local function owns(goal)
                local char = LocalPlayer.Character
                return (ScriptStorage.Backpack or {})[goal.item] or (ScriptStorage.Tools or {})[goal.item]
                  or (char and char:FindFirstChild(goal.item))
              end
              local function eligible(goal)
                return Config[goal.key] and goal.sea == SeaIndex and ScriptStorage.HuntInventoryReady and not owns(goal)
              end
              FunctionsHandler.ItemHunt:RegisterMethod("Refresh", function()
                if os.clock() < scanAt then return end
                scanAt = os.clock() + 2
                local goals = Config.HuntGoals
                if not ScriptStorage.HuntInventoryReady and os.clock() >= inventoryAt then
                  for _, g in ipairs(goals) do
                    if Config[g.key] and g.sea == SeaIndex then
                      inventoryAt = os.clock() + 20
                      pcall(RefreshInventory)
                      break
                    end
                  end
                end
                for offset = 0, #goals - 1 do
                  local i = (cursor + offset - 1) % #goals + 1
                  local goal = goals[i]
                  if eligible(goal) and os.clock() >= (retry[goal.key] or 0) then
                    local enemy = CombatController.FindLiveTarget(goal.boss)
                    if enemy then
                      if goal.key == "AutoSwanGlasses" and not FunctionsHandler.Trevor:Get("IsCompleted") then
                        retry[goal.key] = os.clock() + 30
                        if Remotes.CommF_:InvokeServer("TalkTrevor", "1") ~= 0 then
                          goal.note = "Cần mở cửa Trevor"
                          continue
                        end
                        FunctionsHandler.Trevor:Set("IsCompleted", true)
                      end
                      cursor = i % #goals + 1
                      return {goal = goal, enemy = enemy}
                    end
                  end
                end
              end)
              FunctionsHandler.ItemHunt:RegisterMethod("Start", function(job)
                local goal, enemy = job.goal, job.enemy
                local deadline = os.clock() + 12
                local function stopped()
                  return not eligible(goal) or os.clock() >= deadline or enemy.Name ~= goal.boss
                    or not enemy.Parent or enemy.Parent ~= Services.Workspace:FindFirstChild("Enemies")
                    or not CombatController.GetAliveMob(enemy)
                end
                if stopped() then return end
                retry[goal.key] = os.clock() + 20
                goal.note = "Đang săn"
                SetTask("MainTask", goal.item .. " • " .. goal.boss)
                local ok, err = pcall(CombatController.Attack, goal.boss, nil, nil, nil,
                  {TargetInstance=enemy, StrictTarget=true, StopCondition=stopped})
                goal.note = nil
                _G.FastAttackTick = nil
                if not ok then error(err) end
                if not enemy.Parent or not CombatController.GetAliveMob(enemy) then
                  retry[goal.key] = os.clock() + 15
                  task.delay(1, function() if not _G.Stop then pcall(RefreshInventory) end end)
                end
              end)
            end


            FunctionsHandler.UtillyItemsActivitation:Register()

            local function calculateTweenSpeed()
              local n3 = 0

              pcall(function()
                local guideModule = game:GetService("ReplicatedStorage"):FindFirstChild("GuideModule")

                if guideModule then
                  local v15 = getsenv(guideModule)

                  if v15 then
                    if v15._G then
                      if v15._G.ServerData then
                        if v15._G.ServerData.ExpBoost then
                          local n4 = tonumber(v15._G.ServerData.ExpBoost) or 0
                          local now4 = tonumber(v15._G.ServerData.ExpBoostTick) or tick()
                          n3 = math.max(0, math.floor((n4 - tick()) - now4))
                          return
                        end
                      end
                    end
                  end
                end
              end)

              return n3
            end

            local expCache = {nextFetch=0, codes={}, retry={}}
            local function fn33()
              if calculateTweenSpeed() > 0 then return end
              local tbl, seen = {}, {}
              local function fn34(code)
                local key = code:lower()
                if not seen[key] then
                  seen[key] = true
                  table.insert(tbl,code)
                end
              end
              if os.clock() >= expCache.nextFetch then
                expCache.nextFetch = os.clock() + 300
                pcall(function()
                  local url = "https://blox-fruits.fandom.com/api.php?action=parse&page=Codes&format=json"
                  local body
                  if type(request) == "function" then
                    local response = request({Url=url,Method="GET"})
                    if response and tonumber(response.StatusCode)==200 then body=response.Body end
                  else
                    body = game:HttpGet(url)
                  end
                  if type(body)~="string" or #body>2000000 then return end
                  local decoded = game:GetService("HttpService"):JSONDecode(body)
                  local html = decoded.parse.text["*"]
                  if type(html)~="string" then return end
                  local codes = {}
                  for row in html:gmatch("<tr[^>]*>(.-)</tr>") do
                    local code = row:match("<code>([%w_%-]+)</code>")
                    local text = row:gsub("<[^>]+>", " "):lower()
                    if code and #code<=64 and text:find("2%s*x%s*exp") and not text:find("expired",1,true) then
                      table.insert(codes,code)
                      if #codes >= 64 then break end
                    end
                  end
                  expCache.codes = codes
                  expCache.nextFetch = os.clock() + 3600
                end)
              end
              for _,code in ipairs(expCache.codes) do fn34(code) end
              for _, v15 in ipairs({"Sub2Fer999", "Enyu_is_Pro", "Magicbus", "JCWK", "Starcodeheo", "Bluxxy", "THELAUGHINGCAT", "axiore", "Sub2CaptainMaui", "sub2officialnoobie", "StrawHatMaine", "Sub2Daigrock", "TantaiGaming", "SUB2NOOBMASTER123", "sub2gamerrobot_exp1", "SUB2GAMERROBOT_EXP1", "easterexp", "kittgaming", "Sub2UncleKizaru", "CHANDLER", "SUB2DRAGONBALLZ", "SUB2PEYTON8432", "STRAWHATMAINO", "BLESSEDRNG", "FruitHub888", "lightningabuse", "thegreatace", "SEKTI_EXP1", "NEWTROLL", "ADMINHACKED", "youtuber_servcode", "EARN_FRUITS", "FIGHT4FRUIT", "NOOB2PRO", "TY_FOR_WATCHING", "KittGaming", "Sub2Gambit", "Axiore", "fudd10_v2", "FUDD10", "BIGNEWS", "DEVSCOOKING", "CODE_SLAYER", "15B_BESTBROTHERS", "CINCODEMAYO_BOOST", "ADMINGIVEAWAY", "GAMERROBOT_YT", "GAMER_ROBOT_1M", "UPD16", "1MLIKES_RESET", "2BILLION", "THIRDSEA"}) do
                if v15:lower():find("exp",1,true) then fn34(v15) end
              end

              local saved = Storage:Get("RedeemedExpCodes") or {}
              for _,code in ipairs(tbl) do
                if _G.Stop or calculateTweenSpeed()>0 then return end
                local key = code:lower()
                if not saved[code] and not saved[key] and os.clock()>=(expCache.retry[key] or 0) then
                  expCache.retry[key] = os.clock()+900
                  local ok, response = pcall(function() return Remotes.Redeem:InvokeServer(code) end)
                  task.wait(1)
                  local active = calculateTweenSpeed()>0
                  if ok and (response==true or active) then
                    saved[key]=true
                    Storage:Set("RedeemedExpCodes",saved)
                    Storage:Save()
                    if active then SetTask("SideTask","2x EXP Active ("..code..")") end
                  end
                  return
                end
              end
            end

            task.spawn(function()
              task.wait(3)

              while not _G.Stop do
                local level

                if GetLiveLevel then
                  level = (GetLiveLevel() or ScriptStorage.PlayerData.Level) or 0
                else
                  level = ScriptStorage.PlayerData.Level or 0
                end

                if level < MaxLevel then
                  if calculateTweenSpeed() == 0 then
                    pcall(fn33)
                  end
                end

                task.wait(10)
              end
            end)

            FunctionsHandler.LevelFarm:RegisterMethod("Refresh", function()
              if SeaIndex ~= 1 then
                if CombatController.IsRaidActive() then
                  return nil
                end
              end

              local raidController = FunctionsHandler.RaidController

              if raidController then
                if raidController.Initalized then
                  if raidController.Methods.IsLocked then
                    local ok, result = pcall(function()
                      return raidController.Methods.IsLocked:Call()
                    end)

                    if ok then
                      if result then
                        return nil
                      end
                    end
                  end
                end
              end

              local level

              if GetLiveLevel then
                level = (GetLiveLevel() or ScriptStorage.PlayerData.Level) or 0
              else
                level = ScriptStorage.PlayerData.Level or 0
              end

              if SeaIndex == 3 then
                if QuestController:IsUnderWaterQuest() then
                  return 5
                end
              end

              local v15 = fn22(level)

              if SeaIndex == 1 then
                if v14 then
                  if v14 ~= v15 then
                    TweenController.ClearGhost()
                  end
                end
              end

              v14 = v15
              return v15
            end)

            FunctionsHandler.LevelFarm:RegisterMethod("Start", function(arg)
              if fn23(arg) then
                local function fn34()
                  return not fn23(arg)
                end

                if SeaIndex ~= 1 then
                  if CombatController.IsRaidActive() then
                    return
                  end
                end

                local level = ScriptStorage.PlayerData.Level
                local flag5 = false

                if SeaIndex == 3 then
                  local bones = ScriptStorage.Backpack.Bones

                  if not bones then
                    bones = {Count = 0}
                  end

                  if bones.Count >= 50 then
                    local now4, n3

                    if ForceToRollBone then
                      now4 = os.time()
                      n3 = BonesCooldown

                      if n3 then
                        if n3 < now4 then
                          local response, v15, n4, v16 = Remotes.CommF_:InvokeServer("Bones", "Check")
                          local str4 = v16
                          n4 = n4 or 1

                          if tonumber(n4) ~= 0 then
                            local v17 = SetTask
                            local str5

                            if ScriptStorage.Tools["Fire Essence"] then
                              str5 = "Bones | Rolling Random Surprise"
                            elseif IsFireEssenceGave then
                              str5 = "Bones | Rolling Random Surprise"
                            elseif IsMeleePurchaseComplete("Dragon Talon") then
                              str5 = "Bones | Rolling Random Surprise"
                            else
                              str5 = "Bones | Rolling Random Surprise for Fire Essence"
                            end

                            v17("MainTask", str5)

                            local ok, result = pcall(function()
                              return Remotes.CommF_:InvokeServer("Bones", "Buy", 1, 1)
                            end)

                            flag5 = ok and (result == 1)
                            task.wait(0.3)
                            pcall(RefreshInventory)
                          else
                            str4 = str4 or "0:0"
                            local match, v17 = tostring(str4):match("(%d+):(%d+)")
                            local n5 = (tonumber(match) or 0) * 60
                            local n6 = tonumber(v17) or 0
                            BonesCooldown = os.time() + ((n5 + n6) * 60)
                          end
                        end
                      else
                        n3 = 0
                      end
                    elseif not ScriptStorage.Tools["Fire Essence"] then
                      if not IsFireEssenceGave then
                        if not IsMeleePurchaseComplete("Dragon Talon") then
                          now4 = os.time()
                          n3 = BonesCooldown

                          if not n3 then
                            n3 = 0
                          end
                        end
                      end
                    end
                  end
                end

                if SeaIndex == 3 then
                  if DragonTalonNeedsFireEssence then
                    if not ScriptStorage.Tools["Fire Essence"] then
                      if not IsFireEssenceGave then
                        if flag5 then
                          return
                        end
                        local count = (ScriptStorage.Backpack.Bones or {Count = 0}).Count

                        if count < 50 then
                          SetTask("MainTask", "Dragon Talon | Farming Bones for Fire Essence ( " .. (count .. " / 50 )"))
                          CombatController.Attack({"Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy"}, nil, nil, nil, {AllowBring = true})
                          return
                        end

                        local now4 = os.time()
                        local v15 = BonesCooldown

                        if v15 then
                          if v15 < now4 then
                            return
                          end
                        elseif now4 > 0 then
                          return
                        end

                        SetTask("SideTask", "Dragon Talon | Random Surprise cooldown")
                      end
                    end
                  end
                end

                if GodHumanFlag and (IsMeleePurchaseComplete("Godhuman") or ScriptStorage.Backpack.Godhuman) then GodHumanFlag=false end
                if GodHumanFlag then
                  local function fn35()
                    for pass=1,2 do
                      for _,name in ipairs({"Fish Tail","Dragon Scale","Magma Ore","Mystic Droplet"}) do
                        local goal=GodhumanMaterials[name]
                        if goal and (pass==2 or goal[2]==SeaIndex) and (tonumber((ScriptStorage.Backpack[name] or {}).Count) or 0)<goal[1] then
                          return name,goal
                        end
                      end
                    end
                  end

                  local v15, v16 = fn35()

                  if v15 then
                    if SeaIndex ~= v16[2] then
                      SetTask("MainTask", "Sea Travel | Godhuman Materials | Travelling to Sea " .. v16[2])
                      Remotes.CommF_:InvokeServer("Travel" .. SeaIndexes[v16[2]])
                      return
                    end

                    SetTask("MainTask", "Material Farming | Godhuman | " .. (v15 .. " | In Progress"))
                    local v17

                    if v16[4][3] <= level then
                      local active = GetCurrentClaimQuest()
                      if active then
                        for _,mob in ipairs(v16[3]) do
                          if questTargetMatches(active,mob) then
                            CombatController.Attack(mob,nil,nil,nil,{AllowBring=true,CheckQuest=true})
                            return
                          end
                        end
                        QuestController.AbandonQuest()
                        return
                      end

                      local v20 = ScriptStorage.NPCs[v16[4][4]]

                      if v20 then
                        local modelCFrame = safeInstanceCFrame(v20)

                        if modelCFrame then
                          TweenController.Create(modelCFrame + Vector3.new(0, 5, 3))
                          local now4 = os.clock()

                          while CaculateDistance(modelCFrame) > 12 do
                            if (os.clock() - now4) < 15 then
                              if LocalPlayer.Character then
                                local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                if humanoid then
                                  if humanoid.Health <= 0 then
                                    TweenController.ClearGhost()
                                    return
                                  end
                                  task.wait(0.1)
                                  continue
                                end

                                TweenController.ClearGhost()
                                return
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            break
                          end

                          if CaculateDistance(modelCFrame) > 15 then
                            return
                          end
                        else
                          Report("NPC missing: "..tostring(v16[4][4]))
                        end

                        task.wait(1)
                        QuestController.StartQuest(v16[4][1], v16[4][2])
                        task.wait(0.5)
                        return
                      end

                      Report("NPC missing: "..tostring(v16[4][4]))
                      task.wait(1)
                      QuestController.StartQuest(v16[4][1], v16[4][2])
                      task.wait(0.5)
                      return
                    end

                    v17 = v16[3]
                    CombatController.Attack(v17, nil, nil, nil, {AllowBring = true})
                    return
                  end

                  GodHumanFlag = false
                  SetTask("SideTask", "Godhuman materials ready; waiting for MeleeBuyController")
                  return
                end

                local v15 = LastTravel

                if (os.time() - v15) > 60 then
                  LastTravel = os.time()

                  local currentSeaCap = Config.SeaQuestLevelCaps and Config.SeaQuestLevelCaps[SeaIndex]
                  local currentSeaQuestlineComplete = not Config.CompleteSeaQuestlineBeforeTravel
                    or (currentSeaCap and level >= currentSeaCap)

                  if level >= 1500 then
                    if SeaIndex ~= 2 then
                      if level >= 700 then
                        if SeaIndex == 1 and currentSeaQuestlineComplete then
                          SetTask("MainTask", "Sea Travel | Teleporting to Second Sea")
                          Remotes.CommF_:InvokeServer("TravelDressrosa")
                        end
                      end
                    else
                      -- Library Key chỉ phục vụ Death Step. Tiến độ Zou quyết định việc sang biển 3.
                      if currentSeaQuestlineComplete and Remotes.CommF_:InvokeServer("ZQuestProgress","Check")==1 then
                        Remotes.CommF_:InvokeServer("TravelZou")
                        SetTask("MainTask","Sea Travel | Teleporting to Third Sea")
                      end
                      end

                      elseif level >= 700 then
                    if SeaIndex == 1 and currentSeaQuestlineComplete then
                      SetTask("MainTask", "Sea Travel | Teleporting to Second Sea")
                      Remotes.CommF_:InvokeServer("TravelDressrosa")
                    end
                  end
                end

                if level >= MaxLevel and SeaIndex==3 then
                  if (ScriptStorage.Backpack.Bones or {Count = 0}).Count >= 500 then
                    SetTask("MainTask", "Fragments Farming | Cake Prince | Dough King")
                    local cakePrince = ScriptStorage.Enemies["Cake Prince"]

                    if cakePrince then
                      if cakePrince:FindFirstChild("Humanoid") then
                        if cakePrince.Humanoid.Health > 0 then
                          CombatController.Attack(cakePrince.Name, nil, nil, nil, {AllowBring = false})
                          return
                        end
                      end
                    else
                      cakePrince = ScriptStorage.Enemies["Dough King"]

                      if cakePrince then
                        if cakePrince:FindFirstChild("Humanoid") then
                          if cakePrince.Humanoid.Health > 0 then
                            CombatController.Attack(cakePrince.Name, nil, nil, nil, {AllowBring = false})
                            return
                          end
                        end
                      end
                    end

                    local active = GetCurrentClaimQuest()
                    if active then
                      for _, mob in ipairs({"Cookie Crafter", "Baking Staff", "Cake Guard", "Head Baker"}) do
                        if questTargetMatches(active, mob) then
                          CombatController.Attack(mob, nil, nil, nil, {AllowBring = true, CheckQuest = true})
                          Remotes.CommF_:InvokeServer("CakePrinceSpawner")
                          return
                        end
                      end
                      QuestController.AbandonQuest()
                      task.wait(0.5)
                      return
                    end

                    local cakeQuestGiver1 = ScriptStorage.NPCs["Cake Quest Giver 1"]

                    if cakeQuestGiver1 then
                        local modelCFrame = safeInstanceCFrame(cakeQuestGiver1)

                      if modelCFrame then
                        TweenController.Create(modelCFrame + Vector3.new(0, 5, 3))
                        local now4 = os.clock()

                        while CaculateDistance(modelCFrame) > 12 do
                          if (os.clock() - now4) < 15 then
                            if LocalPlayer.Character then
                              local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                              if humanoid then
                                if humanoid.Health <= 0 then
                                  TweenController.ClearGhost()
                                  return
                                end
                                task.wait(0.1)
                                continue
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            TweenController.ClearGhost()
                            return
                          end

                          break
                        end

                        if CaculateDistance(modelCFrame) > 15 then
                          return
                        end
                      else
                        Report("NPC Cake Quest Giver 1 not found")
                      end

                      task.wait(1)
                      QuestController.StartQuest("CakeQuest1", 1)
                      task.wait(0.5)
                      return
                    end

                    Report("NPC Cake Quest Giver 1 not found")
                    task.wait(1)
                    QuestController.StartQuest("CakeQuest1", 1)
                    task.wait(0.5)
                    return
                  end
                end

                if Config.FarmBoneForx2EXP and (level >= 2025) and ((calculateTweenSpeed() == 0) or (level == MaxLevel)) then
                  local bones = ScriptStorage.Backpack.Bones or {Count = 0}

                  if bones.Count < 500 then
                    SetTask("MainTask", "Resource Farming | Bones | For X2 Mastery/Beli")
                    CurrentClaimQuest3 = GetCurrentClaimQuest(true)

                    if CurrentClaimQuest3 then
                      if questTargetMatches(CurrentClaimQuest3, "Demonic Soul") then
                        CombatController.Attack("Demonic Soul", nil, nil, nil, {AllowBring = true, CheckQuest = true})
                        return
                      end
                      QuestController.AbandonQuest()
                      return
                    end

                    local hauntedCastleQuestGiver2 = ScriptStorage.NPCs["Haunted Castle Quest Giver 2"]

                    if hauntedCastleQuestGiver2 then
                        local modelCFrame = safeInstanceCFrame(hauntedCastleQuestGiver2)

                      if modelCFrame then
                        TweenController.Create(modelCFrame + Vector3.new(0, 5, 3))
                        if CaculateDistance(modelCFrame) >= 20 then
                          return
                        end
                        task.wait(1)
                      else
                        Report("NPC HauntedQuest2 not found")
                      end

                      QuestController.StartQuest("HauntedQuest2", 1)
                      return
                    end

                    Report("NPC HauntedQuest2 not found")
                    QuestController.StartQuest("HauntedQuest2", 1)
                    return
                  end
                end

                if level and level >= Config.MaxLevel then SetTask("MainTask","Đã đạt cấp "..Config.MaxLevel) return end
                if arg ~= 1 then
                  if arg ~= 2 then
                    if arg ~= 3 then
                      if arg ~= 5 then
                        if arg ~= 4 then
                          return
                        end
                        local v16 = GetLiveLevel()
                        if fn34() then
                          return
                        end
                        local n3, fn35

                        if v16 ~= LastQuestRefreshLevel then

                          fn35 = function()
                            QuestController:RefreshQuest()
                          end

                          pcall(fn35)
                          LastQuestRefreshLevel = v16
                          LastQuestRefreshTick = os.time()
                        else
                          local v17 = LastQuestRefreshTick

                          if (os.time() - v17) > 20 then

                            fn35 = function()
                              QuestController:RefreshQuest()
                            end

                            pcall(fn35)
                            LastQuestRefreshLevel = v16
                            LastQuestRefreshTick = os.time()
                          end
                        end

                        local currentQuest, v17, v18, v19, v20 = QuestController:GetCurrentQuest()
                        local currentNpc = v17

                        if currentQuest then
                          if v20 then
                            local v22, v23 = GetCurrentClaimQuest()
                            if fn34() then
                              return
                            end

                            if v22 then
                              if not questTargetMatches(v22, currentQuest) then
                                warn("Quest target mismatch; abandoning old quest Raw=", v23, " Current=", v22, " Expected=", currentQuest, " Q=", v18)
                                QuestController.AbandonQuest()
                                task.wait(0.35)

                                pcall(function()
                                  QuestController:RefreshQuest()
                                end)

                                LastQuestRefreshLevel = ScriptStorage.PlayerData.Level
                                LastQuestRefreshTick = os.time()
                                return
                              end
                            else
                              if not currentNpc then
                                pcall(function()
                                  QuestController:RefreshQuest()
                                end)

                                currentNpc = QuestController.CurrentNpc
                                if not currentNpc then
                                  resetCurrentQuest("lvl4_npcpos_nil", "[L4] NpcPosition nil Q," .. (tostring(v18) .. (" idx," .. (tostring(v19) .. (" " .. tostring(v20))))))
                                  return Report("failed to get npc position quest 528")
                                end
                              end

                              if fn34() then
                                return
                              end
                              SetTask("MainTask", "Level Farming | " .. (currentQuest .. " | Claiming Quest"))
                              TweenController.Create(currentNpc + Vector3.new(0, 5, 3))
                              local now4 = os.clock()

                              while CaculateDistance(currentNpc) > 12 do
                                if (os.clock() - now4) < 20 then
                                  if fn34() then
                                    return
                                  end
                                  local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                                  local humanoidRootPart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                                  if humanoid then
                                    if humanoid.Health <= 0 then
                                      TweenController.ClearGhost()
                                      return
                                    end

                                    if humanoidRootPart then
                                      if SeaIndex ~= 1 then
                                        if CombatController.IsRaidActive() then
                                          TweenController.ClearGhost()
                                          return
                                        end
                                      end
                                    end

                                    if not TweenController.Playing then
                                      if CaculateDistance(currentNpc) > 12 then
                                        TweenController.Create(currentNpc + Vector3.new(0, 5, 3))
                                      end
                                    end

                                    task.wait(0.1)
                                    continue
                                  end

                                  TweenController.ClearGhost()
                                  return
                                end

                                break
                              end

                              if fn34() then
                                return
                              end

                              if CaculateDistance(currentNpc) > 15 then
                                resetCurrentQuest("lvl4_claim_retry_exhausted", "[L4] claim max try d=" .. (string.format("%.0f", CaculateDistance(currentNpc)) .. (" " .. currentQuest)))
                                return
                              end
                              task.wait(2)
                              if fn34() then
                                return
                              end
                              LevelFarmTTL = 0
                              QuestController.StartQuest(v18, v19)
                              if fn34() then
                                return
                              end
                              task.wait(1)
                              if fn34() then
                                return
                              end

                              if not GetCurrentClaimQuest() then
                                task.wait(0.5)
                                if fn34() then
                                  return
                                end
                                QuestController.StartQuest(v18, v19)
                                if fn34() then
                                  return
                                end
                                task.wait(1)
                                if fn34() then
                                  return
                                end

                                if not GetCurrentClaimQuest() then
                                  return
                                end
                              end
                            end

                            SetTask("MainTask", "Level Farming | " .. (currentQuest .. " | Defeating Enemies"))
                            local now4 = os.time()
                            CombatController.Attack(currentQuest, nil, nil, nil, {AllowBring = true, CheckQuest = true, StopCondition = fn34, FarmAnchor = currentNpc})
                            LevelFarmTTL = (LevelFarmTTL + os.time()) - now4
                            return
                          end
                        end

                        local str4 = tostring(currentQuest)
                        resetCurrentQuest("lvl4_no_montitle", "[L4] no Task Mon," .. (str4 .. (" Tit," .. (tostring(v20) .. (" id," .. (tostring(QuestController.CurrentQuestId) .. (" i," .. (tostring(QuestController.CurrentLevel) .. ("," .. tostring(QuestController.CurrentQuests[QuestController.CurrentLevel] and QuestController.CurrentQuests[QuestController.CurrentLevel].Name))))))))))
                        return
                      end

                      local v16 = GetLiveLevel()

                      if v16 ~= LastQuestRefreshLevel then
                        pcall(function()
                          QuestController:RefreshQuest()
                        end)

                        LastQuestRefreshLevel = v16
                        LastQuestRefreshTick = os.time()
                      else
                        local v17 = LastQuestRefreshTick

                        if (os.time() - v17) > 20 then
                          pcall(function()
                            QuestController:RefreshQuest()
                          end)

                          LastQuestRefreshLevel = v16
                          LastQuestRefreshTick = os.time()
                        end
                      end

                      local currentQuest, v17, v18, v19, v20 = QuestController:GetCurrentQuest()
                      local cframe = v17

                      if currentQuest then
                        if v20 then
                          if questAllowMap[tostring(v18)] then
                            if stripQuestSpaces() then
                              local v22, v23 = GetCurrentClaimQuest()

                              if v22 then
                                if not questTargetMatches(v22, currentQuest) then
                                  warn("Underwater quest target mismatch; abandoning old quest Raw=", v23, " Current=", v22, " Expected=", currentQuest, " Q=", v18)
                                  QuestController.AbandonQuest()
                                  task.wait(0.35)

                                  pcall(function()
                                    QuestController:RefreshQuest()
                                  end)

                                  LastQuestRefreshLevel = ScriptStorage.PlayerData.Level
                                  LastQuestRefreshTick = os.time()
                                  return
                                end
                              else
                                local v24

                                if cframe then
                                  if not cframe then
                                    v24 = workspace.Enemies:FindFirstChild(currentQuest)

                                    if v24 then
                                      if v24:FindFirstChild("HumanoidRootPart") then
                                        cframe = (v24.HumanoidRootPart.CFrame + Vector3.new(0, 20, 0)) or CFrame.new(11256, -2138, 9888)
                                      else
                                        cframe = CFrame.new(11256, -2138, 9888)
                                      end
                                    else
                                      cframe = CFrame.new(11256, -2138, 9888)
                                    end
                                  end
                                else
                                  cframe = matchQuestTitle(questNameOverrides[tostring(v18)])

                                  if cframe then
                                    if not cframe then
                                      v24 = workspace.Enemies:FindFirstChild(currentQuest)

                                      if v24 then
                                        if v24:FindFirstChild("HumanoidRootPart") then
                                          cframe = (v24.HumanoidRootPart.CFrame + Vector3.new(0, 20, 0)) or CFrame.new(11256, -2138, 9888)
                                        end
                                      else
                                        cframe = CFrame.new(11256, -2138, 9888)
                                      end
                                    end
                                  elseif stripQuestSpaces() then
                                    if workspace:FindFirstChild("NPCs") then
                                      for _, child in ipairs(workspace.NPCs:GetChildren()) do
                                        if normQuestName(child:GetPivot().Position) then
                                          if child.Name:lower():find("quest") then
                                            cframe = child:GetPivot()
                                            break
                                          elseif child.Name:lower():find("giver") then
                                            cframe = child:GetPivot()
                                            break
                                          end
                                        end
                                      end

                                      if not cframe then
                                        v24 = workspace.Enemies:FindFirstChild(currentQuest)

                                        if v24 then
                                          if v24:FindFirstChild("HumanoidRootPart") then
                                            cframe = (v24.HumanoidRootPart.CFrame + Vector3.new(0, 20, 0)) or CFrame.new(11256, -2138, 9888)
                                          end
                                        else
                                          cframe = CFrame.new(11256, -2138, 9888)
                                        end
                                      end
                                    elseif not cframe then
                                      v24 = workspace.Enemies:FindFirstChild(currentQuest)

                                      if v24 then
                                        if v24:FindFirstChild("HumanoidRootPart") then
                                          cframe = (v24.HumanoidRootPart.CFrame + Vector3.new(0, 20, 0)) or CFrame.new(11256, -2138, 9888)
                                        end
                                      else
                                        cframe = CFrame.new(11256, -2138, 9888)
                                      end
                                    end
                                  elseif not cframe then
                                    v24 = workspace.Enemies:FindFirstChild(currentQuest)

                                    if v24 then
                                      if v24:FindFirstChild("HumanoidRootPart") then
                                        cframe = (v24.HumanoidRootPart.CFrame + Vector3.new(0, 20, 0)) or CFrame.new(11256, -2138, 9888)
                                      end
                                    else
                                      cframe = CFrame.new(11256, -2138, 9888)
                                    end
                                  end
                                end

                                SetTask("MainTask", "Level Farming | Under Water | " .. (currentQuest .. " | Claiming Quest"))
                                TweenController.Create(cframe + Vector3.new(0, 5, 3))
                                local now4 = os.clock()

                                while CaculateDistance(cframe) > 12 do
                                  if (os.clock() - now4) < 20 then
                                    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                                    local character = LocalPlayer.Character

                                    if character then
                                      character = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                                      if not humanoid then
                                        TweenController.ClearGhost()
                                        return
                                      end
                                    elseif not humanoid then
                                      TweenController.ClearGhost()
                                      return
                                    end

                                    if humanoid.Health <= 0 then
                                      TweenController.ClearGhost()
                                      return
                                    end

                                    if character then
                                      if SeaIndex ~= 1 then
                                        if CombatController.IsRaidActive() then
                                          TweenController.ClearGhost()
                                          return
                                        end
                                      end
                                    end

                                    if not TweenController.Playing then
                                      if CaculateDistance(cframe) > 12 then
                                        TweenController.Create(cframe + Vector3.new(0, 5, 3))
                                      end
                                    end

                                    task.wait(0.1)
                                    continue
                                  end

                                  break
                                end

                                if CaculateDistance(cframe) > 15 then
                                  resetCurrentQuest("lvl5_claim_retry_exhausted", "[L5] claim max try d=" .. (string.format("%.0f", CaculateDistance(cframe)) .. (" " .. currentQuest)))
                                  return
                                end
                                task.wait(2)
                                LevelFarmTTL = 0
                                QuestController.StartQuest(v18, v19)
                                task.wait(1)

                                if not GetCurrentClaimQuest() then
                                  task.wait(0.5)
                                  QuestController.StartQuest(v18, v19)
                                  task.wait(1)
                                  if not GetCurrentClaimQuest() then
                                    return
                                  end
                                end
                              end

                              SetTask("MainTask", "Level Farming | Under Water | " .. (currentQuest .. " | Defeating Enemies"))
                              local now4 = os.time()
                              CombatController.Attack(currentQuest, nil, nil, nil, {AllowBring = true, CheckQuest = true, FarmAnchor = cframe})
                              LevelFarmTTL = (LevelFarmTTL + os.time()) - now4
                              return
                            end

                            SetTask("MainTask", "Level Farming | Under Water | Entering Submerged")
                            trySubmarineTravel(Vector3.new(11256, -2138, 9888))
                            return
                          end
                        end
                      end

                      pcall(function()
                        QuestController:RefreshQuest()
                      end)

                      if FunctionsHandler.LevelFarm then
                        if FunctionsHandler.LevelFarm.Methods then
                          if FunctionsHandler.LevelFarm.Methods.Start then
                            return FunctionsHandler.LevelFarm.Methods.Start.Callback(4)
                          end
                        end
                      end

                      return
                    end

                    SetTask("MainTask", "Level Farming | Skip Mode | Floor " .. arg)
                    CombatController.Attack({"God's Guard", "Shanda", "Royal Soldier", "Royal Squad"}, nil, nil, nil, {AllowBring = true, StopCondition = fn34})
                    return
                  end

                  SetTask("MainTask", "Level Farming | Skip Mode | Floor " .. arg)
                  CombatController.Attack("God's Guard", nil, nil, nil, {AllowBring = true, StopCondition = fn34})
                  return
                end

                SetTask("MainTask", "Level Farming | Skip Mode | Floor " .. arg)
                local mob = CombatController.FindLiveTarget("Sky Bandit")
                if mob then
                  CombatController.Attack("Sky Bandit", nil, nil, nil, {AllowBring=true,TargetInstance=mob,StopCondition=fn34})
                  return
                end
                local standby = CombatController.GetStandbyFrame("Sky Bandit")
                if standby and (not TweenController.Playing or not tweenTargetInstance
                    or (tweenTargetInstance.Position-standby.Position).Magnitude>8) then
                  TweenController.Create(standby)
                end
                task.wait(0.5)
              end
            end)

            FunctionsHandler.LocalPlayerController:RegisterMethod("EquipTool", function(arg)
              if not LocalPlayer.Character then
                return
              end
              local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
              if not humanoid then
                return
              end

              local targetMelee = ((arg == "Melee") and (ScriptStorage.TargetMelee or arg)) or arg
              local character = LocalPlayer.Character
              local tool = character and character:FindFirstChildOfClass("Tool")

              if tool then
                if (arg == "Melee") and ScriptStorage.TargetMelee then
                  if (tool.Name == targetMelee) or (NormalizeMeleeName(tool.Name) == targetMelee) then
                    return
                  end
                elseif (tool.ToolTip == arg) or (tool.Name == tostring(arg)) or (NormalizeMeleeName(tool.Name) == tostring(arg)) then
                  return
                end
              end

              local backpack = LocalPlayer.Backpack
              if backpack then
                for _, v17 in ipairs(backpack:GetChildren()) do
                  if v17:IsA("Tool") and (v17.Name ~= "Tool") then
                    if (arg == "Melee") and ScriptStorage.TargetMelee then
                      if (v17.Name == targetMelee) or (NormalizeMeleeName(v17.Name) == targetMelee) then
                        humanoid:EquipTool(v17)
                        return
                      end
                    elseif (v17.Name == tostring(arg)) or (v17.ToolTip == arg) or (NormalizeMeleeName(v17.Name) == tostring(arg)) then
                      humanoid:EquipTool(v17)
                      return
                    end
                  end
                end
              end

              if (arg == "Melee") and ScriptStorage.TargetMelee and character then
                local targetMelee2 = ScriptStorage.TargetMelee
                if targetMelee2 ~= "Electro" then
                  local num = tonumber(ScriptStorage.Melees[targetMelee2]) or 0
                  if ScriptStorage.MeleesOwned[targetMelee2] or (num > 0) or IsMeleePurchaseComplete(targetMelee2) then
                    local v15 = MeleePrices[targetMelee2]
                    if v15 and v15.Buy then
                      pcall(v15.Buy)
                      task.wait(0.1)
                      pcall(v15.Buy)
                    else
                      local v16 = GetMeleeIdByName(targetMelee2)
                      if v16 then
                        pcall(function()
                          Remotes.CommF_:InvokeServer("Buy" .. v16)
                        end)
                        task.wait(0.1)
                        pcall(function()
                          Remotes.CommF_:InvokeServer("Buy" .. v16, true)
                        end)
                      end
                    end

                    task.wait(0.15)
                    backpack = LocalPlayer.Backpack
                    if backpack then
                      for _, v17 in ipairs(backpack:GetChildren()) do
                        if v17:IsA("Tool") then
                          if (v17.Name == targetMelee2) or (NormalizeMeleeName(v17.Name) == targetMelee2) then
                            humanoid:EquipTool(v17)
                            return
                          end
                        end
                      end
                    end
                  end
                end
              end
            end)

            local hakiToggleState = {BusoAttemptAt = 0, ObservationAttemptAt = 0}

            local function isBusoActive()
              local character = LocalPlayer.Character
              if not character then
                return false
              end

              if character:FindFirstChild("_BusoLayer1") or character:FindFirstChild("HasBuso") then
                return true
              end

              local ok, hasTag = pcall(function()
                return LocalPlayer:HasTag("Buso")
              end)
              return ok and hasTag == true
            end

            local function isObservationActive()
              local ok, active = pcall(function()
                local events = Services.ReplicatedStorage:FindFirstChild("Events")
                local detector = events and events:FindFirstChild("IsObservationActive")
                if detector and detector:IsA("BindableFunction") then
                  return detector:Invoke()
                end
                return nil
              end)

              if ok and active ~= nil then
                return active == true
              end

              local lighting = game:GetService("Lighting")
              local blur = lighting:FindFirstChild("Blur")
              return blur ~= nil and blur:IsA("BlurEffect") and blur.Enabled == true
            end

            local function toggleObservation()
              local character = LocalPlayer.Character
              if not character or character:FindFirstChild("KenDisabled") or isObservationActive() then
                return
              end

              local ok, globalModule = pcall(function()
                local globalScript = Services.ReplicatedStorage:FindFirstChild("Global")
                return globalScript and require(globalScript)
              end)
              if not ok or type(globalModule) ~= "table" or not globalModule.OM then
                return
              end

              pcall(function()
                globalModule.OM:setActive(true)
              end)
              pcall(function()
                Remotes.CommE:FireServer("Ken", true)
              end)
            end

            FunctionsHandler.LocalPlayerController:RegisterMethod("ToggleAbilities", function(arg, arg2)
              if not arg2 then
                return
              end

              local now4 = os.clock()
              if arg == "Buso" then
                if isBusoActive() or (now4 - hakiToggleState.BusoAttemptAt) < 1.5 then
                  return
                end

                hakiToggleState.BusoAttemptAt = now4
                pcall(function()
                  Remotes.CommF_:InvokeServer("Buso")
                end)
              elseif arg == "Observation" then
                if isObservationActive() or (now4 - hakiToggleState.ObservationAttemptAt) < 2 then
                  return
                end

                hakiToggleState.ObservationAttemptAt = now4
                toggleObservation()
              end
            end)

            FunctionsHandler.LocalPlayerController:RegisterMethod("ConfigurationAbilitiesToggle", function()
              local hakiConfig = Config["Buy Haki"] or {}
              FunctionsHandler.LocalPlayerController.Methods.ToggleAbilities:Call("Buso", hakiConfig.Buso ~= false)
              FunctionsHandler.LocalPlayerController.Methods.ToggleAbilities:Call("Observation", hakiConfig.Observation ~= false)
            end)

            ensureCombatHaki = function()
              local hakiConfig = Config["Buy Haki"] or {}
              if hakiConfig.Buso ~= false then
                FunctionsHandler.LocalPlayerController.Methods.ToggleAbilities:Call("Buso", true)
              end
              if hakiConfig.Observation ~= false then
                FunctionsHandler.LocalPlayerController.Methods.ToggleAbilities:Call("Observation", true)
              end
            end

            MeleeBuyRefreshCache = {CheckedAt = 0, Result = nil}
            MeleeBuyBusy = false
            MeleeBuyBusyAt = 0
            MeleeBuyRetryAfter = {}
            tbl7 = {}
            tbl8 = {}
            MeleeBuyPendingName = nil
            MeleeEquipBusyName = nil

            fn24 = function()
              local genv3

              if type(getgenv) ~= "function" then
                genv3 = _G
              else
                genv3 = getgenv() or _G
              end

              genv3.AndepzaiMeleeBuyPending = genv3.AndepzaiMeleeBuyPending or {}
              return genv3.AndepzaiMeleeBuyPending
            end

            GetMeleeBuyPending = function()
              local v15 = fn24()
              local v16 = MeleeBuyPendingName
              if v16 then
                return v16
              end
              return v15.Name
            end

            fn25 = function(arg)
              local v15 = fn24()

              if arg then
                if v15.Name == arg then
                  v15.Name = nil
                end

                if MeleeBuyPendingName ~= arg then
                  return
                end
                MeleeBuyPendingName = nil
                return
              end

              v15.Name = nil
              MeleeBuyPendingName = nil
            end

            MeleeNPCMap = {["Black Leg"] = "Dark Step Teacher", Electro = "Mad Scientist", ["Fishman Karate"] = "Water Kung-fu Teacher", ["Dragon Claw"] = "Sabi", Superhuman = "Martial Arts Master", ["Death Step"] = "Phoeyu, the Reformed", ["Sharkman Karate"] = "Sharkman Teacher", ["Electric Claw"] = "Previous Hero", ["Dragon Talon"] = "Uzoth", Godhuman = "Ancient Monk"}
            MeleeNPCSeaMap = {["Black Leg"] = {1, 2, 3}, Electro = {1, 2, 3}, ["Fishman Karate"] = {1, 2, 3}, ["Dragon Claw"] = {2, 3}, Superhuman = {2, 3}, ["Death Step"] = {2, 3}, ["Sharkman Karate"] = {2, 3}, ["Electric Claw"] = 3, ["Dragon Talon"] = 3, Godhuman = 3}
            MeleeNPCCFrameFallbacks = {Electro = CFrame.new(-4607.82275, 872.542297, -1667.55688), ["Electric Claw"] = CFrame.new(-10371.6211, 331.301849, -10131.6211)}
            ElectricClawMansionCFrame = CFrame.new(-12547.71, 290.139008, -7487.06494)
            local tbl = {{"Black Leg", "Electro", "Fishman Karate"}, {"Black Leg", "Electro", "Fishman Karate", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate"}, {"Black Leg", "Electro", "Fishman Karate", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon", "Godhuman"}}
            Progression.styles=tbl
            local tbl9 = {}

            local function fn34(arg)
              if not arg then
                return
              end

              local ok, result = pcall(function()
                if arg:IsA("Model") then
                  return safeInstanceCFrame(arg)
                end

                if arg:IsA("BasePart") then
                  return arg.CFrame
                end
                local humanoidRootPart = arg:FindFirstChild("HumanoidRootPart")

                if not humanoidRootPart then
                  humanoidRootPart = arg:FindFirstChildWhichIsA("BasePart", true)
                  if not humanoidRootPart then
                    return humanoidRootPart
                  end
                end

                return humanoidRootPart.CFrame
              end)

              if ok then
                return result
              end
            end

            fn26 = function()
              local ok, result = pcall(function()
                return Remotes.CommF_:InvokeServer("ElectroQuestState")
              end)

              if ok then
                return result
              end
              return nil
            end

            fn27 = function()
              local tbl10 = {}
              local tbl11 = {}

              local function fn35(arg, arg2)
                if arg then
                  if arg:IsA("BasePart") then
                    if arg.Parent then
                      if tbl11[arg] then
                        return
                      end
                      tbl11[arg] = true
                      table.insert(tbl10, {Part = arg, Priority = arg2 or 10})
                      return
                    end

                    return
                  end

                  return
                end
              end

              pcall(function()
                local bonusMoments = game:GetService("ReplicatedStorage"):FindFirstChild("BonusMoments")

                if bonusMoments then
                  local electricFightingTeacher = bonusMoments:FindFirstChild("Electric Fighting Teacher")

                  if electricFightingTeacher then
                    if getupvalues then
                      local module = require(electricFightingTeacher)

                      if module then
                        if module.RemoteEvents then
                          if module.RemoteEvents.Charge then
                            for _, v15 in pairs(getupvalues(module.RemoteEvents.Charge)) do
                              if type(v15) == "table" then
                                for k, v16 in pairs(v15) do
                                  if typeof(k) == "Instance" then
                                    if k:IsA("BasePart") then
                                      if k.Parent then
                                        if v16 == true then
                                          fn35(k, 1)
                                        end
                                      end
                                    end
                                  end
                                end
                              end
                            end

                            return
                          end
                        end
                      end
                    end
                  end
                end
              end)

              local position

              if LocalPlayer.Character then
                local humanoidRootPart = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart then
                  position = humanoidRootPart.Position or Vector3.new(-4800, 950, -1800)
                else
                  position = Vector3.new(-4800, 950, -1800)
                end
              else
                position = Vector3.new(-4800, 950, -1800)
              end

              table.sort(tbl10, function(arg, arg2)
                if arg.Priority ~= arg2.Priority then
                  return arg.Priority < arg2.Priority
                end
                return (arg.Part.Position - position).Magnitude < (arg2.Part.Position - position).Magnitude
              end)

              local tbl12 = {}

              for _, v15 in ipairs(tbl10) do
                table.insert(tbl12, v15.Part)
              end

              return tbl12
            end

            local function fn35(arg)
              local v15 = MeleeNPCSeaMap[arg]

              if type(v15) ~= "table" then
                if v15 then
                  return {v15}
                end
                return {}
              end

              return v15
            end

            local function fn36(arg, arg2)
              for _, v15 in ipairs(fn35(arg)) do
                if v15 ~= arg2 then
                  continue
                end
                return true
              end

              return false
            end

            local function fn37(arg)
              if fn36(arg, SeaIndex) then
                return
              end

              for _, v15 in ipairs(fn35(arg)) do
                if v15 ~= SeaIndex then
                  return v15
                end
              end
            end

            local function fn38(arg, arg2, arg3)
              local v15 = fn34(arg2)
              if v15 then
                tbl9[arg] = {Instance = arg2, CFrame = v15, Sea = SeaIndex, Source = arg3, UpdatedAt = os.clock()}
                return v15, arg2
              end
            end

            local function fn39(arg, arg2)
              local v15 = tbl9[arg]

              if v15 then
                if typeof(v15) ~= "Instance" then
                  if type(v15) ~= "table" then
                    return
                  end

                  if v15.Instance then
                    local v16 = fn34(v15.Instance)

                    if v16 then
                      v15.CFrame = v16
                      v15.Sea = v15.Sea or SeaIndex
                      v15.UpdatedAt = os.clock()
                      return v16, v15.Instance
                    end
                  end

                  if v15.CFrame then
                    if not arg2 then
                      return v15.CFrame, v15.Instance
                    end

                    if v15.Sea == SeaIndex then
                      return v15.CFrame, v15.Instance
                    end
                  end

                  return
                end

                local v16 = fn34(v15)
                if v16 then
                  tbl9[arg] = {Instance = v15, CFrame = v16, Sea = SeaIndex, Source = "legacy", UpdatedAt = os.clock()}
                  return v16, v15
                end
                return
              end
            end

            local function fn40(arg, arg2)
              local v15 = MeleeNPCMap[arg]

              if v15 then
                local npCs = workspace:FindFirstChild("NPCs")
                local v16, v17 = fn38(arg, npCs and npCs:FindFirstChild(v15), "workspace")
                if v16 then
                  return v16, v17
                end

                if arg2 then
                  local npCs2 = game:GetService("ReplicatedStorage"):FindFirstChild("NPCs")
                  local v18

                  if npCs2 then
                    v18 = npCs2:FindFirstChild(v15) or game:GetService("ReplicatedStorage"):FindFirstChild(v15)
                  else
                    v18 = game:GetService("ReplicatedStorage"):FindFirstChild(v15)
                  end

                  local v19, v20 = fn38(arg, v18, "replicated")
                  if v19 then
                    return v19, v20
                  end
                end

                return
              end
            end

            local function fn41(arg)
              if fn40(arg, fn36(arg, SeaIndex)) then
                return true
              end

              if fn39(arg, true) then
                return true
              end
              return false
            end

            fn28 = function(arg)
              local v15 = fn36(arg, SeaIndex)
              local v16, v17 = fn40(arg, v15)
              if v16 then
                return v16, v17
              end
              local v18, v19 = fn39(arg, true)
              if v18 then
                return v18, v19
              end

              if v15 then
                if arg == "Electro" then
                  if SeaIndex ~= 1 then
                    return
                  end
                end

                return MeleeNPCCFrameFallbacks[arg], v19
              end
            end

            fn29 = function()
              local worldOrigin = workspace:FindFirstChild("_WorldOrigin")

              if worldOrigin then
                worldOrigin = worldOrigin:FindFirstChild("Locations")
                worldOrigin = worldOrigin and worldOrigin:FindFirstChild("Mansion")
              end

              local v15 = fn34(worldOrigin)
              if v15 then
                return v15
              end
              local map = workspace:FindFirstChild("Map")

              if map then
                map = map:FindFirstChild("Turtle")

                if map then
                  map = map:FindFirstChild("IslandModel")
                  map = map and map:FindFirstChild("Mansion")
                end
              end

              local v16 = fn34(map)
              if v16 then
                return v16
              end
              return ElectricClawMansionCFrame
            end

            local function fn42()
              for k, v15 in pairs(MeleeNPCMap) do
                local npCs = workspace:FindFirstChild("NPCs") and workspace.NPCs:FindFirstChild(v15)
                local v16

                if game.ReplicatedStorage:FindFirstChild("NPCs") then
                  v16 = game.ReplicatedStorage.NPCs:FindFirstChild(v15) or game.ReplicatedStorage:FindFirstChild(v15)
                else
                  v16 = game.ReplicatedStorage:FindFirstChild(v15)
                end

                fn38(k, v16, "replicated")
                fn38(k, npCs, "workspace")
              end
            end

            local npCs = game.ReplicatedStorage:FindFirstChild("NPCs")
            local npCs2 = workspace:FindFirstChild("NPCs")

            if npCs then
              npCs.ChildAdded:Connect(function(child)
                for k, v15 in pairs(MeleeNPCMap) do
                  if child.Name == v15 then
                    fn38(k, child, "replicated")
                  end
                end
              end)

              if npCs2 then
                npCs2.ChildAdded:Connect(function(child)
                  for k, v15 in pairs(MeleeNPCMap) do
                    if child.Name == v15 then
                      fn38(k, child, "workspace")
                    end
                  end
                end)
              end
            elseif npCs2 then
              npCs2.ChildAdded:Connect(function(child)
                for k, v15 in pairs(MeleeNPCMap) do
                  if child.Name == v15 then
                    fn38(k, child, "workspace")
                  end
                end
              end)
            end

            fn42()

            local function fn43(arg)
              local flag5 = arg == "Death Step"
              local now4, v15

              if flag5 then
                if SeaIndex ~= 2 then
                  now4 = os.clock()
                  v15 = tbl8[arg]

                  if v15 then
                    if now4 < v15 then
                      return true
                    end
                  elseif now4 < 0 then
                    return true
                  end

                  tbl8[arg] = os.clock() + 10
                elseif fn41(arg) then
                  return false
                end
              else
                flag5 = arg == "Sharkman Karate"

                if flag5 then
                  if SeaIndex ~= 2 then
                    now4 = os.clock()
                    v15 = tbl8[arg]

                    if v15 then
                      if now4 < v15 then
                        return true
                      end
                    elseif now4 < 0 then
                      return true
                    end

                    tbl8[arg] = os.clock() + 10
                  elseif fn41(arg) then
                    return false
                  end
                elseif fn41(arg) then
                  return false
                end
              end

              local n3 = fn37(arg)
              local v16

              if flag5 then
                if SeaIndex ~= 2 then
                  n3 = 2

                  if n3 ~= SeaIndex then
                    v16 = SeaIndexes[n3]

                    if v16 then
                      SetTask("MainTask", "Sea Travel | Melee " .. (tostring(arg) .. (" | Travelling to Sea " .. n3)))
                      Remotes.CommF_:InvokeServer("Travel" .. v16)
                      return true
                    end

                    return false
                  end

                  return false
                end

                if n3 then
                  if n3 ~= SeaIndex then
                    v16 = SeaIndexes[n3]

                    if v16 then
                      SetTask("MainTask", "Sea Travel | Melee " .. (tostring(arg) .. (" | Travelling to Sea " .. n3)))
                      Remotes.CommF_:InvokeServer("Travel" .. v16)
                      return true
                    end

                    return false
                  end

                  return false
                end
              elseif n3 then
                if n3 ~= SeaIndex then
                  v16 = SeaIndexes[n3]

                  if v16 then
                    SetTask("MainTask", "Sea Travel | Melee " .. (tostring(arg) .. (" | Travelling to Sea " .. n3)))
                    Remotes.CommF_:InvokeServer("Travel" .. v16)
                    return true
                  end

                  return false
                end

                return false
              end

              return false
            end

            fn30 = function(arg)
              local n3 = tonumber(ScriptStorage.Melees[arg]) or 0
              local v15

              if NormalizeMeleeName then
                v15 = NormalizeMeleeName(arg) or arg
              else
                v15 = arg
              end

              local backpack = LocalPlayer:FindFirstChild("Backpack")
              local flag5 = ScriptStorage.MeleesOwned[arg]

              if not flag5 then
                flag5 = ScriptStorage.MeleesOwned[v15]

                if not flag5 then
                  flag5 = n3 > 0

                  if not flag5 then
                    flag5 = ScriptStorage.Tools[arg]

                    if not flag5 then
                      if backpack then
                        flag5 = backpack:FindFirstChild(arg)

                        if not flag5 then
                          flag5 = backpack:FindFirstChild(v15)

                          if not flag5 then
                            flag5 = LocalPlayer.Character

                            if flag5 then
                              flag5 = LocalPlayer.Character:FindFirstChild(arg)
                              if not flag5 then
                                local character = LocalPlayer.Character
                                return (character:FindFirstChild(v15))
                              end
                            end
                          end
                        end
                      else
                        flag5 = LocalPlayer.Character

                        if flag5 then
                          flag5 = LocalPlayer.Character:FindFirstChild(arg)
                          if not flag5 then
                            return (LocalPlayer.Character:FindFirstChild(v15))
                          end
                        end
                      end
                    end
                  end
                end
              end

              return flag5
            end

            local function fn44(arg)
              local v15 = MeleePrices[arg]

              if v15 then
                if v15.Price then
                  for k, v16 in pairs(v15.Price) do
                    local v17 = ScriptStorage.PlayerData[k]

                    if v17 then
                      if v17 < v16 then
                        return false
                      end
                      continue
                    end

                    if v16 > 0 then
                      return false
                    end
                  end

                  return true
                end

                return false
              end

              return false
            end

            local function fn45()
              -- RealKid Kaitun Main 6615. A confirmed Godhuman supersedes missing cached prerequisites.
              if IsMeleePurchaseComplete("Godhuman") or ScriptStorage.Backpack.Godhuman then
                return nil,"Complete"
              end
              local tbl10 = tbl[SeaIndex] or {}

              for _, v15 in ipairs(tbl10) do
                local v16 = MeleePrices[v15]
                local n3 = tonumber(ScriptStorage.Melees[v15]) or 0

                if fn30(v15) then
                  if v16 then
                    if n3 < v16.NextLevelRequirement then
                      return v15, "Mastery", n3, v16
                    end
                    continue
                  end

                  continue
                end

                return v15, "Buy", n3, v16
              end

              return nil, "Complete"
            end

            fn31 = function()
              local v15, v16 = fn45()

              if v16 == "Buy" then
                if v15 then
                  return v15
                end
              end

              return nil
            end

            local function fn46()
              for k, v15 in pairs(GodhumanMaterials) do
                if (ScriptStorage.Backpack[k] or {Count = 0}).Count < v15[1] then
                  return false
                end
              end

              return true
            end

            local function fn47(arg)
              local v15 = MeleePrices[arg]

              if v15 then
                if fn44(arg) then
                  if MeleeBuyRetryAfter[arg] then
                    local v16 = MeleeBuyRetryAfter[arg]
                    if os.clock() < v16 then
                      return false
                    end
                  end

                  if arg == "Dragon Talon" then
                    if not ScriptStorage.Tools["Fire Essence"] then
                      if not IsFireEssenceGave then
                        return false
                      end
                    end
                  end

                  if arg == "Godhuman" then
                    if GodHumanFlag then
                      if not fn46() then
                        return false
                      end
                    end
                  end

                  local flag5 = arg == "Electro"

                  if not flag5 then
                    local requirements = v15.Requirements
                    flag5 = not requirements
                    if requirements then
                      return (v15.Requirements())
                    end
                  end

                  return flag5
                end

                return false
              end

              return false
            end

            local function fn48(arg)
              ScriptStorage.MeleesOwned[arg] = true
              ScriptStorage.Melees[arg] = tonumber(ScriptStorage.Melees[arg]) or 0
              fn25(arg)
              if arg ~= "Dragon Talon" then
                return
              end
              IsFireEssenceGave = true
            end

            local tbl10 = {["Death Step"] = true, ["Sharkman Karate"] = true, ["Electric Claw"] = true, ["Dragon Talon"] = true, Godhuman = true}

            local function fn49(arg)
              if arg == "Electro" then
                if not HasLightningBolt(true) then
                  if not fn30("Electro") then
                    return true
                  end
                end
              end

              return tbl10[arg] == true
            end

            local function fn50(name2)
              if name2 then
                if fn30(name2) then
                  return
                end
                MeleeBuyPendingName = name2
                local v15 = fn24()
                v15.Name = name2
                v15.At = os.clock()
                MeleeBuyRefreshCache.CheckedAt = 0
                MeleeBuyRefreshCache.Result = name2
                return
              end
            end

            local function fn51(arg)
              if fn49(arg) then
                if arg ~= "Electro" then
                  if arg ~= "Sharkman Karate" then
                    if arg ~= "Death Step" then
                      if arg ~= "Electric Claw" then
                        if arg ~= "Dragon Talon" then
                          if arg ~= "Godhuman" then
                            return false
                          end

                          if fn46() then
                            return false
                          end
                          GodHumanFlag = true
                          SetTask("MainTask", "Godhuman - Checking materials")
                          return true
                        end

                        if SeaIndex ~= 3 then
                          return false
                        end

                        if ScriptStorage.Tools["Fire Essence"] then
                          if not IsFireEssenceGave then
                            FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Uzoth Essence")
                            SetTask("MainTask", "Dragon Talon - Giving Fire Essence to Uzoth")
                            if FunctionsHandler.UtillyItemsActivitation.Methods.Start then
                              FunctionsHandler.UtillyItemsActivitation.Methods.Start:Call()
                              return true
                            end
                            return true
                          end
                        end

                        return false
                      end

                      if SeaIndex ~= 3 then
                        return false
                      end

                      local ok, result = pcall(function()
                        return Remotes.CommF_:InvokeServer("BuyElectricClaw", true)
                      end)

                      if ok then
                        if result ~= 4 then
                          if result ~= nil then
                            return false
                          end
                        end
                      end

                      FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Previous Hero")
                      SetTask("MainTask", "Electric Claw - Queued Previous Hero")
                      if FunctionsHandler.UtillyItemsActivitation.Methods.Start then
                        FunctionsHandler.UtillyItemsActivitation.Methods.Start:Call()
                        return true
                      end
                      return true
                    end
                  end

                  if SeaIndex ~= 2 then
                    return false
                  end
                  local str4 = ((arg ~= "Sharkman Karate") and "Library Key") or "Water Key"
                  local now4 = os.clock()
                  local v15 = tbl7[arg]

                  if v15 then
                    if now4 < v15 then
                      return true
                    end
                  elseif now4 < 0 then
                    return true
                  end

                  local ok, result = pcall(function()
                    if arg ~= "Sharkman Karate" then
                      return Remotes.CommF_:InvokeServer("OpenLibrary")
                    end
                    return Remotes.CommF_:InvokeServer("BuySharkmanKarate", true)
                  end)

                  if ok then
                    if arg ~= "Sharkman Karate" then
                      if result == true then
                        return false
                      end

                      if result then
                        SetTask("SideTask", "Melee | Waiting for " .. (str4 .. " status"))
                        tbl7[arg] = os.clock() + 2
                        return true
                      end
                    elseif typeof(result) ~= "string" then
                      return false
                    end

                    if ScriptStorage.Tools[str4] then
                      FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", str4)

                      if FunctionsHandler.UtillyItemsActivitation.Methods.Start then
                        FunctionsHandler.UtillyItemsActivitation.Methods.Start:Call()
                      end

                      tbl7[arg] = os.clock() + 1
                      return true
                    end

                    local str5 = ((arg ~= "Sharkman Karate") and "Awakened Ice Admiral") or "Tide Keeper"
                    local v16 = CombatController.FindLiveTarget(str5)

                    if v16 then
                      local humanoid = v16:FindFirstChild("Humanoid")

                      if humanoid then
                        if humanoid.Health > 0 then
                          SetTask("SideTask", "Melee | Waiting for " .. (str4 .. (" from " .. str5)))
                          FunctionsHandler.BossesTask.Methods.Start:Call(v16)
                          tbl7[arg] = os.clock() + 1
                          return true
                        end
                      end
                    end

                    if not Config.AutoHop then
                      SetTask("SideTask", "Melee | Chờ "..str5.." • AutoHop tắt")
                      tbl7[arg] = os.clock() + 15
                      return false
                    end
                    SetTask("MainTask", "Melee | Hopping for " .. (str5 .. (" to get " .. str4)))
                    tbl7[arg] = os.clock() + 5
                    Hop(8)
                    return true
                  end

                  SetTask("SideTask", "Melee | Checking " .. (str4 .. (" for " .. arg)))
                  tbl7[arg] = os.clock() + 2
                  return true
                end

                if not HasLightningBolt(true) then
                  if not fn30("Electro") then
                    if SeaIndex ~= 1 then
                      SetTask("MainTask", "Sea Travel | Electro Quest | Travelling to Sea 1")
                      Remotes.CommF_:InvokeServer("TravelMain")
                      return true
                    end

                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Mad Scientist Task")
                    SetTask("MainTask", "Electro - Queued Mad Scientist Task")
                    if FunctionsHandler.UtillyItemsActivitation.Methods.Start then
                      FunctionsHandler.UtillyItemsActivitation.Methods.Start:Call()
                      return true
                    end
                    return true
                  end
                end

                return false
              end

              return false
            end

            local function fn52()
              local v15 = fn31()
              DragonTalonNeedsFireEssence = (v15 == "Dragon Talon") and not IsFireEssenceGave

              if fn47(v15) then
                if v15 then
                  return v15
                end
              end

              return nil
            end

            ShouldPreemptForMeleeBuy = function()
              if FunctionsHandler.RaidController then
                if FunctionsHandler.RaidController.Initalized then
                  if FunctionsHandler.RaidController.Methods.IsLocked then
                    if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                      return false
                    end
                  end
                end
              end

              if MeleeEquipBusyName then
                return true
              end
              local v15 = fn52()

              if v15 then
                if GetMeleeBuyPending() ~= v15 then
                  fn25()
                  fn50(v15)
                  return true
                end

                return true
              end

              fn25()
              return false
            end

            local function fn53(arg)
              local v15 = MeleePrices[arg]

              if v15 then
                if v15.Buy then
                  if fn30(arg) then
                    return fn30(arg)
                  end
                  local ok, result

                  if arg ~= "Electro" then
                    if arg ~= "Godhuman" then
                      ok, result = pcall(v15.Buy)
                      task.wait(0.4)

                      if arg == "Electro" then
                        getBypassSpawn()
                        pcall(RefreshInventory)
                      end

                      SyncLiveMeleeTools()
                      if fn30(arg) then
                        fn48(arg)
                        return true, result
                      end

                      if arg == "Electro" then
                        if ok then
                          if result == 1 then
                            fn48(arg)
                            return true, result
                          end
                        end
                      end

                      return false, result
                    end

                    pcall(v15.Buy, true)
                    ok, result = pcall(v15.Buy)
                    task.wait(0.4)

                    if arg == "Electro" then
                      getBypassSpawn()
                      pcall(RefreshInventory)
                    end

                    SyncLiveMeleeTools()
                    if fn30(arg) then
                      fn48(arg)
                      return true, result
                    end

                    if arg == "Electro" then
                      if ok then
                        if result == 1 then
                          fn48(arg)
                          return true, result
                        end
                      end
                    end

                    return false, result
                  end

                  local v16 = fn26()

                  if v16 ~= 4 then
                    if v16 == 5 then
                      fn48(arg)
                      return true, v16
                    end

                    if v16 ~= 3 then
                      if v16 ~= 2 then
                        return false, v16
                      end
                      ok, result = pcall(v15.Buy)
                      task.wait(0.4)

                      if arg == "Electro" then
                        getBypassSpawn()
                        pcall(RefreshInventory)
                      end

                      SyncLiveMeleeTools()
                      if fn30(arg) then
                        fn48(arg)
                        return true, result
                      end

                      if arg == "Electro" then
                        if ok then
                          if result == 1 then
                            fn48(arg)
                            return true, result
                          end
                        end
                      end

                      return false, result
                    end

                    SetTask("MainTask", "Electro | Delivering Lightning Bolt")

                    local ok2, result2 = pcall(function()
                      return Remotes.CommF_:InvokeServer("DeliverLightningBolt")
                    end)

                    if ok2 then
                      if result2 ~= 1 then
                        if fn26() ~= 2 then
                          return false, result2
                        end
                      end
                    elseif fn26() ~= 2 then
                      return false, result2
                    end

                    ok, result = pcall(v15.Buy)
                    task.wait(0.4)

                    if arg == "Electro" then
                      getBypassSpawn()
                      pcall(RefreshInventory)
                    end

                    SyncLiveMeleeTools()
                    if fn30(arg) then
                      fn48(arg)
                      return true, result
                    end

                    if arg == "Electro" then
                      if ok then
                        if result == 1 then
                          fn48(arg)
                          return true, result
                        end
                      end
                    end

                    return false, result
                  end

                  fn48(arg)
                  return true, v16
                end

                return fn30(arg)
              end

              return fn30(arg)
            end

            FunctionsHandler.MeleeBuyController:RegisterMethod("Refresh", function()
              if CurrentTask ~= "BossesTask" then
                if CurrentTask ~= "SpecialBossesTask" then
                  if FunctionsHandler.RaidController then
                    if FunctionsHandler.RaidController.Initalized then
                      if FunctionsHandler.RaidController.Methods.IsLocked then
                        if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                          return
                        end
                      end
                    end
                  end

                  SyncLiveMeleeTools()
                  local v15 = GetMeleeBuyPending()

                  if v15 then
                    if fn30(v15) then
                      fn25(v15)
                      v15 = nil
                    end
                  end

                  if MeleeBuyBusy then
                    return v15
                  end
                  local v16 = fn52()

                  if v15 then
                    if v15 ~= v16 then
                      fn25(v15)

                      if v16 then
                        fn50(v16)
                        MeleeBuyRefreshCache.Result = v16
                        return v16
                      end
                    elseif v16 then
                      fn50(v16)
                      MeleeBuyRefreshCache.Result = v16
                      return v16
                    end
                  elseif v16 then
                    fn50(v16)
                    MeleeBuyRefreshCache.Result = v16
                    return v16
                  end

                  return
                end

                return
              end
            end)

            local n3 = 0

            FunctionsHandler.CannonBuyController:RegisterMethod("Refresh", function()
              if SeaIndex ~= 2 then
                return
              end

              if CurrentTask ~= "BossesTask" then
                if CurrentTask ~= "SpecialBossesTask" then
                  local num = tonumber(ScriptStorage.PlayerData.Level)

                  if num then
                    if num < 800 then
                      return
                    end
                    local num2 = tonumber(ScriptStorage.PlayerData.Beli)

                    if num2 then
                      if num2 < 100000 then
                        return
                      end

                      if ScriptStorage.Backpack.Cannon then
                        return
                      end

                      if ScriptStorage.Tools.Cannon then
                        return
                      end

                      if os.clock() < n3 then
                        return
                      end
                      return "Cannon"
                    end

                    return
                  end

                  return
                end

                return
              end
            end)

            FunctionsHandler.CannonBuyController:RegisterMethod("Start", function(arg)
              if arg ~= "Cannon" then
                return
              end

              if SeaIndex ~= 2 then
                return
              end
              local num = tonumber(ScriptStorage.PlayerData.Level)

              if num then
                if num < 800 then
                  return
                end
                local num2 = tonumber(ScriptStorage.PlayerData.Beli)

                if num2 then
                  if num2 < 100000 then
                    return
                  end

                  if ScriptStorage.Backpack.Cannon then
                    return
                  end

                  if ScriptStorage.Tools.Cannon then
                    return
                  end
                  n3 = os.clock() + 60
                  SetTask("MainTask", "Auto Weapon Buy | Cannon")

                  pcall(function()
                    Remotes.CommF_:InvokeServer("BuyItem", "Cannon")
                  end)

                  task.wait(0.4)
                  pcall(RefreshInventory)
                  if ScriptStorage.Backpack.Cannon then
                    SetTask("MainTask", "Auto Weapon Buy | Cannon | Done")
                    return
                  end

                  if ScriptStorage.Tools.Cannon then
                    SetTask("MainTask", "Auto Weapon Buy | Cannon | Done")
                    return
                  end
                  SetTask("SideTask", "Cannon | Buy not confirmed; retrying later")
                  return
                end

                return
              end
            end)

            FunctionsHandler.MeleeBuyController:RegisterMethod("Start", function(arg)
              local str4, n4, v15, v16, now4, n5, fn54, v17, v18, n6, now5, v19, v20, v22, flag5, v23, v24, v25
              str4 = arg

              if CurrentTask ~= "BossesTask" then
                if CurrentTask ~= "SpecialBossesTask" then
                  if not str4 or ((str4 ~= fn31()) or not fn47(str4)) then
                    fn25()
                  else
                    fn50(str4)

                    if FunctionsHandler.RaidController then
                      if FunctionsHandler.RaidController.Initalized then
                        if FunctionsHandler.RaidController.Methods.IsLocked then
                          if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                            SetTask("SideTask", "Melee | Waiting raid before buy " .. tostring(str4))
                            return
                          end
                        end
                      end
                    end

                    if MeleeBuyBusy then
                      now4 = os.clock()
                      n5 = MeleeBuyBusyAt

                      if not n5 then
                        n5 = 0
                      end

                      if (now4 - n5) < 20 then
                        v23 = SetTask
                        v24 = tostring
                        v25 = GetMeleeBuyPending()

                        if not v25 then
                          v25 = str4
                        end

                        v23("MainTask", "Auto Melee Buy | Waiting for " .. v24(v25))
                        return
                      end
                    end

                    MeleeBuyBusy = true
                    MeleeBuyBusyAt = os.clock()

                    fn54 = function()
                      MeleeBuyBusy = false
                      MeleeBuyRefreshCache.CheckedAt = 0
                      MeleeBuyRefreshCache.Result = GetMeleeBuyPending()
                      RefreshMelees()
                    end

                    SyncLiveMeleeTools()

                    if fn30(str4) then
                      fn48(str4)
                    else
                      if str4 == "Electro" then
                        v17 = fn26()

                        if not ((v17 ~= 4) and (v17 ~= 5)) then
                          fn48(str4)
                          fn54()
                          return
                        end
                      end

                      if not fn43(str4) then
                        if not fn51(str4) then
                          if MeleeNPCMap[str4] then
                            v18 = fn28(str4)

                            if not v18 then
                              fn42()
                              v18 = fn28(str4)

                              if not v18 then
                                local str5 = "MeleeBuy: NPC '" .. (tostring(MeleeNPCMap[str4]) .. ("' for " .. (tostring(str4) .. " not found (workspace.NPCs nor ReplicatedStorage.NPCs)")))
                                Report(str5)
                                SetTask("SideTask", str5)

                                if str4 == "Electro" then
                                  MeleeBuyRetryAfter[str4] = os.clock() + 5
                                end

                                fn54()
                                return
                              end
                            end

                            SetTask("MainTask", "Auto Melee Buy | " .. (str4 .. (" | Travelling to " .. MeleeNPCMap[str4])))

                            if str4 ~= "Electro" then
                              n6 = 55
                            else
                              n6 = 8
                            end

                            TweenController.Create(v18 + Vector3.new(0, 5, 3))
                            now5 = os.clock()

                            while (n6 < CaculateDistance(v18)) and ((os.clock() - now5) < 25) do
                              if FunctionsHandler.RaidController then
                                if FunctionsHandler.RaidController.Methods.IsLocked then
                                  if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                                    fn54()
                                    return
                                  end
                                end
                              end

                              if not TweenController.Playing then
                                if n6 < CaculateDistance(v18) then
                                  TweenController.Create(v18 + Vector3.new(0, 5, 3))
                                end
                              end

                              task.wait(0.1)
                            end

                            v19 = CaculateDistance(v18)

                            if str4 ~= "Electro" then
                              if v19 > 60 then
                                fn54()
                                return
                              end
                            elseif v19 > 8 then
                              fn54()
                              return
                            end

                            SetTask("MainTask", "Auto Melee Buy | " .. (str4 .. " | Firing Buy"))
                            local v26
                            v26, v20 = fn53(str4)

                            if v26 then
                              SetTask("MainTask", "Auto Melee Buy | " .. (str4 .. " | Done"))

                              pcall(function()
                                FunctionsHandler.MeleesController.Methods.Start:Call()
                              end)
                            else
                              warn("failed", str4, "response=", v20)
                              getBypassSpawn()
                              pcall(RefreshInventory)
                              v22 = fn26()
                              canUseBypass = os.clock()
                              flag5 = v22 == 2

                              if not flag5 then
                                flag5 = v22 == 3

                                if not flag5 then
                                  flag5 = v22 == 4
                                end
                              end

                              checkBypassCond = flag5

                              if (v22 ~= 4) and (v22 ~= 5) then
                                if checkBypassCond or HasLightningBolt(false) then
                                  SetTask("SideTask", "Electro | Buy rejected; cooldown before retry")
                                  MeleeBuyRetryAfter[str4] = os.clock() + 60
                                else
                                  FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Mad Scientist Task")
                                  SetTask("SideTask", "Electro | Buy rejected; returning to Lightning Bolt quest")
                                  MeleeBuyRetryAfter[str4] = os.clock() + 3
                                end
                              else
                                fn48(str4)
                              end

                              fn25(str4)
                            end
                          else
                            local str5 = "MeleeBuy: no NPC map for " .. tostring(str4)
                            Report(str5)
                            SetTask("SideTask", str5)
                          end
                        end
                      end
                    end

                    fn54()
                  end

                  return
                end
              end

              v15 = SetTask
              v16 = tostring

              if not str4 then
                str4 = ""
              end

              v15("SideTask", "Melee | Waiting for boss before buying " .. v16(str4))
              return
            end)

            local nextBladeSync,loadAfter=0,{}
            FunctionsHandler.MeleesController:RegisterMethod("Start", function()
              if CurrentTask=="Tushita" or CurrentTask=="SecretQuest" or CurrentTask=="CursedDualKatana" or CurrentTask=="SoulGuitar" then return end
              if FunctionsHandler.RaidController then
                if FunctionsHandler.RaidController.Initalized then
                  if FunctionsHandler.RaidController.Methods.IsLocked then
                    if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                      return
                    end
                  end
                end
              end

              SyncLiveMeleeTools()

              if ScriptStorage.MeleesLiveScanDone then
                local function fn54()
                  local character = LocalPlayer.Character
                  local tool

                  if character then
                    tool = character:FindFirstChildOfClass("Tool")

                    if tool then
                      if tool.ToolTip == "Melee" then
                        return tool, NormalizeMeleeName(tool.Name)
                      end
                    end
                  end
                end

                local function fn55(arg, arg2)
                  local v15, v16, v17, v18, num, v19, now4, v20, now5, v22, v23, now6, character
                  v15 = arg
                  v16 = arg2
                  local v24
                  v17, v24 = fn54()

                  if v24 ~= v15 then
                    if not ((CurrentTask ~= "BossesTask") and (CurrentTask ~= "SpecialBossesTask")) then
                      if not MeleeEquipBusyName then
                        SetTask("SideTask", "Melee | Waiting for boss before loading " .. v15)
                        return false, v17
                      end
                    end

                    MeleeEquipBusyName = v15
                    FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(v15)
                    task.wait(0.15)
                    local v25
                    v18, v25 = fn54()

                    if v25 ~= v15 then
                      if not ScriptStorage.MeleesOwned[v15] then
                        num = tonumber(ScriptStorage.Melees[v15])

                        if not (num and (num > 0)) then
                          if not fn30(v15) then
                            MeleeEquipBusyName = nil
                            return false, v18
                          end
                        end
                      end

                      if v15 ~= "Electro" then
                        if v16 and v16.Buy then
                          pcall(v16.Buy)
                          task.wait(0.1)
                          pcall(v16.Buy)
                        else
                          v19 = GetMeleeIdByName(v15)

                          if v19 then
                            pcall(function()
                              Remotes.CommF_:InvokeServer("Buy" .. v19)
                            end)

                            task.wait(0.1)

                            pcall(function()
                              Remotes.CommF_:InvokeServer("Buy" .. v19, true)
                            end)
                          end
                        end
                      end

                      now4 = os.clock()

                      while true do
                        if (os.clock() - now4) >= 2 then
                          v20 = fn28(v15)

                          if v20 then
                            SetTask("MainTask", "Melee | Loading " .. (v15 .. (" from " .. tostring(MeleeNPCMap[v15]))))
                            TweenController.Create(v20 + Vector3.new(0, 5, 3))
                            now5 = os.clock()

                            while true do
                              v22 = CaculateDistance(v20)

                              if (((v15 == "Electro") and (v22 > 8)) or ((v15 ~= "Electro") and (v22 > 55))) and ((os.clock() - now5) < 25) then
                                character = LocalPlayer.Character

                                if character then
                                  character = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                                end

                                if not character or (character.Health <= 0) then
                                  MeleeEquipBusyName = nil
                                  TweenController.ClearGhost()
                                  return false
                                end

                                if not TweenController.Playing then
                                  TweenController.Create(v20 + Vector3.new(0, 5, 3))
                                end

                                task.wait(0.1)
                                continue
                              else
                                break
                              end
                            end

                            v23 = CaculateDistance(v20)

                            if ((v15 ~= "Electro") and (v23 <= 60)) or ((v15 == "Electro") and (v23 <= 8)) then
                              pcall(v16.Buy)
                              now6 = os.clock()

                              while (os.clock() - now6) < 3 do
                                FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(v15)
                                task.wait(0.1)
                                local v26
                                v18, v26 = fn54()

                                if v26 == v15 then
                                  MeleeEquipBusyName = nil
                                  MeleeCheck(v18)
                                  return true, v18
                                end
                              end
                            end
                          end

                          MeleeEquipBusyName = nil
                          return false, v18
                        end

                        SyncLiveMeleeTools()
                        FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(v15)
                        task.wait(0.1)
                        local v26
                        v18, v26 = fn54()

                        if v26 == v15 then
                          MeleeEquipBusyName = nil
                          MeleeCheck(v18)
                          return true, v18
                        end
                      end
                    else
                      MeleeEquipBusyName = nil
                      MeleeCheck(v18)
                      return true, v18
                    end
                  else
                    return true, v17
                  end
                end

                local v15, v16, value, v17 = fn45()

                if v16 ~= "Buy" then
                  if v16 ~= "Mastery" then
                    ScriptStorage.TargetMelee = nil
                    local now=os.clock()
                    if now>=nextBladeSync and (not ScriptStorage.HuntInventoryReady or ((Config.Yama or Config.Tushita) and not ScriptStorage.Backpack["Cursed Dual Katana"])) then
                      nextBladeSync=now+20
                      pcall(RefreshInventory)
                    end
                    if _G.Stop or CurrentTask=="Tushita" or CurrentTask=="SecretQuest" or CurrentTask=="CursedDualKatana" or CurrentTask=="SoulGuitar" then return end
                    local goal=Progression.nextBlade(ScriptStorage,LocalPlayer,Config)
                    ScriptStorage.ForceToUseSword=goal
                    if goal then
                      local name=goal[1]
                      SetTask("SideTask",name.." • "..Progression.describe(ScriptStorage,LocalPlayer,name))
                      if CurrentTask=="LevelFarm" and not Progression.tool(LocalPlayer,name) and now>=(loadAfter[name] or 0) then
                        loadAfter[name]=now+8
                        Remotes.CommF_:InvokeServer("LoadItem",name)
                      end
                    end
                    return
                  end

                  ScriptStorage.TargetMelee = v15
                  ScriptStorage.ForceToUseSword = nil
                  local v18, v19 = fn55(v15, v17)

                  if v18 then
                    if v19 then
                      if v19:FindFirstChild("Level") then
                        value = v19.Level.Value
                        ScriptStorage.Melees[v15] = value
                      end
                    end

                    SetTask("SideTask", "Farming Until Enough Mastery For " .. (v15 .. (" ( " .. (value .. (" / " .. (v17.NextLevelRequirement .. " )."))))))
                    return
                  end

                  if CurrentTask ~= "BossesTask" then
                    if CurrentTask ~= "SpecialBossesTask" then
                      SetTask("SideTask", "Switching melee to " .. (v15 .. " for mastery."))
                      return
                    end
                    SetTask("SideTask", "Melee | Waiting for boss before loading " .. v15)
                    return
                  end

                  SetTask("SideTask", "Melee | Waiting for boss before loading " .. v15)
                  return
                end

                ScriptStorage.TargetMelee = nil
                ScriptStorage.ForceToUseSword = nil
                local str4 = nil
                local exitTo = nil

                for k, v18 in pairs(v17.Price) do
                  local v19 = ScriptStorage.PlayerData[k]
                  if (not v19 and v18 > 0) or (v19 and v19 < v18) then
                    str4 = k .. " ( " .. tostring(v19 or 0) .. " / " .. v18 .. " )"
                    break
                  end
                end

                local v18 = SetTask
                local str5

                if str4 then
                  str5 = ("Farming Until Enough " .. (str4 .. (" For " .. v15))) or ("Melee | Waiting requirements for " .. v15)
                else
                  str5 = "Melee | Waiting requirements for " .. v15
                  v18("SideTask", str5)
                  return
                end

                v18("SideTask", str5)
                return
              end

              SetTask("SideTask", "Melee | Waiting for live tool data")
            end)
          end

          do
            local nextCheck=0
            FunctionsHandler.SecondSeaPuzzle:RegisterMethod("Refresh",function()
              if SeaIndex~=1 or ScriptStorage.PlayerData.Level<700 or os.clock()<nextCheck then return end
              nextCheck=os.clock()+4
              local response=Remotes.CommF_:InvokeServer("DressrosaQuestProgress")
              if type(response)=="table" then
                if response.KilledIceBoss then return "travel" end
                return response.TalkedDetective and "ice" or "detective"
              end
              if Remotes.CommF_:InvokeServer("DressrosaQuestProgress","Dressrosa")==0 then return "travel" end
              local map=workspace:FindFirstChild("Map")
              local ice=map and map:FindFirstChild("Ice")
              local door=ice and ice:FindFirstChild("Door")
              if ScriptStorage.Tools.Key or (door and not door.CanCollide) then return "ice" end
              return "detective"
            end)
            FunctionsHandler.SecondSeaPuzzle:RegisterMethod("Start",function(step)
              if step=="travel" then
                SetTask("MainTask","Sea 2 • TravelDressrosa")
                nextCheck=os.clock()+12
                Remotes.CommF_:InvokeServer("TravelDressrosa")
              elseif step=="detective" then
                SetTask("MainTask","Sea 2 • Detective")
                Remotes.CommF_:InvokeServer("DressrosaQuestProgress","Detective")
              elseif step=="ice" then
                SetTask("MainTask","Sea 2 • Ice Admiral")
                Remotes.CommF_:InvokeServer("DressrosaQuestProgress","UseKey")
                CombatController.Attack("Ice Admiral")
              end
            end)
          end

          FunctionsHandler.ColosseumPuzzle:RegisterMethod("Refresh", function()
            if SeaIndex ~= 2 then
              return
            end
            local pack = LocalPlayer:FindFirstChild("Backpack")
            local char = LocalPlayer.Character
            local warriorHelmet = (pack and pack:FindFirstChild("Warrior Helmet"))
              or (char and char:FindFirstChild("Warrior Helmet")) or (ScriptStorage.Backpack or {})["Warrior Helmet"]

            if ScriptStorage.PlayerData.Level >= 850 then
              if not warriorHelmet then
                local response = Remotes.CommF_:InvokeServer("BartiloQuestProgress")

                if type(response) == "table" then
                  if response.DidPlates then
                    if response.KilledBandits then
                      if response.KilledSpring then
                        FunctionsHandler.ColosseumPuzzle:Set("CurrentProgressLevel", nil)
                        return
                      end
                    end
                  end

                  local n3

                  if response.KilledBandits then
                    if response.KilledSpring then
                      n3 = nil

                      if not response.DidPlates then
                        n3 = 3
                      end
                    else
                      n3 = nil

                      if CombatController.FindLiveTarget("Jeremy") then
                        n3 = 2
                      end
                    end
                  else
                    n3 = 1
                  end

                  FunctionsHandler.ColosseumPuzzle:Set("CurrentProgressLevel", n3)
                  FunctionsHandler.ColosseumPuzzle:Set("LastestRefreshSenque", os.time())
                  return n3
                end

                FunctionsHandler.ColosseumPuzzle:Set("CurrentProgressLevel", nil)
                return
              end
            end

            FunctionsHandler.ColosseumPuzzle:Set("CurrentProgressLevel", nil)
          end)

          FunctionsHandler.ColosseumPuzzle:RegisterMethod("Start", function()
            local CurrentProgressLevel = FunctionsHandler.ColosseumPuzzle:Get("CurrentProgressLevel")
            FunctionsHandler.ColosseumPuzzle:Get("LastestRefreshSenque")
            FunctionsHandler.ColosseumPuzzle:Set("CurrentProgressLevel", nil)

            if CurrentProgressLevel then
              if CurrentProgressLevel ~= 1 then
                if CurrentProgressLevel ~= 2 then
                  if CurrentProgressLevel ~= 3 then
                    return
                  end
                  SetTask("MainTask", "Auto Bartilo Quest - Doing Puzzle")

                  if CaculateDistance(CFrame.new(-1837.46155, 44.2921753, 1656.1987, 0.999881566, -0, -0.0153914848, 0, 1, 0, 0.0153914848, -0, 0.999881566)) > 10 then
                    TweenController.Create(CFrame.new(-1837.46155, 44.2921753, 1656.1987, 0.999881566, -0, -0.0153914848, 0, 1, 0, 0.0153914848, -0, 0.999881566))
                  else
                    LocalPlayer = game.Players.LocalPlayer
                    local character = LocalPlayer.Character
                    TweenController.ClearGhost()

                    pcall(function()
                      local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                      local humanoidRootPart = character

                      if character then
                        humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                        if humanoid then
                          humanoid.Sit = false
                          humanoid.PlatformStand = false

                          if humanoidRootPart then
                            humanoidRootPart.Anchored = false
                            humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                            humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                          end
                        elseif humanoidRootPart then
                          humanoidRootPart.Anchored = false
                          humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                          humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                          pcall(function()
                            setscriptable(LocalPlayer, "SimulationRadius", true)
                            sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
                          end)
                          return
                        end
                      elseif humanoid then
                        humanoid.Sit = false
                        humanoid.PlatformStand = false

                        if humanoidRootPart then
                          humanoidRootPart.Anchored = false
                          humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                          humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                          pcall(function()
                            setscriptable(LocalPlayer, "SimulationRadius", true)
                            sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
                          end)
                          return
                        end
                      elseif humanoidRootPart then
                        humanoidRootPart.Anchored = false
                        humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                        humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                        pcall(function()
                          setscriptable(LocalPlayer, "SimulationRadius", true)
                          sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
                        end)
                        return
                      end

                      pcall(function()
                        setscriptable(LocalPlayer, "SimulationRadius", true)
                        sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
                      end)
                    end)

                    task.wait(0.05)
                    character = LocalPlayer.Character

                    if character then
                      if character:FindFirstChild("HumanoidRootPart") then
                        character.HumanoidRootPart.CFrame = CFrame.new(-1836, 11, 1714)
                        task.wait(0.5)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1850.49329, 13.1789551, 1750.89685)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1858.87305, 19.3777466, 1712.01807)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1803.94324, 16.5789185, 1750.89685)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1858.55835, 16.8604317, 1724.79541)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1869.54224, 15.987854, 1681.00659)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1800.0979, 16.4978027, 1684.52368)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1819.26343, 14.795166, 1717.90625)
                        task.wait(1)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-1813.51843, 14.8604736, 1724.79541)
                        return
                      end
                    end

                    return
                  end

                  return
                end

                SetTask("MainTask", "Auto Bartilo Quest - Defeating Jeremy")
                CombatController.Attack("Jeremy")
                return
              end

              SetTask("MainTask", "Auto Bartilo Quest - Defeating 50x Swan Pirate")
              local target, title, required = QuestController:GetCurrentClaimQuest()
              if target then
                -- The normal level quest shares this mob. A missing title is not a mismatch.
                local text = tostring(title or ""):gsub("<[^>]+>", ""):lower()
                local count = tonumber(text:match("%d+%s*/%s*(%d+)") or text:match("defeat%s+(%d+)%s+")) or required
                if questTargetMatches(target, "Swan Pirate") or questTargetMatches(text, "Swan Pirate") then
                  if not count or count == 50 then
                    CombatController.Attack("Swan Pirate", nil, nil, nil, {StrictTarget=true, CheckQuest=true})
                    return
                  end
                end
                QuestController.AbandonQuest()
                return
              end

              QuestController.StartQuest("BartiloQuest", 1)
              return
            end

            if FunctionsHandler.ColosseumPuzzle.Methods.Refresh:Call() then
              return FunctionsHandler.ColosseumPuzzle.Methods.Start:Call()
            end
          end)

          do
            local function calculateTweenSpeed(arg)
              local map, flag5, num

              if arg ~= "Deandre" then
                if arg ~= "Urban" then
                  if arg ~= "Diablo" then
                    if arg ~= "Tide Keeper" then
                      if arg ~= "Awakened Ice Admiral" then
                        return true
                      end
                      map = Services.Workspace:FindFirstChild("Map")

                      if map then
                        map = map:FindFirstChild("IceCastle")

                        if map then
                          map = map:FindFirstChild("Hall")
                          map = map and map:FindFirstChild("LibraryDoor")
                        end
                      end

                      flag5 = SeaIndex == 2

                      if flag5 then
                        flag5 = not map
                        if map then
                          return map:FindFirstChild("PhoeyuDoor") ~= nil
                        end
                      end

                      return flag5
                    end
                  else
                    if ScriptStorage.Backpack.Yama then
                      return false
                    end
                    num = tonumber(FunctionsHandler.Yama:Get("EliteCount"))

                    if num then
                      if num >= 30 then
                        return false
                      end

                      if arg ~= "Tide Keeper" then
                        if arg ~= "Awakened Ice Admiral" then
                          return true
                        end
                        map = Services.Workspace:FindFirstChild("Map")

                        if map then
                          map = map:FindFirstChild("IceCastle")

                          if map then
                            map = map:FindFirstChild("Hall")
                            map = map and map:FindFirstChild("LibraryDoor")
                          end
                        end

                        flag5 = SeaIndex == 2

                        if flag5 then
                          flag5 = not map
                          if map then
                            return map:FindFirstChild("PhoeyuDoor") ~= nil
                          end
                        end

                        return flag5
                      end
                    elseif arg ~= "Tide Keeper" then
                      if arg ~= "Awakened Ice Admiral" then
                        return true
                      end
                      map = Services.Workspace:FindFirstChild("Map")

                      if map then
                        map = map:FindFirstChild("IceCastle")

                        if map then
                          map = map:FindFirstChild("Hall")
                          map = map and map:FindFirstChild("LibraryDoor")
                        end
                      end

                      flag5 = SeaIndex == 2

                      if flag5 then
                        flag5 = not map
                        if map then
                          return map:FindFirstChild("PhoeyuDoor") ~= nil
                        end
                      end

                      return flag5
                    end
                  end
                else
                  if ScriptStorage.Backpack.Yama then
                    return false
                  end
                  num = tonumber(FunctionsHandler.Yama:Get("EliteCount"))

                  if num then
                    if num >= 30 then
                      return false
                    end

                    if arg ~= "Tide Keeper" then
                      if arg ~= "Awakened Ice Admiral" then
                        return true
                      end
                      map = Services.Workspace:FindFirstChild("Map")

                      if map then
                        map = map:FindFirstChild("IceCastle")

                        if map then
                          map = map:FindFirstChild("Hall")
                          map = map and map:FindFirstChild("LibraryDoor")
                        end
                      end

                      flag5 = SeaIndex == 2

                      if flag5 then
                        flag5 = not map
                        if map then
                          return map:FindFirstChild("PhoeyuDoor") ~= nil
                        end
                      end

                      return flag5
                    end
                  elseif arg ~= "Tide Keeper" then
                    if arg ~= "Awakened Ice Admiral" then
                      return true
                    end
                    map = Services.Workspace:FindFirstChild("Map")

                    if map then
                      map = map:FindFirstChild("IceCastle")

                      if map then
                        map = map:FindFirstChild("Hall")
                        map = map and map:FindFirstChild("LibraryDoor")
                      end
                    end

                    flag5 = SeaIndex == 2

                    if flag5 then
                      flag5 = not map
                      if map then
                        return map:FindFirstChild("PhoeyuDoor") ~= nil
                      end
                    end

                    return flag5
                  end
                end
              else
                if ScriptStorage.Backpack.Yama then
                  return false
                end
                num = tonumber(FunctionsHandler.Yama:Get("EliteCount"))

                if num then
                  if num >= 30 then
                    return false
                  end

                  if arg ~= "Tide Keeper" then
                    if arg ~= "Awakened Ice Admiral" then
                      return true
                    end
                    map = Services.Workspace:FindFirstChild("Map")

                    if map then
                      map = map:FindFirstChild("IceCastle")

                      if map then
                        map = map:FindFirstChild("Hall")
                        map = map and map:FindFirstChild("LibraryDoor")
                      end
                    end

                    flag5 = SeaIndex == 2

                    if flag5 then
                      flag5 = not map
                      if map then
                        return map:FindFirstChild("PhoeyuDoor") ~= nil
                      end
                    end

                    return flag5
                  end
                elseif arg ~= "Tide Keeper" then
                  if arg ~= "Awakened Ice Admiral" then
                    return true
                  end
                  map = Services.Workspace:FindFirstChild("Map")

                  if map then
                    map = map:FindFirstChild("IceCastle")

                    if map then
                      map = map:FindFirstChild("Hall")
                      map = map and map:FindFirstChild("LibraryDoor")
                    end
                  end

                  flag5 = SeaIndex == 2

                  if flag5 then
                    flag5 = not map
                    if map then
                      return map:FindFirstChild("PhoeyuDoor") ~= nil
                    end
                  end

                  return flag5
                end
              end

              return Remotes.CommF_:InvokeServer("BuySharkmanKarate", true) == "I lost my house keys, could you help me find them? Thanks."
            end

            local function fn33(arg)
              local flag5

              if arg ~= "Cake Prince" then
                flag5 = arg == "Dough King"

                if flag5 then
                  flag5 = ScriptStorage.Backpack["Mirror Fractal"]
                  if not flag5 then
                    return ScriptStorage.Tools["Mirror Fractal"]
                  end
                end
              elseif ScriptStorage.Backpack["Spikey Trident"] then
                flag5 = ScriptStorage.Backpack["Pale Scarf"]

                if not flag5 then
                  flag5 = ScriptStorage.Tools["Pale Scarf"]

                  if not flag5 then
                    flag5 = arg == "Dough King"

                    if flag5 then
                      flag5 = ScriptStorage.Backpack["Mirror Fractal"]
                      if not flag5 then
                        return ScriptStorage.Tools["Mirror Fractal"]
                      end
                    end
                  end
                end
              elseif ScriptStorage.Tools["Spikey Trident"] then
                flag5 = ScriptStorage.Backpack["Pale Scarf"]

                if not flag5 then
                  flag5 = ScriptStorage.Tools["Pale Scarf"]

                  if not flag5 then
                    flag5 = arg == "Dough King"

                    if flag5 then
                      flag5 = ScriptStorage.Backpack["Mirror Fractal"]
                      if not flag5 then
                        return ScriptStorage.Tools["Mirror Fractal"]
                      end
                    end
                  end
                end
              else
                flag5 = arg == "Dough King"

                if flag5 then
                  flag5 = ScriptStorage.Backpack["Mirror Fractal"]
                  if not flag5 then
                    return ScriptStorage.Tools["Mirror Fractal"]
                  end
                end
              end

              return flag5
            end

            FunctionsHandler.BossesTask:RegisterMethod("Refresh", function()
              local raidController = FunctionsHandler.RaidController

              if raidController then
                if raidController.Initalized then
                  if raidController.Methods.IsLocked then
                    local ok, result = pcall(function()
                      local methods = raidController.Methods
                      return methods.IsLocked:Call()
                    end)

                    if ok then
                      if result then
                        return nil
                      end
                    end
                  end
                end
              end

              local v15 = nil

              for _, v16 in ipairs(BossesOrder) do
                if BossesOrderLevel[v16] <= ScriptStorage.PlayerData.Level then
                  local v17 = CombatController.FindLiveTarget(v16)

                  if v17 then
                    if v17:FindFirstChild("Humanoid") then
                      if v17.Humanoid.Health > 0 then
                        if fn33(v16) then
                        elseif calculateTweenSpeed(v16) then
                          v15 = v17
                        end
                      end
                    end
                  end
                end
              end

              if v15 then
                local v16 = CaculateDistance(v15.HumanoidRootPart.CFrame)

                if SeaIndex ~= 2 then
                  if v16 < 5000 then
                    return v15
                  end
                elseif v16 < 3000 then
                  return v15
                end

                if BossesOrderWL[tostring(v15)] then
                  return v15
                end

                if ScriptStorage.PlayerData.Level ~= MaxLevel then
                  return
                end
                return v15
              end
            end)

            local function fn34(arg)
              local raidController = FunctionsHandler.RaidController

              if raidController then
                if raidController.Initalized then
                  if raidController.Methods.IsLocked then
                    if raidController.Methods.IsLocked:Call() then
                      return
                    end
                  end
                end
              end

              if CombatController.IsRaidActive() then
                return
              end

              if arg then
                if fn33(arg.Name) then
                  return
                end
                SetTask("MainTask", "Auto Farm Boss - Defeating " .. arg.Name)
                local v15 = nil
                local v16 = nil

                local function fn35()
                  SpecialItems = nil
                end

                CombatController.Attack(arg.Name, v15, v16, fn35, {TargetInstance=arg})
                SpecialItems = nil
                TweenController.Hovering = false
                TweenController.HoverCFrame = nil
                return
              end
            end

            FunctionsHandler.BossesTask:RegisterMethod("Start", fn34)

            FunctionsHandler.SpecialBossesTask:RegisterMethod("Refresh", function()
              local raidController = FunctionsHandler.RaidController

              if raidController then
                if raidController.Initalized then
                  if raidController.Methods.IsLocked then
                    local ok, result = pcall(function()
                      return raidController.Methods.IsLocked:Call()
                    end)

                    if ok then
                      if result then
                        return nil
                      end
                    end
                  end
                end
              end

              local v15 = nil

              for k, v16 in pairs(SpecialBossesOrder) do
                if v16 <= ScriptStorage.PlayerData.Level then
                  local v17 = CombatController.FindLiveTarget(k)

                  if v17 then
                    if v17:FindFirstChild("Humanoid") then
                      if v17.Humanoid.Health > 0 then
                        if not fn33(k) then
                          v15 = v17
                        end
                      end
                    end
                  end
                end
              end

              return v15
            end)

            FunctionsHandler.SpecialBossesTask:RegisterMethod("Start", function(arg)
              local raidController = FunctionsHandler.RaidController

              if raidController then
                if raidController.Initalized then
                  if raidController.Methods.IsLocked then
                    if raidController.Methods.IsLocked:Call() then
                      return
                    end
                  end
                end
              end

              if CombatController.IsRaidActive() then
                return
              end

              if arg then
                if fn33(arg.Name) then
                  return
                end
                SetTask("MainTask", "Auto Farm Boss - Defeating " .. arg.Name)
                CombatController.Attack(arg.Name, nil, nil, nil, {TargetInstance=arg})
                return
              end
            end)
          end

          local flag5
          flag5 = false
          local flag6
          flag6 = false
          local flag7
          flag7 = false
          local n3
          n3 = 0
          local n4
          n4 = 0
          local fn32, fn33

          do
            local n5 = 0
            local flag8 = false
            local tbl = {}

            fn32 = function(arg)
              if arg ~= "Island 4" then
                if arg ~= "Island 5" then
                  return
                end
              end

              if os.clock() < n5 then
                return
              end
              n5 = os.clock() + 12
              local enemies = workspace:FindFirstChild("Enemies")

              if enemies then
                local tbl9 = {}

                for _, child in ipairs(enemies:GetChildren()) do
                  local humanoid = child:FindFirstChildOfClass("Humanoid")

                  if humanoid then
                    if humanoid.Health > 0 then
                      table.insert(tbl9, {Humanoid = humanoid, MaxHealth = humanoid.MaxHealth})
                    end
                  end
                end

                local function fn34(arg2, arg3)
                  return arg2.MaxHealth > arg3.MaxHealth
                end

                table.sort(tbl9, fn34)
                local n6 = math.min(3, #tbl9)
                local n7 = 1
                local v15, humanoid, n8, fn35

                for i = n7, n6 do
                  humanoid = tbl9[i].Humanoid

                  if humanoid.Parent then
                    if humanoid.Health > 0 then

                      fn35 = function()
                        humanoid:ChangeState(Enum.HumanoidStateType.Dead)
                      end

                      pcall(fn35)
                    end

                    break
                  end
                end

                return
              end
            end

            local function fn34(arg, arg2)
              if not arg or not arg2 then
                for k in pairs(tbl) do
                  if k.Parent then
                    local raidVelocity = k:FindFirstChild("RaidVelocity")

                    if raidVelocity then
                      raidVelocity:Destroy()
                    end
                  end

                  tbl[k] = nil
                end

                return
              end

              for _, child in ipairs(arg:GetChildren()) do
                local humanoidRootPart = child:IsA("Model") and (child:FindFirstChild("HumanoidRootPart") or child.PrimaryPart)
                local humanoid = child:IsA("Model") and child:FindFirstChildOfClass("Humanoid")

                if humanoidRootPart and humanoidRootPart:IsA("BasePart") then
                  local raidVelocity = humanoidRootPart:FindFirstChild("RaidVelocity")
                  local farOut = (math.abs(humanoidRootPart.Position.X) > 40000) or (math.abs(humanoidRootPart.Position.Z) > 40000)

                  if (farOut and humanoid) and (humanoid.Health > 0) then
                    humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

                    if not raidVelocity then
                      raidVelocity = Instance.new("BodyVelocity")
                      raidVelocity.Name = "RaidVelocity"
                      raidVelocity.Parent = humanoidRootPart
                    end

                    raidVelocity.MaxForce = Vector3.new(1000000, 1000000, 1000000)
                    raidVelocity.Velocity = Vector3.new(0, 0, 0)
                    tbl[humanoidRootPart] = true
                  elseif raidVelocity then
                    raidVelocity:Destroy()
                    tbl[humanoidRootPart] = nil
                  end
                end
              end
            end

            fn33 = function()
              if flag8 then
                return
              end
              flag8 = true

              task.spawn(function()
                local now4 = os.clock()

                while not _G.Stop do
                  if CombatController.IsRaidActive() then
                    now4 = os.clock()
                    pcall(fn34, workspace:FindFirstChild("Enemies"), true)
                    task.wait()
                    continue
                  elseif (os.clock() - now4) <= 5 then
                    pcall(fn34, workspace:FindFirstChild("Enemies"), false)
                    task.wait(0.1)
                    continue
                  end

                  break
                end

                pcall(fn34, workspace:FindFirstChild("Enemies"), false)
                flag8 = false
              end)
            end
          end

          local remotes = Services.ReplicatedStorage:FindFirstChild("Remotes")

          if remotes then
            local raids = remotes:FindFirstChild("Raids")

            if raids then
              if raids:IsA("RemoteEvent") then
                raids.OnClientEvent:Connect(function(arg)
                  if arg == "StartTimer" then
                    if flag7 then
                      flag5 = true
                      flag6 = false
                      n4 = 0
                      flag7 = false
                      return
                    end
                  end
                end)
              end
            end
          end

          local fn34

          fn34 = function(arg)
            local flag8 = not flag6

            if not flag6 then
              flag8 = flag5

              if not flag5 then
                flag8 = arg ~= nil
                if not flag8 then
                  return (CombatController.IsRaidActive())
                end
              end
            end

            return flag8
          end

          FunctionsHandler.RaidController:RegisterMethod("RefreshRaidType", function()
            local raids = require(game.ReplicatedStorage.Raids).raids
            local fruit = tostring(ScriptStorage.PlayerData.DevilFruit or ""):lower()
            local selected, size = "Ice", 0
            if type(raids) == "table" then
              for _, raid in ipairs(raids) do
                if type(raid) == "string" and #raid > size and fruit:find(raid:lower(), 1, true) then
                  selected, size = raid, #raid
                end
              end
            end
            FunctionsHandler.RaidController:Set("CurrentChip", selected)
          end)

          FunctionsHandler.RaidController:RegisterMethod("GetRaidableFruit", function()
            local v15, v16, v17 = pairs(ScriptStorage.Backpack or {})
            local huge = math.huge
            local v18 = nil
            local n5, num

            for _, v19 in v15, v16, v17 do
              if type(v19) == "table" then
                local flag8

                if v19.Name then
                  n5 = (tonumber(v19.Count) or tonumber(v19.Amount)) or 0
                  num = tonumber(v19.Price) or fn23(v19.Name)
                  flag8 = v19.Type == "Blox Fruit"

                  if flag8 then
                    if not ((n5 <= 0) or (not flag8 or (not num or ((num <= 1) or ((num >= 1000000) or (huge <= num)))))) then
                      huge = num
                      v18 = v19
                    end
                  else
                    flag8 = v19.Type == "PhysicalMoveset"

                    if flag8 then
                      if not ((n5 <= 0) or (not flag8 or (not num or ((num <= 1) or ((num >= 1000000) or (huge <= num)))))) then
                        huge = num
                        v18 = v19
                      end
                    else
                      flag8 = v19.Type == "Tool"

                      if flag8 then
                        flag8 = fn23(v19.Name) > 1

                        if n5 <= 0 then
                        elseif flag8 then
                          if num then
                            if (num <= 1) or (num >= 1000000) then
                            elseif huge > num then
                              huge = num
                              v18 = v19
                            end
                          end
                        end
                      elseif not ((n5 <= 0) or (not flag8 or (not num or ((num <= 1) or ((num >= 1000000) or (huge <= num)))))) then
                        huge = num
                        v18 = v19
                      end
                    end
                  end
                end
              end
            end

            return v18
          end)

          FunctionsHandler.RaidController:RegisterMethod("GetCurrentRaidIsland", function()
            if SeaIndex ~= 1 then
              if flag6 then
                return nil
              end
              local character = LocalPlayer.Character

              if character then
                local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart then
                  local tbl = {{}, {}, {}, {}, {}}
                  local flag8 = (math.abs(humanoidRootPart.Position.X) > 40000) or (math.abs(humanoidRootPart.Position.Z) > 40000)
                  local locations = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")
                  local v15 = nil

                  if locations then
                    local v16 = nil
                    v15 = nil

                    for _, child in ipairs(locations:GetChildren()) do
                      if string.find(child.Name, "Island ") then
                        if (child.Position - Vector3.new(0, 0, 0)).Magnitude > 7000 then
                          local v17 = string.match(child.Name, "%d+")
                          local num = tonumber(v17)

                          if num then
                            if tbl[num] then
                              table.insert(tbl[num], child)
                            end
                          end

                          local magnitude = (child.Position - humanoidRootPart.Position).Magnitude

                          if v16 then
                            if magnitude < v16 then
                              v16 = magnitude
                              v15 = child
                            end
                          else
                            v16 = magnitude
                            v15 = child
                          end
                        end
                      end
                    end
                  end

                  for i = 5, 1, -1 do
                    for _, v16 in ipairs(tbl[i]) do
                      if (v16.Position - humanoidRootPart.Position).Magnitude < 3000 then
                        return v16
                      end
                    end
                  end

                  if flag8 then
                    if v15 then
                      return v15
                    end
                  end

                  return nil
                end
              end

              return nil
            end

            return nil
          end)

          local function fn35(arg)
            if arg then
              if arg:IsA("Tool") then
                local v15 = string.lower(tostring(arg.Name))
                local flag8 = v15 == "special microchip"
                if flag8 then
                  return flag8
                end
                return v15:find("microchip", 1, true) ~= nil
              end

              return false
            end

            return false
          end

          CheckSpecialMicrochip = function(arg)
            local tbl = {}

            if LocalPlayer.Character then
              table.insert(tbl, LocalPlayer.Character:GetChildren())
            end

            if LocalPlayer.Backpack then
              table.insert(tbl, LocalPlayer.Backpack:GetChildren())
            end

            for _, v15 in ipairs(tbl) do
              for _, v16 in ipairs(v15) do
                if fn35(v16) then
                  if arg then
                    if v16.Parent ~= LocalPlayer.Character then
                      continue
                    end
                    return v16
                  end

                  return v16
                end
              end
            end
          end

          local fn36

          do
            local function fn37(arg, arg2)
              local now4 = os.clock()

              while true do
                local v15 = CheckSpecialMicrochip(arg2)

                if v15 then
                  return v15
                else
                  task.wait(0.15)
                  local n5 = os.clock() - now4

                  if arg then
                    if arg < n5 then
                      return
                    end
                    continue
                  end

                  if n5 > 3 then
                    break
                  end
                end
              end
            end

            local function fn38()
              local now4 = os.clock()
              local v15 = fn37(0.5)
              if not v15 then
                return nil
              end

              while (os.clock() - now4) < 2 do
                if v15 then
                  if v15.Parent == LocalPlayer.Character then
                    return v15
                  end
                end

                if v15 then
                  if v15:IsA("Tool") then
                    if LocalPlayer.Character then
                      local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                      if humanoid then
                        pcall(function()
                          humanoid:EquipTool(v15)
                        end)
                      end
                    end
                  else
                    pcall(function()
                      FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Special Microchip")
                    end)

                    v15 = fn37(0.25)
                  end
                else
                  pcall(function()
                    FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Special Microchip")
                  end)

                  v15 = fn37(0.25)
                end

                local v16 = fn37(0.25, true)
                if v16 then
                  return v16
                end
                v15 = CheckSpecialMicrochip()
                task.wait(0.1)
              end

              return CheckSpecialMicrochip(true)
            end

            local function fn39(arg)
              local map = workspace:FindFirstChild("Map")

              if map then
                local v15 = map:FindFirstChild(arg)
                if v15 then
                  return v15
                end
              end

              return (workspace:FindFirstChild(arg))
            end

            local function fn40(arg)
              if arg then
                if arg:IsA("BasePart") then
                  return arg.CFrame
                end

                if arg:IsA("Model") then
                  return safeInstanceCFrame(arg)
                end
                local humanoidRootPart = arg:FindFirstChild("HumanoidRootPart")

                if not humanoidRootPart then
                  humanoidRootPart = arg:FindFirstChildWhichIsA("BasePart", true)
                  if not humanoidRootPart then
                    return humanoidRootPart
                  end
                end

                return humanoidRootPart.CFrame
              end
            end

            local function fn41(arg)
              local v15 = fn39(arg)
              local v16 = fn40(v15)
              local v17 = nil

              for _, descendant in ipairs(workspace:GetDescendants()) do
                local exitTo = nil

                if (descendant.Name == "RaidSummon2") or (descendant.Name == "RaidSummon") then
                  if v16 then
                    exitTo = 1
                  elseif not v17 then
                    v17 = descendant
                  end
                end

                if exitTo == 1 then
                  local v18 = fn40(descendant)

                  if v18 then
                    if (v18.Position - v16.Position).Magnitude < 2500 then
                      return v15, descendant
                    end
                    continue
                  end

                  continue
                end

                if exitTo == 2 then
                  break
                end
              end

              return v15, v17
            end

            local function fn42(arg)
              local v15 = fn39(arg)
              local raidSummon2, v16

              if v15 then
                raidSummon2 = v15:FindFirstChild("RaidSummon2", true)

                if not raidSummon2 then
                  local v17
                  v16, v17 = fn41(arg)
                  raidSummon2 = v17
                  if not v15 then
                    return v16, raidSummon2
                  end
                end
              else
                v16, raidSummon2 = fn41(arg)
                if not v15 then
                  return v16, raidSummon2
                end
              end

              return v15, raidSummon2
            end

            local function fn43(arg)
              local v15, v16 = fn42(arg)
              local button, clickDetector

              if v16 then
                button = v16:FindFirstChild("Button", true)

                if button then
                  clickDetector = button:FindFirstChildWhichIsA("ClickDetector", true)

                  if not button:IsA("BasePart") then
                    button = button:FindFirstChildWhichIsA("BasePart", true)
                  end
                else
                  button = v16:FindFirstChild("Main", true)

                  if button then
                    clickDetector = button:FindFirstChildWhichIsA("ClickDetector", true)

                    if not button:IsA("BasePart") then
                      button = button:FindFirstChildWhichIsA("BasePart", true)
                    end
                  else
                    clickDetector = button
                  end
                end
              else
                button = v16
                clickDetector = button
                return v15, v16, clickDetector, button
              end

              return v15, v16, clickDetector, button
            end

            local function fn44(arg, arg2, arg3)
              local v15 = fn40(arg3)

              if not v15 then
                v15 = fn40(arg2)

                if not v15 then
                  v15 = fn40(arg)
                  if not v15 then
                    return
                  end
                end
              end

              return v15 + Vector3.new(0, 5, 3)
            end

            local function fn45(arg)
              local v15

              if ScriptStorage.Map then
                v15 = ScriptStorage.Map[arg]

                if not v15 then
                  local v16 = workspace

                  if v16:FindFirstChild("Map") then
                    v15 = workspace.Map:FindFirstChild(arg) or workspace:FindFirstChild(arg)
                  else
                    v15 = workspace:FindFirstChild(arg)
                    return fn40(v15)
                  end
                end
              elseif workspace:FindFirstChild("Map") then
                v15 = workspace.Map:FindFirstChild(arg) or workspace:FindFirstChild(arg)
              else
                v15 = workspace:FindFirstChild(arg)
                return fn40(v15)
              end

              return fn40(v15)
            end

            local function fn46(arg, arg2)
              local flag8 = false

              if arg then
                pcall(function()
                  fireclickdetector(arg)
                  flag8 = true
                end)
              end

              local character = LocalPlayer.Character

              if character then
                character = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

                if arg2 then
                  if character then
                    pcall(function()
                      firetouchinterest(character, arg2, 0)
                      task.wait()
                      firetouchinterest(character, arg2, 1)
                      flag8 = true
                    end)

                    return flag8
                  end
                end
              elseif arg2 then
                if character then
                  pcall(function()
                    firetouchinterest(character, arg2, 0)
                    task.wait()
                    firetouchinterest(character, arg2, 1)
                    flag8 = true
                  end)

                  return flag8
                end
              end

              return flag8
            end

            local tbl = {["Boat Castle"] = CFrame.new(-5050, 322, -2960), CircleIsland = CFrame.new(-6440, 250, -4500), ["Circle Island"] = CFrame.new(-6440, 250, -4500)}

            local function fn47(arg)
              warn("TweenClear", arg or "?")

              pcall(function()
                local v15 = TweenInstance2
                if v15 then
                  return (TweenInstance2:Cancel())
                end
                return v15
              end)

              TweenController.ClearGhost()

              pcall(function()
                local character = LocalPlayer.Character

                if character then
                  local humanoid = character:FindFirstChildOfClass("Humanoid")

                  if humanoid then
                    humanoid.Sit = false
                    humanoid.PlatformStand = false
                  end

                  local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                  if humanoidRootPart then
                    humanoidRootPart.Anchored = false
                    humanoidRootPart.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                  end

                  pcall(function()
                    setscriptable(LocalPlayer, "SimulationRadius", true)
                    sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
                  end)
                  return
                end
              end)

              task.wait(0.05)
            end

            local v15 = nil
            local n5 = 0
            local v16 = nil
            local n6 = 0
            local n7 = 0
            local n8 = 30
            local n9 = 120

            local function fn48(arg)
              if FunctionsHandler.RaidController:Get("RaidCommitted") then
                if v16 ~= arg then
                  warn("Lock on:", arg)
                end
              else
                warn("Lock on:", arg)
              end

              n5 = os.time()
              v16 = arg
              FunctionsHandler.RaidController:Set("RaidCommitted", true)
            end

            local function fn49(arg)
              if FunctionsHandler.RaidController:Get("RaidCommitted") then
                warn("Lock off:", arg or "unknown")
              end

              n5 = 0
              v16 = nil
              FunctionsHandler.RaidController:Set("RaidCommitted", false)
            end

            fn36 = function()
              flag5 = false
              flag6 = true
              flag7 = false
              n3 += 1
              n4 = os.clock() + 5
              LastRaidAlert = 0
              LastRaidAlert2 = 0
              v15 = nil
              FunctionsHandler.RaidController:Set("CurrentProgressLevel", nil)
              fn49("raid_completed")
              TweenDebounce = false

              pcall(function()
                if TweenInstance then
                  TweenInstance:Cancel()
                end

                if TweenInstance2 then
                  TweenInstance2:Cancel()
                  return
                end
              end)

              fn47("raid_completed_clear_state")
              warn("Completed -> cleared all raid state")
            end

            FunctionsHandler.RaidController:RegisterMethod("IsLocked", function()
              if SeaIndex == 1 then
                return nil
              end

              if os.clock() < n4 then
                return true
              end

              if flag6 then
                if CombatController.IsRaidActive() then
                  return true
                end
              end

              local ok, result = pcall(function()
                return FunctionsHandler.RaidController.Methods.GetCurrentRaidIsland:Call()
              end)

              if ok then
                result = result or nil
              else
                result = nil
              end

              if fn34(result) then
                fn48("in_raid_dimension")
                if result then
                  return result
                end
                return true
              end

              if FunctionsHandler.RaidController:Get("RaidCommitted") then
                if v16 == "in_raid_dimension" then
                  if n5 > 0 then
                    if (os.time() - n5) <= n9 then
                      return true
                    end
                  end

                  fn49("raid_dimension_expired")
                end
              end

              local v17 = CheckSpecialMicrochip()
              if v17 then
                fn48("special_microchip")
                return v17
              end

              if FunctionsHandler.RaidController:Get("RaidCommitted") then
                if n5 > 0 then
                  if (os.time() - n5) <= n9 then
                    return true
                  end
                end

                fn49("prep_expired")
                return nil
              end

              return nil
            end)

            FunctionsHandler.RaidController:RegisterMethod("Refresh", function()
              local v17 = FunctionsHandler.RaidController.Methods.IsLocked:Call()
              if v17 then
                return v17
              end
              local level = ScriptStorage.PlayerData.Level
              local fragments = ScriptStorage.PlayerData.Fragments
              if level < 1300 then
                return
              end

              if SeaIndex ~= 1 then
                if level < 1500 then
                  if fragments > 2000 then
                    return
                  end
                end

                if level < MaxLevel then
                  if fragments > 5000 then
                    return
                  end
                elseif fragments > 10000 then
                  return
                end

                local v18 = FunctionsHandler.RaidController.Methods.GetRaidableFruit:Call()
                local flag8 = (n7 == 0) or ((os.clock() - n7) >= n8)
                local flag9 = (tonumber(ScriptStorage.PlayerData.Beli) or 0) >= 100000

                if flag9 then
                  flag9 = (os.time() - n6) > 7200
                end

                if not v18 then
                  if flag9 then
                    FunctionsHandler.RaidController:Set("CurrentProgressLevel", "Beli")
                    return "Beli"
                  end
                  return nil
                end

                if flag8 then
                  FunctionsHandler.RaidController:Set("CurrentProgressLevel", v18)
                  return v18
                end

                if flag9 then
                  FunctionsHandler.RaidController:Set("CurrentProgressLevel", "Beli")
                  return "Beli"
                end
                return nil
              end
            end)

            FunctionsHandler.RaidController:RegisterMethod("Start", function()
              local start = FunctionsHandler.RaidController.Methods.Start
              if start.Busy then
                return
              end
              start.Busy = true

              local ok, result = xpcall(function()
                local now4 = os.clock()
                if now4 < n4 then
                  SetTask("MainTask", "Auto Raid - Waiting After Completion")
                  return
                end

                if flag6 then
                  if CombatController.IsRaidActive() then
                    SetTask("MainTask", "Auto Raid - Waiting for server return")
                    return
                  end
                end

                if not FunctionsHandler.RaidController:Get("CurrentChip") then
                  FunctionsHandler.RaidController.Methods.RefreshRaidType:Call()
                end

                if SeaIndex ~= 1 then
                  local ok, result = pcall(function()
                    return FunctionsHandler.RaidController.Methods.GetCurrentRaidIsland:Call()
                  end)

                  local v17 = result

                  if ok then
                    v17 = v17 or nil
                  else
                    v17 = nil
                  end

                  local v18 = fn34(v17)
                  RefreshInventory()

                  if n3 ~= n3 then
                    local v19 = SetTask
                    local str4 = (CombatController.IsRaidActive() and "Auto Raid - Waiting for server return") or "Auto Raid - Waiting After Completion"
                    v19("MainTask", str4)
                    return
                  end

                  FunctionsHandler.RaidController:Set("CurrentProgressLevel", nil)
                  local name2

                  if v17 then
                    fn48("in_raid_dimension")
                    name2 = v17.Name or "dim"
                  elseif v18 then
                    fn48("in_raid_dimension")
                    name2 = "dim"
                  else
                    name2 = "dim"
                  end

                  local v19 = SeaIndex
                  local str4 = (v18 and "raid") or "prep"
                  local str5 = name2 .. ("|" .. (v19 .. ("|" .. str4)))

                  if str5 ~= v15 then
                    v15 = str5
                    local CurrentChip = FunctionsHandler.RaidController:Get("CurrentChip")
                    local v20 = SeaIndex
                    local name3

                    if v17 then
                      name3 = v17.Name

                      if not name3 then
                        if v18 then
                          name3 = "in_dimension"
                        else
                          name3 = "nil"
                        end
                      end
                    elseif v18 then
                      name3 = "in_dimension"
                    else
                      name3 = "nil"
                    end

                    warn("Start chip=", CurrentChip, "sea=", v20, "island=", name3)
                  end

                  if not v18 then
                    local position

                    if v17 then
                      local name3

                      if typeof(v17) ~= "Instance" then
                        v17 = FunctionsHandler.RaidController.Methods.GetCurrentRaidIsland:Call()

                        if v17 then
                          now4 = v17:IsA("BasePart")

                          if now4 then
                            position = v17.Position

                            if position then
                              if v17 then
                                name3 = v17.Name or "Raid Island"
                              else
                                name3 = "Raid Island"
                              end
                            else
                              position = nil

                              if v17 then
                                name3 = v17.Name
                              else
                                name3 = "Raid Island"
                              end
                            end
                          else
                            position = nil
                          end
                        else
                          position = nil
                        end
                      elseif v17:IsA("BasePart") then
                        if v17 then
                          now4 = v17:IsA("BasePart")

                          if now4 then
                            position = v17.Position
                          end
                        else
                          v17 = FunctionsHandler.RaidController.Methods.GetCurrentRaidIsland:Call()
                        end
                      else
                        v17 = FunctionsHandler.RaidController.Methods.GetCurrentRaidIsland:Call()
                      end

                      SetTask("MainTask", "Auto Raid - " .. (tostring(name3) .. " / 5"))
                      fn33()
                      local enemies = workspace:FindFirstChild("Enemies")
                      local v20 = nil

                      if enemies then
                        local v22 = nil
                        v20 = nil

                        for _, child in ipairs(enemies:GetChildren()) do
                          local humanoid = child:FindFirstChildOfClass("Humanoid")
                          local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")

                          if humanoid then
                            if humanoid.Health > 0 then
                              if humanoidRootPart then
                                local v23 = CaculateDistance(humanoidRootPart.Position)

                                if v23 <= 400 then
                                  if v22 then
                                    if v23 < v22 then
                                      v22 = v23
                                      v20 = child
                                    end
                                  else
                                    v22 = v23
                                    v20 = child
                                  end
                                end
                              end
                            end
                          end
                        end
                      end

                      calculateTweenSpeed(name3)

                      if v20 then
                        local now5 = os.time()

                        while v20.Parent do
                          if v20:IsDescendantOf(enemies) then
                            if (os.time() - now5) < 45 then
                              task.wait(0.05)
                              calculateTweenSpeed(name3)
                              local humanoid = v20:FindFirstChildOfClass("Humanoid")
                              local humanoidRootPart = v20:FindFirstChild("HumanoidRootPart")

                              if humanoid then
                                if humanoid.Health <= 0 then
                                  return
                                end

                                if humanoidRootPart then
                                  if CaculateDistance(humanoidRootPart.Position) > 400 then
                                    return
                                  end
                                  CombatController.Attack(v20.Name, nil, nil, nil, {AllowBring = false, TargetInstance = v20})
                                  continue
                                end

                                break
                              end

                              break
                            end

                            break
                          end

                          break
                        end

                        return
                      end

                      if position then
                        local flag8 = (name3 == "Island 2") and (FunctionsHandler.RaidController:Get("CurrentChip") == "Phoenix")
                        local n11 = (flag8 and 300) or 0
                        local n12 = position + Vector3.new(n11, 60, 0)

                        if not TweenController.Playing then
                          if TweenController.Hovering then
                            stopTween(false)
                          end

                          if CaculateDistance(n12) > 8 then
                            TweenController.Create(n12, false, true)
                          end
                        end

                        return
                      end

                      SetTask("MainTask", "Auto Raid - Waiting for island")
                      return
                    else
                      if v16 == "in_raid_dimension" then
                        if n5 > 0 then
                          if (os.time() - n5) <= n9 then
                            SetTask("MainTask", "Auto Raid - Waiting for raid state")
                            return
                          end
                        end
                      end

                      SetTask("MainTask", "Auto Raid - Buying Chip - " .. FunctionsHandler.RaidController:Get("CurrentChip"))
                      local v20 = CheckSpecialMicrochip()
                      local flag8 = not v20

                      if v20 then
                        if flag8 then
                          local v22 = FunctionsHandler.RaidController.Methods.GetRaidableFruit:Call()
                          local num = tonumber(ScriptStorage.PlayerData.Beli)

                          if num then
                            if v22 then
                              local n11, fn50, v23, n12, exitTo2

                              if n7 ~= 0 then
                                if n8 <= (os.clock() - n7) then
                                  n7 = os.clock()
                                  warn("Prep LoadFruit", v22.Name)
                                  fn48("buying_chip")
                                  table.insert(ScriptStorage.IgnoreStoreFruits, v22.Name)

                                  fn50 = function()
                                    Remotes.CommF_:InvokeServer("LoadFruit", v22.Name)
                                  end

                                  pcall(fn50)
                                  v23 = FruitIdToName(v22.Name)
                                  n12 = os.clock() + 1.5
                                  exitTo2 = nil
                                  local exitTo4 = nil

                                  while true do
                                    if ScriptStorage.Tools[v22.Name] then
                                      exitTo4 = 1
                                    else
                                      if not v23 then
                                        task.wait(0.1)

                                        if n12 <= os.clock() then
                                          exitTo4 = 2
                                          break
                                        else
                                          continue
                                        end
                                      end
                                    end

                                    break
                                  end

                                  if exitTo4 ~= 1 then
                                    if exitTo4 ~= 2 then
                                      if ScriptStorage.Tools[v23] then
                                        exitTo2 = 1
                                      else
                                        task.wait(0.1)

                                        if n12 > os.clock() then
                                          local exitTo5 = nil

                                          while true do
                                            if ScriptStorage.Tools[v22.Name] then
                                              exitTo5 = 1
                                            else
                                              if v23 then
                                                exitTo5 = 2
                                                break
                                              else
                                                task.wait(0.1)
                                                if n12 > os.clock() then
                                                  continue
                                                end
                                              end
                                            end

                                            break
                                          end

                                          if exitTo5 == 1 then
                                            exitTo2 = 1
                                          end
                                        end
                                      end

                                      if exitTo2 ~= 1 then
                                        fn49("raid_fruit_load_failed")
                                        warn("Raid fruit did not load", v22.Name)
                                        return
                                      end

                                      pcall(function()
                                        Remotes.CommF_:InvokeServer("RaidsNpc", "Select", FunctionsHandler.RaidController:Get("CurrentChip"))
                                      end)

                                      fn37(1.5)

                                      if not CheckSpecialMicrochip() then
                                        if not fn37(1) then
                                          n6 = os.time()
                                          fn49("buy_chip_failed")
                                          warn("Prep buy chip failed or cooldown active")
                                          return
                                        end
                                      end

                                      local v24 = ({nil, "CircleIsland", "Boat Castle"})[SeaIndex]

                                      local v25, v26, v27, v28 = fn43(v24)
                                      local now5, exitTo3, humanoid, now6, v29

                                      if v27 then
                                        now5 = os.clock()
                                        SetTask("MainTask", "Auto Raid - Starting Raid")
                                        exitTo3 = nil

                                        while true do
                                          if CheckSpecialMicrochip() then
                                            if fn34() then
                                              exitTo3 = 1
                                              break
                                            elseif (os.clock() - now5) <= 30 then
                                              fn38()
                                              flag7 = true
                                              fn46(v27, v28)
                                              stopTween(false)
                                              task.wait(0.25)
                                              continue
                                            end
                                          else
                                            exitTo3 = 1
                                          end

                                          break
                                        end

                                        if exitTo3 ~= 1 then
                                          warn("Prep timeout 30s inserting chip -> resetting character")
                                          flag7 = false
                                          fn49("insert_timeout_reset")

                                          if LocalPlayer.Character then
                                            humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                            if humanoid then
                                              humanoid:ChangeState(15)
                                              task.wait(1.5)
                                              return
                                            end
                                          end

                                          return
                                        end

                                        now6 = os.time()
                                        v29 = SetTask

                                        do
                                          v29("MainTask", "Auto Raid - Waiting Until Raid Is Started")
                                          stopTween(false)

                                          while not fn34() do
                                            if (os.time() - now6) > 30 then
                                              warn("Timeout 30s waiting for raid to start")
                                              flag7 = false
                                              break
                                            else
                                              task.wait(0.5)
                                            end
                                          end

                                          flag7 = false
                                          return
                                        end
                                      elseif v28 then
                                        now5 = os.clock()
                                        SetTask("MainTask", "Auto Raid - Starting Raid")
                                        exitTo3 = nil

                                        while true do
                                          if CheckSpecialMicrochip() then
                                            if fn34() then
                                              exitTo3 = 1
                                              break
                                            elseif (os.clock() - now5) <= 30 then
                                              fn38()
                                              flag7 = true
                                              fn46(v27, v28)
                                              stopTween(false)
                                              task.wait(0.25)
                                              continue
                                            end
                                          else
                                            exitTo3 = 1
                                          end

                                          break
                                        end

                                        if exitTo3 ~= 1 then
                                          warn("Prep timeout 30s inserting chip -> resetting character")
                                          flag7 = false
                                          fn49("insert_timeout_reset")

                                          if LocalPlayer.Character then
                                            humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                            if humanoid then
                                              humanoid:ChangeState(15)
                                              task.wait(1.5)
                                              return
                                            end
                                          end

                                          return
                                        end

                                        now6 = os.time()
                                        v29 = SetTask

                                        do
                                          v29("MainTask", "Auto Raid - Waiting Until Raid Is Started")
                                          stopTween(false)

                                          while not fn34() do
                                            if (os.time() - now6) > 30 then
                                              warn("Timeout 30s waiting for raid to start")
                                              flag7 = false
                                              break
                                            else
                                              task.wait(0.5)
                                            end
                                          end

                                          flag7 = false
                                          return
                                        end
                                      else
                                        local v30 = fn44(v25, v26, v28)

                                        if not v30 then
                                          v30 = tbl[v24]

                                          if not v30 then
                                            return
                                          end
                                        end

                                        SetTask("MainTask", "Auto Raid - Loading Raid Room - " .. tostring(v24))

                                        if TweenController.Hovering then
                                          if TweenController.HoverCFrame then
                                            if (TweenController.HoverCFrame.Position - v30.Position).Magnitude > 8 then
                                              TweenController.Create(v30)
                                            end

                                            return
                                          end

                                          TweenController.Create(v30)
                                          return
                                        end

                                        TweenController.Create(v30)
                                        return
                                      end
                                    end
                                  end
                                else
                                  if num >= 100000 then
                                    if (os.time() - n6) > 7200 then
                                      warn("Prep BuyChip with 100k Beli")
                                      fn48("buying_chip_beli")

                                      pcall(function()
                                        local commF = Remotes.CommF_
                                        commF:InvokeServer("RaidsNpc", "Select", FunctionsHandler.RaidController:Get("CurrentChip"))
                                      end)

                                      fn37(1.5)

                                      if not CheckSpecialMicrochip() then
                                        n6 = os.time()
                                        fn49("buy_chip_failed")
                                        warn("Prep buy chip failed or cooldown active")
                                        return
                                      end
                                    end
                                  end

                                  fn49("no_fruit_or_beli_cooldown")
                                  warn("Prep no raid fruit and not enough Beli or on cooldown")
                                  return
                                end
                              else
                                n7 = os.clock()
                                warn("Prep LoadFruit", v22.Name)
                                fn48("buying_chip")
                                table.insert(ScriptStorage.IgnoreStoreFruits, v22.Name)

                                fn50 = function()
                                  Remotes.CommF_:InvokeServer("LoadFruit", v22.Name)
                                end

                                pcall(fn50)
                                v23 = FruitIdToName(v22.Name)
                                n12 = os.clock() + 1.5
                                exitTo2 = nil
                              end
                            else
                              if num >= 100000 then
                                if (os.time() - n6) > 7200 then
                                  warn("Prep BuyChip with 100k Beli")
                                  fn48("buying_chip_beli")

                                  pcall(function()
                                    local commF = Remotes.CommF_
                                    commF:InvokeServer("RaidsNpc", "Select", FunctionsHandler.RaidController:Get("CurrentChip"))
                                  end)

                                  fn37(1.5)
                                end
                              end

                              fn49("no_fruit_or_beli_cooldown")
                              warn("Prep no raid fruit and not enough Beli or on cooldown")
                              return
                            end
                          else
                            num = 0

                            if not v22 then
                              if num >= 100000 then
                                if (os.time() - n6) > 7200 then
                                  warn("Prep BuyChip with 100k Beli")
                                  fn48("buying_chip_beli")

                                  pcall(function()
                                    local commF = Remotes.CommF_
                                    commF:InvokeServer("RaidsNpc", "Select", FunctionsHandler.RaidController:Get("CurrentChip"))
                                  end)

                                  fn37(1.5)
                                end
                              end

                              fn49("no_fruit_or_beli_cooldown")
                              warn("Prep no raid fruit and not enough Beli or on cooldown")
                              return
                            end
                          end
                        else
                          fn48("special_microchip")
                        end
                      else
                        local tools = ScriptStorage.Tools
                        local flag9 = not tools["Special Microchip"]
                      end
                    end
                  end
                end
              end, debug.traceback)

              start.Busy = false
              if ok then
                return
              end
              error(result, 0)
            end)
          end

          local ignoredDrops = setmetatable({}, {__mode = "k"})
          local dropAttempts = setmetatable({}, {__mode = "k"})

          local function getDropCFrame(drop)
            if not drop or typeof(drop) ~= "Instance" then
              return nil
            end

            if drop:IsA("BasePart") then
              return drop.CFrame
            end

            local handle = drop:FindFirstChild("Handle", true)
            if handle and handle:IsA("BasePart") then
              return handle.CFrame
            end

            if drop:IsA("Model") then
              local ok, pivot = pcall(function()
                return drop:GetPivot()
              end)
              if ok and pivot then
                return pivot
              end
            end

            local root = drop:FindFirstChild("HumanoidRootPart", true)
            if root and root:IsA("BasePart") then
              return root.CFrame
            end

            return nil
          end

          local function isDropIgnored(drop)
            local expiresAt = ignoredDrops[drop]
            if not expiresAt then
              return false
            end

            if os.clock() < expiresAt then
              return true
            end

            ignoredDrops[drop] = nil
            return false
          end

          local function storePickedFruit(item)
  if not item or not item:IsA("Tool") then return end
  local backpack=LocalPlayer:FindFirstChild("Backpack")
  if not item.Parent or (item.Parent~=backpack and item.Parent~=LocalPlayer.Character) then return end
  local id=item:GetAttribute("OriginalName")
  if type(id)~="string" or id=="" or table.find(ScriptStorage.IgnoreStoreFruits,id) then return end
  local ok,why=pcall(function() Remotes.CommF_:InvokeServer("StoreFruit",id,item) end)
  if not ok then Report("[Fruit] "..tostring(why)) end
  task.delay(1,function() if not _G.Stop then pcall(RefreshInventory) end end)
end
local function isDropAlreadyOwned(drop)
            local name=drop.Name
            local id=drop:GetAttribute("OriginalName") or FruitNameToId(name)
            local bag=ScriptStorage.Backpack or {}
            return bag[name]~=nil or bag[(name:gsub(" Fruit$",""))]~=nil or (id~=nil and bag[id]~=nil)
          end
          local function dropDistance(item,level,position)
            if not item or item.Parent~=workspace or not item.Name:find("Fruit",1,true)
              or PlayersService:FindFirstChild(item.Name) or isDropIgnored(item) or isDropAlreadyOwned(item) then return end
            if not (item:IsA("Tool") or item:IsA("BasePart") or item:IsA("Model")) then return end
            if not item:IsA("Tool") and not item.Name:match(" Fruit$") and not item:GetAttribute("OriginalName") then return end
            local cf=getDropCFrame(item)
            if not cf or (level<1000 and isSubmergedPos(cf.Position)) then return end
            local d=(position-cf.Position).Magnitude
            if d<250000 then return d end
          end
          FunctionsHandler.CollectDrops:RegisterMethod("Refresh",function()
            local handler=FunctionsHandler.CollectDrops
            local current=handler:Get("CurrentProgressLevel")
            local root=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not root or (ShouldPreemptForMeleeBuy and ShouldPreemptForMeleeBuy()) then return end
            local level=tonumber(ScriptStorage.PlayerData.Level) or 0
            if current and dropDistance(current,level,root.Position) then return current end
            if current then
              dropAttempts[current]=nil
              storePickedFruit(current)
              handler:Set("CurrentProgressLevel",nil)
              if CurrentTask=="CollectDrops" then TweenController.Stop(false) CurrentTask=nil end
            end
            if os.clock()<(handler.NextScan or 0) then return end
            handler.NextScan=os.clock()+1
            local closest,best=nil,math.huge
            for _,item in ipairs(workspace:GetChildren()) do
              local d=dropDistance(item,level,root.Position)
              if d and d<best then closest,best=item,d end
            end
            handler:Set("CurrentProgressLevel",closest)
            return closest
          end)

          FunctionsHandler.CollectDrops:RegisterMethod("Start", function()
            if ShouldPreemptForMeleeBuy then
              if ShouldPreemptForMeleeBuy() then
                return
              end
            end

            if FunctionsHandler.RaidController then
              if FunctionsHandler.RaidController.Initalized then
                if FunctionsHandler.RaidController.Methods.IsLocked then
                  if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                    FunctionsHandler.CollectDrops:Set("CurrentProgressLevel", nil)
                    return
                  end
                end
              end
            end

            local CurrentProgressLevel = FunctionsHandler.CollectDrops:Get("CurrentProgressLevel")

            local function resumeAfterCollect(drop)
              if drop then
                storePickedFruit(drop)
                ignoredDrops[drop] = os.clock() + Config.DropRetrySeconds
                dropAttempts[drop] = nil
              end
              TweenController.Stop(false)
              FunctionsHandler.CollectDrops:Set("CurrentProgressLevel", nil)
              if CurrentTask == "CollectDrops" then
                CurrentTask = nil
              end
              SetTask("MainTask", "Selecting next task after fruit collection")
            end

            if CurrentProgressLevel and CurrentProgressLevel.Parent == workspace then
              local attemptAt = dropAttempts[CurrentProgressLevel]
              if not attemptAt then
                attemptAt = os.clock()
                dropAttempts[CurrentProgressLevel] = attemptAt
              end
              if os.clock() - attemptAt >= Config.DropAttemptTimeoutSeconds then
                Report("[Andepzai CollectDrops] timed out: " .. CurrentProgressLevel.Name)
                resumeAfterCollect(CurrentProgressLevel)
                return
              end
              local handle = CurrentProgressLevel:FindFirstChild("Handle", true) or CurrentProgressLevel:IsA("BasePart") or CurrentProgressLevel:IsA("Model")
              if handle then
                local modelCFrame = getDropCFrame(CurrentProgressLevel)
                if not modelCFrame then
                  resumeAfterCollect(CurrentProgressLevel)
                  return
                end
                SetTask("MainTask", "Auto Collect Drop Items - " .. tostring(CurrentProgressLevel))

                if not TweenController.Playing then
                  TweenController.Create(modelCFrame)
                end
                if CurrentProgressLevel.Parent == workspace then
                  return
                end
              end
            end

            resumeAfterCollect(CurrentProgressLevel)
          end)

          do
            local n5 = 0

            local function fn37()
              if os.time() < n5 then
                return nil
              end

              local ok, result = pcall(function()
                return Remotes.CommF_:InvokeServer("BuyElectricClaw", true)
              end)

              if ok then
                return result
              end
              return nil
            end

            FunctionsHandler.UtillyItemsActivitation:RegisterMethod("Refresh", function()

              if FunctionsHandler.RaidController then
                if FunctionsHandler.RaidController.Initalized then
                  if FunctionsHandler.RaidController.Methods.IsLocked then
                    if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                      return
                    end
                  end
                end
              end

              if (os.time() - now3) < 20 then
                return
              end

              local handler = FunctionsHandler.UtillyItemsActivitation
              if not SpecialItems or os.clock() >= (handler.RebuildAt or 0) then
                handler.RebuildAt = os.clock() + 20
                SpecialItems = {}
                local tbl = {}
                IceAdmiralPassed = true
                local num = tonumber(FunctionsHandler.Yama:Get("EliteCount"))

                if SeaIndex == 3 then
                  if not ScriptStorage.Backpack.Yama then
                    local ok, result = pcall(function()
                      return Remotes.CommF_:InvokeServer("EliteHunter", "Progress")
                    end)

                    if ok then
                      local num2 = tonumber(result)

                      if num2 then
                        num = num2
                        FunctionsHandler.Yama:Set("EliteCount", num)
                      elseif num then
                        FunctionsHandler.Yama:Set("EliteCount", num)
                      end
                    elseif num then
                      FunctionsHandler.Yama:Set("EliteCount", num)
                    end
                  end
                end

                if SeaIndex == 2 and not ScriptStorage.Backpack.Rengoku then
                  table.insert(SpecialItems, "Hidden Key")
                end

                if SeaIndex == 2 then
                  local map = Services.Workspace:FindFirstChild("Map")
                  local iceCastle = map and map:FindFirstChild("IceCastle")
                  local hall = iceCastle and iceCastle:FindFirstChild("Hall")
                  local libraryDoor = hall and hall:FindFirstChild("LibraryDoor")
                  if libraryDoor and libraryDoor:FindFirstChild("PhoeyuDoor") then
                    table.insert(SpecialItems, "Library Key")
                    IceAdmiralPassed = false
                  end
                end

                if IceAdmiralPassed then
                  table.insert(tbl, "Awakened Ice Admiral")
                end

                local sharkmanKarate = ScriptStorage.Melees["Sharkman Karate"]
                local flag8 = not sharkmanKarate

                if not sharkmanKarate then
                  flag8 = Remotes.CommF_:InvokeServer("BuySharkmanKarate", true)
                end

                SharkmanPassed = typeof(flag8) == "string"

                if typeof(flag8) ~= "string" then
                  TidePassed = true
                  table.insert(tbl, "Tide Keeper")
                else
                  table.insert(SpecialItems, "Water Key")
                end

                if ScriptStorage.Backpack.Yama then
                  table.insert(tbl, "Deandre")
                  table.insert(tbl, "Urban")
                  table.insert(tbl, "Diablo")
                elseif num then
                  if num >= 30 then
                    table.insert(tbl, "Deandre")
                    table.insert(tbl, "Urban")
                    table.insert(tbl, "Diablo")
                  end
                end

                BossesOrder = {}
                for _, name in ipairs(ScriptStorage.BaseBosses) do
                  if not table.find(tbl, name) then table.insert(BossesOrder, name) end
                end
                table.sort(BossesOrder, function(a,b) return a:lower() < b:lower() end)

                if FunctionsHandler.Trevor:Get("IsCompleted") then
                  if not Storage:Get("SwanDefeated") then
                    BossesOrderLevel["Don Swan"] = 1100
                    table.insert(BossesOrder, "Don Swan")

                    if SeaIndex == 2 then
                      if ScriptStorage.PlayerData.Level > 1500 then
                        if Config.AutoHop and not CombatController.FindLiveTarget("Don Swan") then
                          Hop("Hop for don swan")
                        end
                      end
                    end
                  end
                end
              end

              for _, v15 in pairs(SpecialItems) do
                if ScriptStorage.Tools[v15] and os.clock() >= (handler.KeyRetryAt or 0) then
                  if v15 ~= "Water Key" then
                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", v15)
                    return v15
                  end

                  if fn31() == "Sharkman Karate" then
                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", v15)
                    return v15
                  end
                end
              end

              if SeaIndex == 1 then
                local level = ScriptStorage.PlayerData.Level

                if level then
                  if level >= 150 then
                    if not HasLightningBolt(true) then
                      if not fn30("Electro") then
                        FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Mad Scientist Task")
                        return "Mad Scientist Task"
                      end
                    end
                  end
                end
              end

              if ScriptStorage.Tools["Red Key"] then
                FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Red Key")
                return "Red Key"
              end

              if SeaIndex == 3 then
                if ScriptStorage.Tools["Fire Essence"] then
                  if not IsFireEssenceGave then
                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", "Uzoth Essence")
                    return "Uzoth Essence"
                  end
                end
              end
            end)

            FunctionsHandler.UtillyItemsActivitation:RegisterMethod("Start", function()
              if FunctionsHandler.RaidController then
                if FunctionsHandler.RaidController.Initalized then
                  if FunctionsHandler.RaidController.Methods.IsLocked then
                    if FunctionsHandler.RaidController.Methods.IsLocked:Call() then
                      return
                    end
                  end
                end
              end

              local CurrentProgressLevel = FunctionsHandler.UtillyItemsActivitation:Get("CurrentProgressLevel")

              if CurrentProgressLevel ~= "Hidden Key" then
                if CurrentProgressLevel ~= "Water Key" then
                  if CurrentProgressLevel ~= "Library Key" then
                    if CurrentProgressLevel ~= "Red Key" then
                      if CurrentProgressLevel ~= "Previous Hero" then
                        if CurrentProgressLevel ~= "Uzoth Essence" then
                          if CurrentProgressLevel ~= "Mad Scientist Task" then
                            return
                          end
                          SetTask("MainTask", "Electro - Mad Scientist Quest")
                          local v15 = fn26()

                          if v15 ~= 0 then
                            if v15 ~= 5 then
                              if v15 ~= nil then
                                if not HasLightningBolt(true) then
                                  local cframe

                                  if workspace:FindFirstChild("Map") then
                                    local sky = workspace.Map:FindFirstChild("Sky")

                                    if sky then
                                      cframe = (sky:GetPivot() + Vector3.new(0, 350, 0)) or CFrame.new(-4450, 1000, -500)
                                    else
                                      cframe = CFrame.new(-4450, 1000, -500)
                                    end
                                  else
                                    cframe = CFrame.new(-4450, 1000, -500)
                                  end

                                  local now4 = os.clock()
                                  local exitTo = nil

                                  while true do
                                    if HasLightningBolt(true) then
                                      exitTo = 1
                                    else
                                      if (os.clock() - now4) < 120 then
                                        local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                        if humanoid then
                                          if humanoid.Health <= 0 then
                                            exitTo = 2
                                            break
                                          else
                                            local v16 = fn27()[1]

                                            if v16 then
                                              local position = v16.Position
                                              local n6 = v16.CFrame + Vector3.new(0, 3, 0)
                                              SetTask("MainTask", "Electro - Flying to Electric Cloud")
                                              TweenController.Create(n6, true)
                                              local now5 = os.clock()

                                              while CaculateDistance(n6) > 18 do
                                                if (os.clock() - now5) < 20 then
                                                  if not TweenController.Playing then
                                                    if CaculateDistance(n6) > 18 then
                                                      TweenController.Create(n6, true)
                                                    end
                                                  end

                                                  task.wait(0.1)
                                                  continue
                                                end

                                                break
                                              end

                                              SetTask("MainTask", "Electro - Attacking Electric Cloud")
                                              local now6 = os.clock()
                                              local now7 = nil

                                              while not HasLightningBolt(true) and ((os.clock() - now6) < 10) do
                                                local humanoid2 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                                                if not humanoid2 or (humanoid2.Health <= 0) then
                                                  break
                                                end

                                                if v16.Parent then
                                                  position = v16.Position
                                                end

                                                local parent = (v16.Parent and v16) or nil
                                                local cloudPieces = workspace:FindFirstChild("CloudPieces")

                                                if cloudPieces then
                                                  for _, child in ipairs(cloudPieces:GetChildren()) do
                                                    if ((child:IsA("BasePart") and child.Parent) and ((child.Position - position).Magnitude <= 180)) and not parent then
                                                      parent = child
                                                    end
                                                  end
                                                end

                                                if parent then
                                                  TweenController.Hovering = true
                                                  TweenController.HoverCFrame = CFrame.new(position + Vector3.new(0, 3, 0))

                                                  pcall(function()
                                                    FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Melee")
                                                    VirtualInputMgr:SendMouseButtonEvent(0, 0, 0, true, game, 1)
                                                    task.wait(0.04)
                                                    VirtualInputMgr:SendMouseButtonEvent(0, 0, 0, false, game, 1)
                                                  end)

                                                  task.wait(0.08)
                                                  now7 = nil
                                                else
                                                  now7 = now7 or os.clock()
                                                  if (os.clock() - now7) > 1 then
                                                    break
                                                  end
                                                  task.wait(0.1)
                                                end
                                              end

                                              TweenController.Hovering = false
                                              TweenController.HoverCFrame = nil
                                              task.wait(0.2)
                                            else
                                              if CaculateDistance(cframe) > 250 then
                                                SetTask("MainTask", "Electro - Travelling to Charged Cloud Area")
                                                TweenController.Create(cframe, true)
                                              else
                                                SetTask("MainTask", "Electro - Waiting for Charged Cloud")
                                              end

                                              task.wait(0.5)
                                            end

                                            continue
                                          end
                                        else
                                          exitTo = 2
                                          break
                                        end
                                      else
                                        exitTo = 1
                                        break
                                      end
                                    end

                                    break
                                  end

                                  if exitTo ~= 1 then
                                    if exitTo == 2 then
                                      TweenController.ClearGhost()
                                      return
                                    end
                                    TweenController.ClearGhost()
                                    return
                                  end
                                end

                                if HasLightningBolt(true) then
                                  pcall(RefreshInventory)
                                end

                                FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                return
                              end
                            end
                          end

                          local Electro = fn28("Electro")

                          if not Electro then
                            Electro = MeleeNPCCFrameFallbacks.Electro
                            if not Electro then
                              SetTask("SideTask", "Electro | Mad Scientist not found")
                              return
                            end
                          end

                          SetTask("MainTask", "Electro - Travelling to Mad Scientist")
                          TweenController.Create(Electro + Vector3.new(0, 5, 3))
                          local now4 = os.clock()

                          while CaculateDistance(Electro) > 8 do
                            if (os.clock() - now4) < 25 then
                              if LocalPlayer.Character then
                                local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                if humanoid then
                                  if humanoid.Health <= 0 then
                                    TweenController.ClearGhost()
                                    return
                                  end

                                  if not TweenController.Playing then
                                    if CaculateDistance(Electro) > 8 then
                                      TweenController.Create(Electro + Vector3.new(0, 5, 3))
                                    end
                                  end

                                  task.wait(0.1)
                                  continue
                                end

                                TweenController.ClearGhost()
                                return
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            break
                          end

                          if CaculateDistance(Electro) > 8 then
                            SetTask("SideTask", "Electro | Mad Scientist out of reach")
                            return
                          end
                          Remotes.CommF_:InvokeServer( "AcceptElectroQuest")
                          return
                        end

                        local dragonTalon = fn28("Dragon Talon")

                        if dragonTalon then
                          SetTask("MainTask", "Dragon Talon - Giving Fire Essence to Uzoth")
                          TweenController.Create(dragonTalon + Vector3.new(0, 5, 3))
                          local now4 = os.clock()

                          while CaculateDistance(dragonTalon) > 45 do
                            if (os.clock() - now4) < 25 then
                              if LocalPlayer.Character then
                                local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                if humanoid then
                                  if humanoid.Health <= 0 then
                                    TweenController.ClearGhost()
                                    return
                                  end

                                  if not TweenController.Playing then
                                    if CaculateDistance(dragonTalon) > 45 then
                                      TweenController.Create(dragonTalon + Vector3.new(0, 5, 3))
                                    end
                                  end

                                  task.wait(0.1)
                                  continue
                                end

                                TweenController.ClearGhost()
                                return
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            break
                          end
                        end

                        pcall(function()
                          FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Fire Essence")
                        end)

                        local ok, result = pcall(function()
                          return Remotes.CommF_:InvokeServer("BuyDragonTalon", true)
                        end)

                        task.wait(0.5)
                        pcall(RefreshInventory)
                        warn("DragonTalon essence check ok=", ok, "response=", result)
                        local fireEssence = ScriptStorage.Tools["Fire Essence"]

                        if fireEssence then
                          if ok then
                            if result ~= nil then
                              if typeof(result) ~= "string" then
                                IsFireEssenceGave = true
                                DragonTalonNeedsFireEssence = false
                                Report("Fire Essence Used")
                              elseif not fireEssence then
                                IsFireEssenceGave = true
                                DragonTalonNeedsFireEssence = false
                                Report("Fire Essence Used")
                                FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                return
                              end
                            elseif not fireEssence then
                              IsFireEssenceGave = true
                              DragonTalonNeedsFireEssence = false
                              Report("Fire Essence Used")
                              FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                              return
                            end
                          end
                        else
                          fireEssence = ScriptStorage.Backpack["Fire Essence"]

                          if fireEssence then
                            if ok then
                              if result ~= nil then
                                if typeof(result) ~= "string" then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                elseif not fireEssence then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                  FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                  return
                                end
                              elseif not fireEssence then
                                IsFireEssenceGave = true
                                DragonTalonNeedsFireEssence = false
                                Report("Fire Essence Used")
                                FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                return
                              end
                            end
                          elseif LocalPlayer.Backpack then
                            fireEssence = LocalPlayer.Backpack:FindFirstChild("Fire Essence")

                            if fireEssence then
                              if ok then
                                if result ~= nil then
                                  if typeof(result) ~= "string" then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                  elseif not fireEssence then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                    return
                                  end
                                elseif not fireEssence then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                  FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                  return
                                end
                              end
                            else
                              fireEssence = LocalPlayer.Character

                              if fireEssence then
                                fireEssence = LocalPlayer.Character:FindFirstChild("Fire Essence")

                                if ok then
                                  if result ~= nil then
                                    if typeof(result) ~= "string" then
                                      IsFireEssenceGave = true
                                      DragonTalonNeedsFireEssence = false
                                      Report("Fire Essence Used")
                                    elseif not fireEssence then
                                      IsFireEssenceGave = true
                                      DragonTalonNeedsFireEssence = false
                                      Report("Fire Essence Used")
                                      FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                      return
                                    end
                                  elseif not fireEssence then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                    return
                                  end
                                end
                              elseif ok then
                                if result ~= nil then
                                  if typeof(result) ~= "string" then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                  elseif not fireEssence then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                    return
                                  end
                                elseif not fireEssence then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                  FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                  return
                                end
                              end
                            end
                          else
                            fireEssence = LocalPlayer.Character

                            if fireEssence then
                              fireEssence = LocalPlayer.Character:FindFirstChild("Fire Essence")

                              if ok then
                                if result ~= nil then
                                  if typeof(result) ~= "string" then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                  elseif not fireEssence then
                                    IsFireEssenceGave = true
                                    DragonTalonNeedsFireEssence = false
                                    Report("Fire Essence Used")
                                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                    return
                                  end
                                elseif not fireEssence then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                  FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                  return
                                end
                              end
                            elseif ok then
                              if result ~= nil then
                                if typeof(result) ~= "string" then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                elseif not fireEssence then
                                  IsFireEssenceGave = true
                                  DragonTalonNeedsFireEssence = false
                                  Report("Fire Essence Used")
                                  FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                  return
                                end
                              elseif not fireEssence then
                                IsFireEssenceGave = true
                                DragonTalonNeedsFireEssence = false
                                Report("Fire Essence Used")
                                FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                                return
                              end
                            end
                          end
                        end

                        FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                        return
                      end

                      local electricClaw = fn28("Electric Claw")
                      local now4, humanoid

                      if electricClaw then
                        SetTask("MainTask", "Electric Claw - Travelling to Previous Hero")
                        TweenController.Create(electricClaw + Vector3.new(0, 5, 3))
                        now4 = os.clock()

                        while CaculateDistance(electricClaw) > 45 do
                          if (os.clock() - now4) < 25 then
                            if LocalPlayer.Character then
                              humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                              if humanoid then
                                if humanoid.Health <= 0 then
                                  TweenController.ClearGhost()
                                  return
                                end

                                if not TweenController.Playing then
                                  if CaculateDistance(electricClaw) > 45 then
                                    TweenController.Create(electricClaw + Vector3.new(0, 5, 3))
                                  end
                                end

                                task.wait(0.1)
                                continue
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            TweenController.ClearGhost()
                            return
                          end

                          break
                        end
                      else
                        electricClaw = MeleeNPCCFrameFallbacks["Electric Claw"]

                        if electricClaw then
                          SetTask("MainTask", "Electric Claw - Travelling to Previous Hero")
                          TweenController.Create(electricClaw + Vector3.new(0, 5, 3))
                          now4 = os.clock()

                          while CaculateDistance(electricClaw) > 45 do
                            if (os.clock() - now4) < 25 then
                              if LocalPlayer.Character then
                                humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                if humanoid then
                                  if humanoid.Health <= 0 then
                                    TweenController.ClearGhost()
                                    return
                                  end

                                  if not TweenController.Playing then
                                    if CaculateDistance(electricClaw) > 45 then
                                      TweenController.Create(electricClaw + Vector3.new(0, 5, 3))
                                    end
                                  end

                                  task.wait(0.1)
                                  continue
                                end

                                TweenController.ClearGhost()
                                return
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            break
                          end
                        end
                      end

                      local v15 = fn37()
                      warn("ElectricClaw state near npc=", v15)
                      local n6, fn38, ok, result, v16, now5, humanoid2

                      if v15 == 4 then

                        fn38 = function()
                          return Remotes.CommF_:InvokeServer("BuyElectricClaw", "Start")
                        end

                        ok, result = pcall(fn38)
                        warn("ElectricClaw start ok=", ok, "response=", result)
                        task.wait(0.3)
                        v16 = fn29()
                        SetTask("MainTask", "Electric Claw - Running to Mansion")

                        if v16 then
                          TweenController.Create(v16 + Vector3.new(0, 5, 0))
                        end

                        now5 = os.clock()

                        if v16 then
                          while CaculateDistance(v16) > 35 do
                            if (os.clock() - now5) < 26 then
                              if LocalPlayer.Character then
                                humanoid2 = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                if humanoid2 then
                                  if humanoid2.Health <= 0 then
                                    TweenController.ClearGhost()
                                    return
                                  end

                                  if not TweenController.Playing then
                                    if CaculateDistance(v16) > 35 then
                                      TweenController.Create(v16 + Vector3.new(0, 5, 0))
                                    end
                                  end

                                  task.wait(0.1)
                                  continue
                                end

                                TweenController.ClearGhost()
                                return
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            break
                          end
                        end

                        task.wait(0.5)
                        v15 = fn37()
                        warn("ElectricClaw state after mansion=", v15)

                        if v15 ~= 0 then
                          if v15 ~= 1 then
                            n5 = os.time() + 120
                            FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                            SetTask("MainTask", "Electric Claw quest unavailable; continuing farm")
                            return
                          end
                        end
                      elseif v15 ~= nil then
                        if v15 ~= 0 then
                          if v15 ~= 1 then
                            n5 = os.time() + 120
                            FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                            SetTask("MainTask", "Electric Claw quest unavailable; continuing farm")
                            return
                          end
                        end
                      else

                        fn38 = function()
                          return Remotes.CommF_:InvokeServer("BuyElectricClaw", "Start")
                        end

                        ok, result = pcall(fn38)
                        warn("ElectricClaw start ok=", ok, "response=", result)
                        task.wait(0.3)
                        v16 = fn29()
                        SetTask("MainTask", "Electric Claw - Running to Mansion")

                        if v16 then
                          TweenController.Create(v16 + Vector3.new(0, 5, 0))
                        end

                        now5 = os.clock()

                        if v16 then
                          while CaculateDistance(v16) > 35 do
                            if (os.clock() - now5) < 26 then
                              if LocalPlayer.Character then
                                humanoid2 = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                                if humanoid2 then
                                  if humanoid2.Health <= 0 then
                                    TweenController.ClearGhost()
                                    return
                                  end

                                  if not TweenController.Playing then
                                    if CaculateDistance(v16) > 35 then
                                      TweenController.Create(v16 + Vector3.new(0, 5, 0))
                                    end
                                  end

                                  task.wait(0.1)
                                  continue
                                end

                                TweenController.ClearGhost()
                                return
                              end

                              TweenController.ClearGhost()
                              return
                            end

                            break
                          end
                        end

                        task.wait(0.5)
                        v15 = fn37()
                        warn("ElectricClaw state after mansion=", v15)

                        if v15 ~= 0 then
                          if v15 ~= 1 then
                            n5 = os.time() + 120
                            FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                            SetTask("MainTask", "Electric Claw quest unavailable; continuing farm")
                            return
                          end
                        end
                      end

                      FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                      SetTask("MainTask", "Electric Claw quest completed; waiting for MeleeBuyController")
                      return
                    end

                    Remotes.CommF_:InvokeServer("CakeScientist", "Check")
                    return
                  end

                  local function fn38()
                    Remotes.CommF_:InvokeServer("OpenLibrary")
                  end

                  if pcall(fn38) then
                    local map = Services.Workspace:FindFirstChild("Map")

                    if map then
                      local iceCastle = map:FindFirstChild("IceCastle")

                      if iceCastle then
                        local hall = iceCastle:FindFirstChild("Hall")

                        if hall then
                          local libraryDoor = hall:FindFirstChild("LibraryDoor")

                          if libraryDoor then
                            local phoeyuDoor = libraryDoor:FindFirstChild("PhoeyuDoor")
                          end
                        end
                      end
                    end

                    task.wait(0.5)
                    pcall(RefreshInventory)
                    FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                    return
                  end

                  return
                end

                FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Water Key")

                pcall(function()
                  Remotes.CommF_:InvokeServer("BuySharkmanKarate", true)
                end)

                task.wait(0.5)
                pcall(RefreshInventory)
                FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
                return
              end

              if SeaIndex == 2 and ScriptStorage.Tools["Hidden Key"] and not ScriptStorage.Backpack.Rengoku then
                FunctionsHandler.UtillyItemsActivitation.KeyRetryAt = os.clock() + 10
                Remotes.CommF_:InvokeServer("OpenRengoku")
                pcall(RefreshInventory)
              end
              FunctionsHandler.UtillyItemsActivitation:Set("CurrentProgressLevel", nil)
            end)
          end

          FunctionsHandler.Trevor:RegisterMethod("GetFruit", function()
            for _, v15 in pairs(ScriptStorage.Backpack) do
              if string.find(FruitIdToName(v15.Name), " Fruit") then
                if v15.Value then
                  if v15.Value > 1000000 then
                    if v15.Value < 2500000 then
                      return v15
                    end
                    continue
                  end
                end
              end
            end
          end)

          FunctionsHandler.Trevor:RegisterMethod("Refresh", function()
            if FunctionsHandler.Trevor:Get("IsCompleted") then
              return
            end

            if (os.time() - now3) < 1 then
              return
            end

            if ScriptStorage.PlayerData.Level < 1100 then
              return
            end
            if os.clock()<(FunctionsHandler.Trevor.NextCheck or 0) then return end
            FunctionsHandler.Trevor.NextCheck=os.clock()+10
            local v15 = FunctionsHandler.Trevor.Methods.GetFruit:Call()

            if v15 then
              FunctionsHandler.Trevor:Set("Fruit", v15)
            end

            TrevorDebounce = os.time()

            if not FunctionsHandler.Trevor:Get("IsCompleted") then
              FunctionsHandler.Trevor:Set("IsCompleted", Remotes.CommF_:InvokeServer("TalkTrevor", "1") == 0)
              local commF = Remotes.CommF_
            end

            local IsCompleted = FunctionsHandler.Trevor:Get("IsCompleted")
            local flag8 = not IsCompleted
            if IsCompleted then
              return flag8
            end
            return v15
          end)

          FunctionsHandler.Trevor:RegisterMethod("Start", function()
            local Fruit = FunctionsHandler.Trevor:Get("Fruit")
            if not Fruit or not Config.AllowTrevorFruit then return end
            FunctionsHandler.Trevor:Set("Fruit", nil)
            if not table.find(ScriptStorage.IgnoreStoreFruits,Fruit.Name) then table.insert(ScriptStorage.IgnoreStoreFruits, Fruit.Name) end
            Remotes.CommF_:InvokeServer("LoadFruit", Fruit.Name)
            task.wait()
            FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call(FruitIdToName(Fruit.Name))
            Remotes.CommF_:InvokeServer("TalkTrevor", "1")
            Remotes.CommF_:InvokeServer("TalkTrevor", "2")
            Remotes.CommF_:InvokeServer("TalkTrevor", "3")
            task.wait(1)
            FunctionsHandler.Trevor:Set("IsCompleted", Remotes.CommF_:InvokeServer("TalkTrevor", "1")==0)
            pcall(RefreshInventory)
          end)

          do
            local nextCheck, nextBegin, nextTravel=0,0,0
            FunctionsHandler.ThirdSeaPuzzle:RegisterMethod("Refresh",function()
              if SeaIndex~=2 or ScriptStorage.PlayerData.Level<1500 or os.clock()<nextCheck then return end
              nextCheck=os.clock()+2
              local z=Remotes.CommF_:InvokeServer("ZQuestProgress","Check")
              if z==1 and os.clock()>=nextTravel then return "travel" end
              if z==0 then
                local enemies=workspace:FindFirstChild("Enemies")
                local boss=enemies and enemies:FindFirstChild("rip_indra")
                local health=boss and boss:FindFirstChildOfClass("Humanoid")
                if health and health.Health>0 then return "fight" end
                if os.clock()>=nextBegin then return "begin" end
                return "wait"
              end
            end)
            FunctionsHandler.ThirdSeaPuzzle:RegisterMethod("Start",function(step)
              if step=="travel" then
                nextTravel=os.clock()+12
                SetTask("MainTask","Sea 3 • Zou")
                if Remotes.CommF_:InvokeServer("ZQuestProgress","Zou")==0 then Remotes.CommF_:InvokeServer("TravelZou") end
              elseif step=="begin" then
                nextBegin=os.clock()+12
                SetTask("MainTask","Sea 3 • King Red Head")
                Remotes.CommF_:InvokeServer("ZQuestProgress","Begin")
              elseif step=="fight" then
                local deadline=os.clock()+15
                SetTask("MainTask","Sea 3 • rip_indra")
                CombatController.Attack("rip_indra",nil,nil,nil,{StopCondition=function() return os.clock()>=deadline end})
              else
                SetTask("MainTask","Sea 3 • Chờ rip_indra")
              end
            end)
          end

          FunctionsHandler.Yama:RegisterMethod("Refresh", function()
            if SeaIndex ~= 3 then return end
            if ScriptStorage.Backpack.Yama then
              return
            end

            if os.clock()>=(FunctionsHandler.Yama.NextCheck or 0) then
              FunctionsHandler.Yama.NextCheck=os.clock()+30
              FunctionsHandler.Yama:Set("EliteCount", Remotes.CommF_:InvokeServer("EliteHunter", "Progress"))
            end

            if (tonumber(FunctionsHandler.Yama:Get("EliteCount")) or 0) >= 30 then
              return true
            end
          end)

          FunctionsHandler.Yama:RegisterMethod("Start", function()
            if game:GetService("ReplicatedStorage"):FindFirstChild("FakeIslands") then
              local waterfall = game:GetService("ReplicatedStorage").FakeIslands:FindFirstChild("Waterfall")

              if waterfall then
                local waterfallCFrame = safeInstanceCFrame(waterfall)
                if waterfallCFrame then
                  TweenController.Create(waterfallCFrame)
                end
              end
            end

            local now4 = os.clock()
            local map = workspace:FindFirstChild("Map")

            while true do
              local waterfall = map and map:FindFirstChild("Waterfall")
              if not (waterfall and waterfall:FindFirstChild("SealedKatana")) then
                if (os.clock() - now4) < 25 then
                  task.wait(0.1)
                  continue
                end
              end

              break
            end

            local waterfall = map and map:FindFirstChild("Waterfall")
            local sealedKatana = waterfall and waterfall:FindFirstChild("SealedKatana")
            local hitbox = sealedKatana and sealedKatana:FindFirstChild("Hitbox")
            local clickDetector = hitbox and hitbox:FindFirstChild("ClickDetector")
            if clickDetector then
                    fireclickdetector(clickDetector)
                    return
            end
          end)

          FunctionsHandler.PirateRaid:RegisterMethod("Refresh", function()
            local Senque = FunctionsHandler.PirateRaid:Get("Senque")

            if Senque then
              if (os.time() - Senque) >= 500 then
                return false
              end
              local enemies = workspace:FindFirstChild("Enemies")
              local flag8 = false

              if enemies then
                for _, child in ipairs(enemies:GetChildren()) do
                  local humanoidRootPart = child:FindFirstChild("HumanoidRootPart")
                  local humanoid = child:FindFirstChild("Humanoid")

                  if humanoidRootPart then
                    if humanoid then
                      if humanoid.Health > 0 then
                        if (humanoidRootPart.Position - Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875)).Magnitude <= 600 then
                          flag8 = true
                          break
                        end
                      end
                    end
                  end
                end
              end

              if (os.time() - Senque) > 25 then
                if not flag8 then
                  FunctionsHandler.PirateRaid:Set("Senque", 0)
                  return false
                end
              end

              return true
            end

            return false
          end)

          FunctionsHandler.PirateRaid:RegisterMethod("Start", function()
            SetTask("MainTask", "Pirate Raid / Defending Castle on the Sea")
            local v15 = nil

            for _, v16 in ipairs(GetMonAsSortedRange()) do
              local humanoidRootPart = v16:FindFirstChild("HumanoidRootPart")
              local humanoid = v16:FindFirstChild("Humanoid")

              if humanoidRootPart then
                if humanoid then
                  if humanoid.Health > 0 then
                    if (humanoidRootPart.Position - Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875)).Magnitude <= 600 then
                      v15 = v16
                      break
                    else
                      v15 = nil
                    end
                  else
                    v15 = nil
                  end
                else
                  v15 = nil
                end
              else
                v15 = nil
              end
            end

            if v15 then
              CombatController.Attack(v15.Name)
              return
            end

            if CaculateDistance(Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875)) > 100 then
              TweenController.Create(Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875))
              local now4 = os.clock()

              while CaculateDistance(Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875)) > 100 do
                if (os.clock() - now4) < 20 then
                  if LocalPlayer.Character then
                    local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

                    if humanoid then
                      if humanoid.Health <= 0 then
                        TweenController.ClearGhost()
                        return
                      end

                      if not TweenController.Playing then
                        if CaculateDistance(Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875)) > 100 then
                          TweenController.Create(Vector3.new(-5543.53271484375, 313.8006286621094, -2964.258544921875))
                        end
                      end

                      task.wait(0.1)
                      continue
                    end

                    TweenController.ClearGhost()
                    return
                  end

                  TweenController.ClearGhost()
                  return
                end

                break
              end
            else
              task.wait(1)
              local Senque = FunctionsHandler.PirateRaid:Get("Senque")

              if Senque then
                if (os.time() - Senque) > 25 then
                  FunctionsHandler.PirateRaid:Set("Senque", 0)
                end

                return
              end
            end
          end)

          CheckFullMoon = function(arg)
            if Lighting.Sky.MoonTextureId ~= "http://www.roblox.com/asset/?id=9709149431" then
              return
            end

            if arg then
              return true
            end
            local flag8 = Lighting.ClockTime > 18
            if flag8 then
              return flag8
            end
            return Lighting.ClockTime < 5
          end

          FunctionsHandler.SoulGuitar:RegisterMethod("Refresh", function()
            if Config.SoulGuitar then
              if not ScriptStorage.HuntInventoryReady or ScriptStorage.PlayerData.Level < Config.MaxLevel then
                return
              end

              if not ScriptStorage.MeleesOwned.Godhuman then
                if not ScriptStorage.Backpack.Godhuman then
                  if not ScriptStorage.Tools.Godhuman then
                    local godhuman = ScriptStorage.Melees.Godhuman
                    if not godhuman then
                      return
                    end

                    if godhuman <= 0 then
                      return
                    end
                  end
                end
              end

              if ScriptStorage.Backpack["Skull Guitar"] or ScriptStorage.Backpack["Soul Guitar"] then
                return
              end

              if ScriptStorage.PlayerData.Level < 2300 then
                return
              end
              local count = (ScriptStorage.Backpack.Ectoplasm or {Count = 0}).Count
              local count2 = (ScriptStorage.Backpack.Bones or {Count = 0}).Count
              if count < 250 then
                return 1
              end

              if ScriptStorage.Backpack["Dark Fragment"] then
                if SeaIndex ~= 3 then
                  return
                end
                SoulGuitarProcess = Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Check")

                if SoulGuitarProcess then
                  if SoulGuitarProcess.Swamp then
                    if SoulGuitarProcess.Gravestones then
                      if SoulGuitarProcess.Ghost then
                        if SoulGuitarProcess.Trophies then
                          if SoulGuitarProcess.Pipes then
                            if count2 >= 500 then
                              if not ScriptStorage.Backpack["Skull Guitar"] then
                                return 8
                              end
                            end

                            return
                          end

                          return 6
                        end

                        return 5
                      end

                      return 4
                    end

                    return 3
                  end

                  return 2
                end

                Remotes.CommF_:InvokeServer("gravestoneEvent", 2)
                if CheckFullMoon() then
                  return 7
                end
                SetTask("MainTask", "Hopping for full moon ( soul guitar )")
                Hop("Moon")
                return 7
              end

              return 9
            end
          end)

          FunctionsHandler.SoulGuitar:RegisterMethod("Start", function(arg)
            if arg ~= 7 then
              if arg ~= 1 then
                if arg ~= 9 then
                  if arg ~= 2 then
                    if arg == 3 then
                      local hauntedCastle_ = workspace.Map["Haunted Castle"]
                      local cframe = CFrame.new(-8800, 178, 6033)
                      SetTask("MainTask", "Soul Guitar task 2 / 5: completing placards")
                      TweenController.Create(cframe)
                      local now4 = os.clock()

                      while CaculateDistance(cframe) > 10 do
                        if (os.clock() - now4) < 20 then
                          task.wait(0.1)
                          continue
                        end
                        break
                      end

                      if CaculateDistance(cframe) > 10 then return end
                      -- RealKid Util_Fn_638 and Util_Fn_5287.
                      local sides = {"Right","Right","Left","Right","Left","Left","Left"}
                      for index = #sides, 1, -1 do
                        if _G.Stop then return end
                        local sign = hauntedCastle_:FindFirstChild("Placard"..index)
                        local side = sign and sign:FindFirstChild(sides[index])
                        local indicator = side and side:FindFirstChild("Indicator")
                        local detector = side and side:FindFirstChild("ClickDetector")
                        if not indicator or not detector then
                          Report("Soul Guitar: thiếu Placard"..index)
                          return
                        end
                        if tostring(indicator.BrickColor) ~= "Pearl" then
                          fireclickdetector(detector)
                          task.wait(0.3)
                        end
                      end
                    elseif arg ~= 4 then
                      if arg ~= 5 then
                        if arg ~= 6 then
                          if arg == 8 then
                            Remotes.CommF_:InvokeServer("soulGuitarBuy")
                          end
                        else
                          local model = workspace.Map["Haunted Castle"]["Lab Puzzle"].ColorFloor.Model
                          for key, color in pairs(Pipes) do
                            local tile = model:FindFirstChild(key)
                            if not tile then return end
                            if tile.BrickColor.Name ~= color then
                              fireclickdetector(tile.ClickDetector)
                              task.wait(0.3)
                              return
                            end
                          end
                        end
                      elseif CaculateDistance(CFrame.new(-9530.0126953125, 6.104853630065918, 6054.83349609375)) > 30 then
                        TweenController.Create(CFrame.new(-9530.0126953125, 6.104853630065918, 6054.83349609375))
                      else
                        local tablet = workspace.Map["Haunted Castle"].Tablet
                        local function align(key, angle)
                          local cell = tablet:FindFirstChild(key)
                          local line = cell and cell:FindFirstChild("Line")
                          if not line then return false end
                          if math.abs(math.abs(line.Rotation.Z) - angle) < 0.5 then return true end
                          fireclickdetector(cell.ClickDetector)
                          task.wait(0.3)
                          return false
                        end
                        for _, key in ipairs(BlankTablets) do
                          if not align(key, 0) then return end
                        end
                        for key, trophy in pairs(Trophy) do
                          local handle = workspace.Map["Haunted Castle"].Trophies.Quest[trophy].Handle
                          local xx = select(4, handle.CFrame:GetComponents())
                          if not align(key, math.abs(xx) > 0.99 and 90 or 180) then return end
                        end
                      end
                    else
                      Remotes.CommF_:InvokeServer("GuitarPuzzleProgress", "Ghost")
                    end

                    return
                  end

                  TTL9 = TTL9 or 0
                  local v15 = LastestTime1

                  if os.time() ~= v15 then
                    TTL9 = TTL9 + 1
                    LastestTime1 = os.time()
                  end

                  if TTL9 > 60 then
                    TTL9 = 0
                    if Config.AutoHop then return Hop("Soul Guitar") end
                  end
                  local tbl = {}

                  for _, v16 in Services.Workspace.Enemies:GetChildren() do
                    if v16.Name == "Living Zombie" and CombatController.GetAliveMob(v16) then
                      table.insert(tbl, v16)
                    end
                  end

                  if #tbl < 6 then
                    SetTask("MainTask", "Soul Guitar task 1 / 5: waiting until entity spawn")
                    local anchor = CombatController.GetSpawnAnchor("Living Zombie")
                    if anchor then TweenController.Create(anchor + Vector3.new(0,30,0)) end
                    return
                  end

                  local now4 = os.time()

                  for k, v16 in pairs(tbl) do
                    while task.wait() do
                      if _G.Stop or not CombatController.GetAliveMob(v16) then return end
                      if v16.Humanoid.Health > 7000 then
                        SetTask("MainTask", "Soul Guitar task 1 / 5: Hit mob " .. (k .. " / 6"))
                        FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Melee")

                        if (os.time() - now4) > 60 then
                          return Hop("Soul Guitar")
                        end

                        TweenController.Create(v16.HumanoidRootPart.CFrame + Vector3.new(0, 50, 0))
                        FastAttack:Attack(v16, "Living Zombie")
                        continue
                      end

                      break
                    end
                  end

                  SetTask("MainTask", "Soul Guitar task 1 / 5: Attack")

                  while not _G.Stop and CombatController.FindLiveTarget("Living Zombie") do
                    if os.time()-now4 > 60 then return Hop("Soul Guitar") end
                    CombatController.Attack("Living Zombie",nil,nil,nil,{StopCondition=function() return os.time()-now4 > 60 end})
                    task.wait(0.1)
                  end

                  return
                end

                if SeaIndex ~= 2 then
                  SetTask("MainTask", "Teleport to second sea to farm ectoplasm")
                  return Remotes.CommF_:InvokeServer("TravelDressrosa")
                end
                SetTask("MainTask", "Sea 2 | Get DarkFragments")
                local darkbeard = CombatController.FindLiveTarget("Darkbeard")
                if darkbeard then
                  CombatController.Attack("Darkbeard",nil,nil,nil,{TargetInstance=darkbeard})
                end
                return
              end

              if SeaIndex ~= 2 then
                SetTask("MainTask", "Teleport to second sea to farm ectoplasm")
                return Remotes.CommF_:InvokeServer("TravelDressrosa")
              end
              SetTask("MainTask", "Farming ectoplasms for soul guitar")
              CombatController.Attack({"Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer"})
              return
            end

            local cframe = CFrame.new(-8654, 140, 6167)
            TweenController.Create(cframe)
            local now4 = os.clock()

            while CaculateDistance(cframe) > 5 do
              if (os.clock() - now4) < 20 then
                task.wait(0.1)
                continue
              end
              break
            end

            SoulGuitarProcess = Remotes.CommF_:InvokeServer("gravestoneEvent", 2, true)
          end)

          -- kaigod.lua.txt 11040–11046, 13389–13445. Kaitunmax.txt 16060–16143.
          do
            local points={
              CFrame.new(-10752,417,-9366), CFrame.new(-11672,334,-9474),
              CFrame.new(-12132,521,-10655), CFrame.new(-13336,486,-6985), CFrame.new(-13489,337,-7925)
            }
            local gate=CFrame.new(5677.541,28.5334,357.9483)
            local stepSince,lastMode,lastIndex=0,nil,nil
            local nextPoll,opened,torchIndex,held,lastIndra,attempts,deferUntil=0,nil,1,nil,-math.huge,0,0
            local function active()
              return not _G.Stop and Config.Tushita and SeaIndex==3 and ScriptStorage.PlayerData.Level>=2000
                and ScriptStorage.HuntInventoryReady and not ScriptStorage.Backpack.Tushita and not ScriptStorage.Tools.Tushita
            end
            local function hitbox()
              local map=workspace:FindFirstChild("Map")
              local falls=map and map:FindFirstChild("Waterfall")
              local island=falls and falls:FindFirstChild("IslandModel")
              return island and island:FindFirstChild("Hitbox",true)
            end
            local function nextTorch()
              local map=workspace:FindFirstChild("Map")
              local turtle=map and map:FindFirstChild("Turtle")
              local group=turtle and turtle:FindFirstChild("QuestTorches")
              while torchIndex<=#points do
                local part=group and group:FindFirstChild("Torch"..torchIndex)
                local fx=part and part:FindFirstChild("Particles")
                local light=fx and fx:FindFirstChild("Main")
                if not light or not light.Enabled then return safeInstanceCFrame(part) or points[torchIndex],light end
                torchIndex+=1
                attempts=0
              end
            end
            FunctionsHandler.Tushita:RegisterMethod("Refresh",function()
              if not active() or os.clock()<deferUntil then return end
              local now=os.clock()
              if now>=nextPoll then
                nextPoll=now+3
                opened=nil
                local reply=Remotes.CommF_:InvokeServer("TushitaProgress")
                if type(reply)=="table" then opened=reply.OpenedDoor==true end
              end
              if opened then
                if CombatController.FindLiveTarget("Longma") then return "Longma" end
                return
              end
              local torch=Progression.tool(LocalPlayer,"Holy Torch")
              if torch~=held then held,torchIndex,attempts=torch,1,0 end
              if torch then return "light" end
              if opened==nil then return end
              if CombatController.FindLiveTarget("rip_indra True Form") then lastIndra=now end
              local box=hitbox()
              if (box and box:FindFirstChild("TouchInterest")) or now-lastIndra<20 then return "gate" end
            end)
            FunctionsHandler.Tushita:RegisterMethod("Start",function(mode)
              if not active() then return end
              if mode~=lastMode or lastIndex~=torchIndex then
                lastMode,lastIndex,stepSince=mode,torchIndex,os.clock()
              elseif os.clock()-stepSince>90 then
                deferUntil,lastMode=os.clock()+30,nil
                TweenController.Stop(false)
                SetTask("MainTask","Tushita • Tạm dừng, thử lại sau 30 giây")
                return
              end
              if mode=="Longma" then
                if opened and CombatController.FindLiveTarget("Longma") then
                  CombatController.Attack("Longma")
                  pcall(RefreshInventory)
                end
                return
              end
              if mode=="gate" then
                if not Progression.tool(LocalPlayer,"Holy Torch") then
                  SetTask("MainTask","Tushita • Lấy Holy Torch")
                  TweenController.Create(safeInstanceCFrame(hitbox()) or gate)
                end
                return
              end
              if mode~="light" or not held or Progression.tool(LocalPlayer,"Holy Torch")~=held then return end
              local target,light=nextTorch()
              if not target then
                SetTask("MainTask","Tushita • Chờ xác nhận mở cửa")
                torchIndex,attempts,nextPoll,deferUntil=1,0,0,os.clock()+4
                return
              end
              SetTask("MainTask","Tushita • Thắp đuốc "..torchIndex.."/5")
              if CaculateDistance(target)>10 then TweenController.Create(target) return end
              FunctionsHandler.LocalPlayerController.Methods.EquipTool:Call("Holy Torch")
              if not active() or not LocalPlayer.Character or held.Parent~=LocalPlayer.Character or CaculateDistance(target)>10 then return end
              local reply=Remotes.CommF_:InvokeServer("TushitaProgress","Torch",torchIndex)
              task.wait(0.7)
              if not active() or Progression.tool(LocalPlayer,"Holy Torch")~=held then return end
              if (light and light.Parent and light.Enabled) or (not light and reply~=false) then
                torchIndex+=1
                attempts=0
                if torchIndex>#points then nextPoll=0 end
              else
                attempts+=1
                if attempts>=3 then
                  attempts,nextPoll,deferUntil=0,0,os.clock()+8
                  SetTask("MainTask","Tushita • Chờ xác nhận đuốc "..torchIndex)
                end
              end
            end)
          end

          FunctionsHandler.CursedDualKatana:RegisterMethod("Refresh", function()
            if Config.CursedDualKatana then
              if not ScriptStorage.HuntInventoryReady or ScriptStorage.PlayerData.Level < Config.MaxLevel then
                return
              end

              if not ScriptStorage.MeleesOwned.Godhuman then
                if not ScriptStorage.Backpack.Godhuman then
                  if not ScriptStorage.Tools.Godhuman then
                    local godhuman = ScriptStorage.Melees.Godhuman
                    if not godhuman then
                      return
                    end

                    if godhuman <= 0 then
                      return
                    end
                  end
                end
              end

              local backpack = ScriptStorage.Backpack
              if ScriptStorage.PlayerData.Level < 2200 then
                return
              end

              if backpack["Cursed Dual Katana"] then
                return
              end

              if backpack.Tushita then
                if not Progression.ready(ScriptStorage,LocalPlayer) then
                  return
                end

                if backpack.Yama then

                  if SeaIndex ~= 3 then
                    return
                  end
                  local response = (CdkProgess or Remotes.CommF_:InvokeServer("CDKQuest", "Progress")) or "uwu"

                  if type(response) == "table" then
                    local map = workspace:FindFirstChild("Map")
                    local turtle = map and map:FindFirstChild("Turtle")
                    local cursed = turtle and turtle:FindFirstChild("Cursed")
                    if cursed and cursed:FindFirstChild("Breakable") then
                      return {"break"}
                    end
                    local tbl = {Good = "Tushita", Evil = "Yama"}

                    if response.Good == 4 then
                      if response.Evil == 4 then
                        return {"burn 2"}
                      end
                    end

                    if response.Good ~= 3 then
                      if response.Evil ~= 3 then
                        if response.Opened then
                          for k, v15 in pairs(response) do
                            local exitTo = nil

                            if tbl[k] and type(v15)=="number" then

                              if v15 < 3 then
                                ScriptStorage.CdkCache = {k, v15 + 1}

                                if not ScriptStorage.Tools[tbl[k]] then
                                  Remotes.CommF_:InvokeServer("LoadItem", tbl[k])
                                end

                                Remotes.CommF_:InvokeServer("CDKQuest", "StartTrial", k)
                                SetTask("MainTask", "Cursed Dual Katana - " .. (tostring(tbl[k]) .. (" " .. tostring(k))))
                                return false
                              end

                              continue
                            end

                            break
                          end
                        end

                        local cdkCache = ScriptStorage.CdkCache

                        if cdkCache then
                          local v15 = cdkCache[1]
                          local v16 = cdkCache[2]

                          if v15 ~= "Evil" then
                            if v15 == "Good" then
                              if v16 == 2 then
                                SetTask("SideTask", "CDK Quest / Waiting until pirate raid started")
                                return
                              end

                              if v16 == 3 then
                                if not ScriptStorage.Enemies["Cake Queen"] then
                                  Hop("Cake Queen Find")
                                  SetTask("SideTask", "CDK Quest / Waiting until Cake Queen boss spawned")
                                  return
                                end
                              end
                            end
                          elseif v16 ~= 3 then
                            if v15 == "Good" then
                              if v16 == 2 then
                                SetTask("SideTask", "CDK Quest / Waiting until pirate raid started")
                                return
                              end

                              if v16 == 3 then
                                if not ScriptStorage.Enemies["Cake Queen"] then
                                  Hop("Cake Queen Find")
                                  SetTask("SideTask", "CDK Quest / Waiting until Cake Queen boss spawned")
                                  return
                                end
                              end
                            end
                          elseif not ScriptStorage.Enemies["Soul Reaper"] then
                            ForceToRollBone = true
                            return
                          end

                          return cdkCache
                        end

                        return
                      end
                    end

                    return {"burn"}
                  end

                  return
                end

                return
              end

              return
            end
          end)

          FunctionsHandler.CursedDualKatana:RegisterMethod("GetHazeMon", function()
            local tbl = {}

            for _, v15 in LocalPlayer.QuestHaze:GetChildren() do
              if v15.Value > 0 then
                table.insert(tbl, v15)
              end
            end

            table.sort(tbl, function(arg, arg2)
              return CaculateDistance(arg:GetAttribute("Position")) < CaculateDistance(arg2:GetAttribute("Position"))
            end)

            return tostring(tbl[1])
          end)

          do
            local cursedDualKatana = FunctionsHandler.CursedDualKatana
            local registerMethod = cursedDualKatana.RegisterMethod

            local function fn37(arg)
              local v15 = string.gsub(arg, " ", "")
              local now4 = os.time()

              while true do
                local v16 = TorchEnabledTime

                if (os.time() - v16) >= 10 then
                  if (os.time() - now4) <= 60 then
                    task.wait(0.2)
                    continue
                  end
                end

                break
              end

              local ExitDoor, PortalBrick
              while true do
                if _G.Stop or os.time() - now4 > 90 then return end
                task.wait()
                local v16 = workspace.Map:FindFirstChild(v15)

                if v16 then
                  for _, v17 in v16:GetChildren() do
                    if v17 then
                      if string.find(v17.Name, "Torch") then
                        if v17:FindFirstChild("ProximityPrompt") then
                          if v17.ProximityPrompt.Enabled then
                            LocalPlayer.Character.HumanoidRootPart.CFrame = v17.CFrame
                            v17.ProximityPrompt.HoldDuration = 0
                            task.wait(1)
                            local VirtualInputManager = game:GetService("VirtualInputManager")
                            VirtualInputManager:SendKeyEvent(true, "E", 0, game)
                            VirtualInputManager:SendKeyEvent(false, "E", 0, game)
                            local prompt = v17:FindFirstChild("ProximityPrompt")
                            if prompt and prompt.Enabled then fireproximityprompt(prompt) end
                          end
                        end
                      end
                    end

                    for _, v18 in workspace.Enemies:GetChildren() do
                      local humanoidRootPart = v18:FindFirstChild("HumanoidRootPart")
                      local humanoid = v18:FindFirstChild("Humanoid")

                      if humanoidRootPart then
                        if humanoid then
                          if CaculateDistance(humanoidRootPart.CFrame) < 1000 then
                            CombatController.Attack(v18.Name,nil,nil,nil,{TargetInstance=v18,
                              StopCondition=function() return os.time()-now4 > 90 end})
                          end
                        end
                      end
                    end
                  end

                  ExitDoor = v16:FindFirstChild("Exit")

                  if ExitDoor then
                    PortalBrick = tostring(ExitDoor.BrickColor)
                  end
                else
                end

                if PortalBrick ~= "Olivine" then
                  if PortalBrick ~= "Cloudy grey" then
                    continue
                  end
                end

                break
              end

              if ExitDoor then
                TweenController.Create(ExitDoor.CFrame + Vector3.new(0, 3, 0))
              end

              local deadline = os.clock() + 15
              while not _G.Stop and os.clock() < deadline do
                if os.time() - DoneCdkTick <= 15 then return end
                task.wait(0.2)
              end
              if not _G.Stop then Hop("Rejoin") end
            end

            registerMethod(cursedDualKatana, "DoDimension", fn37)
          end

          FunctionsHandler.CursedDualKatana:RegisterMethod("Start", function(arg)
            if arg[1] ~= "break" then
              if arg[1] ~= "burn 2" then
                if arg[1] ~= "burn" then
                  if arg[1] ~= "Evil" then
                    if arg[2] ~= 1 then
                      if arg[2] ~= 3 then
                        return
                      end

                      local deadline = os.clock()+45
                      while true do
                        if _G.Stop or os.clock() >= deadline then return end
                        task.wait()
                        CombatController.Attack("Cake Queen")
                        local v15 = TorchEnabledTime

                        if (os.time() - v15) < 10 then
                          break
                        elseif not ScriptStorage.Enemies["Cake Queen"] then
                          break
                        end
                      end

                      TweenController.Create(LocalPlayer.Character.HumanoidRootPart.CFrame)
                      Report("Cake Queen")
                      FunctionsHandler.CursedDualKatana.Methods.DoDimension.Callback("Heavenly Dimension")
                      CdkProgess = nil
                      return
                    end

                    for _, v15 in game.ReplicatedStorage.NPCs:GetChildren() do
                      if v15.Name == "Luxury Boat Dealer" then
                        local deadline = os.clock()+15
                        while true do
                          if _G.Stop or os.clock() >= deadline then return end
                          task.wait()
                          local v16 = DoneCdkTick

                          if (os.time() - v16) < 15 then
                            return
                          else
                            local dealerCFrame = safeInstanceCFrame(v15)
                            if not dealerCFrame then
                              return
                            end
                            game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = dealerCFrame
                            RealNPC = nil

                            for _, v17 in workspace.NPCs:GetChildren() do
                              local liveFrame = safeInstanceCFrame(v17)
                              if v17.Name == v15.Name and liveFrame and CaculateDistance(liveFrame, dealerCFrame) < 20 then
                                RealNPC = v17
                                break
                              end
                            end

                            if CaculateDistance(dealerCFrame) < 5 then
                              if RealNPC then
                                break
                              end
                            end
                          end
                        end

                        Remotes.CommF_:InvokeServer("CDKQuest", "BoatQuest", RealNPC)
                        CdkProgess = nil
                        return
                      end
                    end

                    CdkProgess = nil
                    return
                  end

                  if arg[2] ~= 1 then
                    if arg[2] ~= 2 then
                      if arg[2] == 3 then
                        Report("found cdk yama 3")
                        local soulReaper = ScriptStorage.Enemies["Soul Reaper"]

                        if soulReaper then
                          TweenController.Create(safeInstanceCFrame(soulReaper))
                        end

                        local now4 = os.clock()

                        if soulReaper then
                          while soulReaper.Parent do
                            local v15 = TorchEnabledTime

                            if (os.time() - v15) >= 100 then
                              if (os.clock() - now4) < 30 then
                                if FunctionsHandler.RaidController.Methods.GetCurrentRaidIsland:Call() then
                                  pcall(function()
                                    LocalPlayer.Character.Humanoid.Health = 0
                                  end)
                                end

                                task.wait(0.1)
                                continue
                              end
                            end

                            break
                          end
                        end

                        if not ScriptStorage.Enemies["Soul Reaper"] then
                          return
                        end
                        FunctionsHandler.CursedDualKatana.Methods.DoDimension.Callback("Hell Dimension")
                        CdkProgess = nil
                      end
                    else
                      CombatController.Attack(FunctionsHandler.CursedDualKatana.Methods.GetHazeMon:Call())
                      CdkProgess = nil
                    end
                  else
                    local forestPirate = ScriptStorage.Enemies["Forest Pirate"]
                    local create = TweenController.Create
                    local cFrame

                    if forestPirate then
                      cFrame = forestPirate.HumanoidRootPart.CFrame or ScriptStorage.MobRegions["Forest Pirate"][0]
                    else
                      cFrame = ScriptStorage.MobRegions["Forest Pirate"][0]
                      create(cFrame)
                      CdkProgess = nil
                      return
                    end

                    create(cFrame)
                    CdkProgess = nil
                  end

                  return
                end

                local map = workspace:FindFirstChild("Map")
                local turtle = map and map:FindFirstChild("Turtle")
                local cursed = turtle and turtle:FindFirstChild("Cursed")
                if not cursed then
                  SetTask("MainTask", "CDK | Waiting for cursed room")
                  return
                end

                for i = 1, 3 do
                  local v15 = cursed:FindFirstChild("Pedestal" .. i)

                  if v15 then
                    if v15:FindFirstChild("ProximityPrompt") then
                      if v15.ProximityPrompt.Enabled then
                        TweenController.Create(v15.CFrame)
                        local now4 = os.clock()

                        while CaculateDistance(v15.CFrame) >= 5 do
                          if (os.clock() - now4) < 15 then
                            task.wait(0.1)
                            continue
                          end
                          break
                        end

                        fireproximityprompt(v15.ProximityPrompt)
                        task.wait(3)

                        local function fn37()
                          local character = LocalPlayer.Character
                          character.Humanoid.Health = 0
                        end

                        pcall(fn37)
                      end
                    end
                  end

                  CdkProgess = nil
                end

                return
              end

              local map = workspace:FindFirstChild("Map")
              local turtle = map and map:FindFirstChild("Turtle")
              local cursed = turtle and turtle:FindFirstChild("Cursed")
              local pedestal3 = cursed and cursed:FindFirstChild("Pedestal3")
              local pedestalPrompt = pedestal3 and pedestal3:FindFirstChildOfClass("ProximityPrompt")
              if pedestalPrompt and pedestalPrompt.Enabled then
                fireproximityprompt(pedestalPrompt)
                task.wait(1)

                pcall(function()
                  LocalPlayer.Character.Humanoid.Health = 0
                end)

                task.wait(10)
                return
              end

              CDKAttempts = (CDKAttempts or 0) + 1
              TweenController.Create(CFrame.new(-12341.66796875, 603.3455810546875, -6550.6064453125))
              task.wait(5)

              pcall(function()
                LocalPlayer.Character.Humanoid.Health = 0
              end)

              task.wait(5)

              if CDKAttempts > 5 then
                Hop("CDK Stuck")
              end

              CdkProgess = nil
              return
            end

            local map = workspace:FindFirstChild("Map")
            local turtle = map and map:FindFirstChild("Turtle")
            local cursed = turtle and turtle:FindFirstChild("Cursed")
            local breakable = cursed and cursed:FindFirstChild("Breakable")
            if not breakable or not breakable:IsA("BasePart") then
              SetTask("MainTask", "CDK | Waiting for breakable door")
              return
            end
            TweenController.Create(breakable.CFrame)
            Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor")
            Remotes.CommF_:InvokeServer("CDKQuest", "OpenDoor", true)
            CdkProgess = nil
          end)

          do
            local tbl9 = {Listeners = {}}
            TorchEnabledTime = 0
            DoneCdkTick = 0

            local function notificationCallBack(arg)
              for k, v15 in pairs(tbl9.Listeners) do
                if string.find(string.lower(arg), string.lower(k)) then
                  v15(arg)
                end
              end
            end

            getgenv().NotificationCallBack = notificationCallBack

            tbl9.RegisterNotifyListener = function(arg, arg2, arg3)
              tbl9.Listeners[arg2] = arg3
            end

            tbl9:RegisterNotifyListener("go!", function()
              LastRaidAlert = os.time()
            end)

            tbl9:RegisterNotifyListener("raid", function()
              LastRaidAlert2 = os.time()
            end)

            tbl9:RegisterNotifyListener("been spotted approaching", function()
              FunctionsHandler.PirateRaid:Set("Senque", os.time())
            end)

            tbl9:RegisterNotifyListener("job", function()
              FunctionsHandler.PirateRaid:Set("Senque", 0)
            end)

            tbl9:RegisterNotifyListener("torch", function()
              TorchEnabledTime = os.time()
            end)

            tbl9:RegisterNotifyListener("scroll reacts", function()
              DoneCdkTick = os.time()
            end)

            tbl9:RegisterNotifyListener("elite", function()
              FunctionsHandler.Yama:Set("EliteCount", Remotes.CommF_:InvokeServer("EliteHunter", "Progress"))
            end)

            tbl9:RegisterNotifyListener("the raid with", function()
              stopTween(false)
              TweenController.Hovering = false
              TweenController.HoverCFrame = nil
              fn36()
              if ScriptStorage.PlayerData.Level < MaxLevel then
                return
              end
              Remotes.CommF_:InvokeServer("Awakener", "Awaken")
            end)

            tbl9:RegisterNotifyListener("quest completed", function()
              QuestController:RefreshQuest()
              task.wait()
              if QuestController:GetCurrentClaimQuest() then
                return
              end
              QuestController:MarkAsCompleted()
            end)

            local v15 = nil

            local connected, reason = pcall(function()
            v15 = hookfunction(require(game.ReplicatedStorage.Notification).new, function(arg, arg2)
              local v16 = tostring(tostring(arg or "") .. tostring(arg2 or ""))
              task.defer(notificationCallBack,v16)
              return v15(arg, arg2)
            end)
            end)
            if not connected then Report("Notifications unavailable: "..tostring(reason)) end


            do
              local nextAttempt, page = 0, 1
              Hop = function(limit, region)
                if _G.Stop or Config.AutoHop ~= true or os.clock() < nextAttempt then return false end
                nextAttempt = os.clock() + 12
                local browser = game:GetService("ReplicatedStorage"):FindFirstChild("__ServerBrowser")
                if not browser then return false end
                local cap = game:GetService("Players").MaxPlayers
                for attempt = 1, 3 do
                  local current = page
                  page = page % 10 + 1
                  local ok, servers = pcall(function() return browser:InvokeServer(current) end)
                  if not ok or _G.Stop or not Config.AutoHop then return false end
                  if type(servers) == "table" then
                    local choices = {}
                    for id, meta in pairs(servers) do
                      local count = type(meta)=="table" and tonumber(meta.Count)
                      if type(id)=="string" and id~="" and id~=game.JobId and count and count>=0 and count%1==0
                          and (cap<=0 or count<cap) and (type(limit)~="number" or count<limit)
                          and (not region or meta.Region==region) then
                        table.insert(choices,id)
                      end
                    end
                    if #choices>0 then
                      local destination = choices[math.random(#choices)]
                      local sent, response = pcall(function() return browser:InvokeServer("teleport",destination) end)
                      return sent and response~=false
                    end
                  end
                end
                return false
              end
            end

            if Config.BlockAcc then
              local name2 = "AndepzaiCon"
              local n5 = 0
              local n6 = 0
              local userId2 = LocalPlayer.UserId

              pcall(function()
                if isfolder("AndepzaiHubKaitunGodMax/BlockAcc") then
                  return
                end
                makefolder("AndepzaiHubKaitunGodMax/BlockAcc")
              end)

              local function fn37()
                local character, andepzaiCon, humanoidRootPart, andepzaiCatBlockAccWeld
                character = LocalPlayer.Character

                if not character then
                  character = workspace:FindFirstChild("Characters")

                  if character then
                    character = workspace.Characters:FindFirstChild(LocalPlayer.Name)
                    if not character then
                      return
                    end
                    andepzaiCon = character:FindFirstChild("AndepzaiCon")

                    if andepzaiCon then
                      if andepzaiCon:IsA("BasePart") then
                        andepzaiCon:SetAttribute("AndepzaiBlockAcc", true)
                        andepzaiCon:SetAttribute("UserId", userId2)
                        andepzaiCon:SetAttribute("UserName", LocalPlayer.Name)
                        andepzaiCon:SetAttribute("JobId", game.JobId)
                        andepzaiCon:SetAttribute("UpdatedAt", os.time())
                        humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                        if humanoidRootPart then
                          andepzaiCon.CFrame = humanoidRootPart.CFrame
                          andepzaiCatBlockAccWeld = andepzaiCon:FindFirstChild("AndepzaiBlockAccWeld")

                          if andepzaiCatBlockAccWeld then
                            if (andepzaiCatBlockAccWeld.Part0 ~= humanoidRootPart) or (andepzaiCatBlockAccWeld.Part1 ~= andepzaiCon) then
                              andepzaiCatBlockAccWeld.Part0 = humanoidRootPart
                              andepzaiCatBlockAccWeld.Part1 = andepzaiCon
                            end
                          else
                            local weldConstraint = Instance.new("WeldConstraint")
                            weldConstraint.Name = "AndepzaiBlockAccWeld"
                            weldConstraint.Part0 = humanoidRootPart
                            weldConstraint.Part1 = andepzaiCon
                            weldConstraint.Parent = andepzaiCon
                          end
                        end

                        return
                      end

                      andepzaiCon:Destroy()
                    end

                    andepzaiCon = Instance.new("Part")
                    andepzaiCon.Name = name2
                    andepzaiCon.Size = Vector3.new(0.15, 0.15, 0.15)
                    andepzaiCon.Transparency = 1
                    andepzaiCon.Anchored = false
                    andepzaiCon.CanCollide = false
                    andepzaiCon.CanTouch = false
                    andepzaiCon.CanQuery = false
                    andepzaiCon.Massless = true
                    andepzaiCon.Parent = character
                    andepzaiCon:SetAttribute("AndepzaiBlockAcc", true)
                    andepzaiCon:SetAttribute("UserId", userId2)
                    andepzaiCon:SetAttribute("UserName", LocalPlayer.Name)
                    andepzaiCon:SetAttribute("JobId", game.JobId)
                    andepzaiCon:SetAttribute("UpdatedAt", os.time())
                    humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      andepzaiCon.CFrame = humanoidRootPart.CFrame
                      andepzaiCatBlockAccWeld = andepzaiCon:FindFirstChild("AndepzaiBlockAccWeld")

                      if andepzaiCatBlockAccWeld then
                        if (andepzaiCatBlockAccWeld.Part0 ~= humanoidRootPart) or (andepzaiCatBlockAccWeld.Part1 ~= andepzaiCon) then
                          andepzaiCatBlockAccWeld.Part0 = humanoidRootPart
                          andepzaiCatBlockAccWeld.Part1 = andepzaiCon
                        end
                      else
                        local weldConstraint = Instance.new("WeldConstraint")
                        weldConstraint.Name = "AndepzaiBlockAccWeld"
                        weldConstraint.Part0 = humanoidRootPart
                        weldConstraint.Part1 = andepzaiCon
                        weldConstraint.Parent = andepzaiCon
                      end
                    end

                    return
                  end
                end

                if not character then
                  return
                end
                andepzaiCon = character:FindFirstChild("AndepzaiCon")

                if andepzaiCon then
                  if andepzaiCon:IsA("BasePart") then
                    andepzaiCon:SetAttribute("AndepzaiBlockAcc", true)
                    andepzaiCon:SetAttribute("UserId", userId2)
                    andepzaiCon:SetAttribute("UserName", LocalPlayer.Name)
                    andepzaiCon:SetAttribute("JobId", game.JobId)
                    andepzaiCon:SetAttribute("UpdatedAt", os.time())
                    humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                    if humanoidRootPart then
                      andepzaiCon.CFrame = humanoidRootPart.CFrame
                      andepzaiCatBlockAccWeld = andepzaiCon:FindFirstChild("AndepzaiBlockAccWeld")

                      if andepzaiCatBlockAccWeld then
                        if (andepzaiCatBlockAccWeld.Part0 ~= humanoidRootPart) or (andepzaiCatBlockAccWeld.Part1 ~= andepzaiCon) then
                          andepzaiCatBlockAccWeld.Part0 = humanoidRootPart
                          andepzaiCatBlockAccWeld.Part1 = andepzaiCon
                        end
                      else
                        local weldConstraint = Instance.new("WeldConstraint")
                        weldConstraint.Name = "AndepzaiBlockAccWeld"
                        weldConstraint.Part0 = humanoidRootPart
                        weldConstraint.Part1 = andepzaiCon
                        weldConstraint.Parent = andepzaiCon
                      end
                    end

                    return
                  end

                  andepzaiCon:Destroy()
                end

                andepzaiCon = Instance.new("Part")
                andepzaiCon.Name = name2
                andepzaiCon.Size = Vector3.new(0.15, 0.15, 0.15)
                andepzaiCon.Transparency = 1
                andepzaiCon.Anchored = false
                andepzaiCon.CanCollide = false
                andepzaiCon.CanTouch = false
                andepzaiCon.CanQuery = false
                andepzaiCon.Massless = true
                andepzaiCon.Parent = character
                andepzaiCon:SetAttribute("AndepzaiBlockAcc", true)
                andepzaiCon:SetAttribute("UserId", userId2)
                andepzaiCon:SetAttribute("UserName", LocalPlayer.Name)
                andepzaiCon:SetAttribute("JobId", game.JobId)
                andepzaiCon:SetAttribute("UpdatedAt", os.time())
                humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

                if humanoidRootPart then
                  andepzaiCon.CFrame = humanoidRootPart.CFrame
                  andepzaiCatBlockAccWeld = andepzaiCon:FindFirstChild("AndepzaiBlockAccWeld")

                  if andepzaiCatBlockAccWeld then
                    if (andepzaiCatBlockAccWeld.Part0 ~= humanoidRootPart) or (andepzaiCatBlockAccWeld.Part1 ~= andepzaiCon) then
                      andepzaiCatBlockAccWeld.Part0 = humanoidRootPart
                      andepzaiCatBlockAccWeld.Part1 = andepzaiCon
                    end
                  else
                    local weldConstraint = Instance.new("WeldConstraint")
                    weldConstraint.Name = "AndepzaiBlockAccWeld"
                    weldConstraint.Part0 = humanoidRootPart
                    weldConstraint.Part1 = andepzaiCon
                    weldConstraint.Parent = andepzaiCon
                  end
                end

                return
              end

              local function fn38()
                pcall(function()
                  local now4 = os.time()
                  local tbl = {}

                  if isfile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json") then
                    local ok, result = pcall(function()
                      return Services.HttpService:JSONDecode(readfile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json"))
                    end)

                    if ok then
                      if type(result) == "table" then
                        tbl = result
                      end
                    end
                  end

                  local accounts = ((type(tbl.Accounts) ~= "table") and {}) or (tbl.Accounts or {})

                  for k, account in pairs(accounts) do
                    if type(account) ~= "table" then
                      accounts[k] = nil
                    else
                      if (now4 - (tonumber(account.UpdatedAt) or 0)) > 25 then
                        accounts[k] = nil
                      end
                    end
                  end

                  local tbl10 = {UserId = userId2, UserName = LocalPlayer.Name, JobId = game.JobId, PlaceId = game.PlaceId, UpdatedAt = now4}
                  accounts[tostring(userId2)] = tbl10
                  writefile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json", Services.HttpService:JSONEncode({UpdatedAt = now4, Accounts = accounts}))
                end)
              end

              local function fn39()
                pcall(function()
                  if isfile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json") then
                    local ok, result = pcall(function()
                      return Services.HttpService:JSONDecode(readfile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json"))
                    end)

                    if ok then
                      if type(result) == "table" then
                        if type(result.Accounts) == "table" then
                          result.Accounts[tostring(userId2)] = nil
                          writefile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json", Services.HttpService:JSONEncode(result))
                          return
                        end
                      end
                    end
                  end
                end)
              end

              local function fn40()
                local num, num2

                for _, player in ipairs(Services.Players:GetPlayers()) do
                  local exitTo = nil

                  if player ~= LocalPlayer then
                    if player.Character then
                      local andepzaiCon = player.Character:FindFirstChild("AndepzaiCon")

                      if andepzaiCon then
                        if andepzaiCon:GetAttribute("AndepzaiBlockAcc") == true then
                          num = tonumber(andepzaiCon:GetAttribute("UserId"))
                          num2 = tonumber(andepzaiCon:GetAttribute("UpdatedAt"))

                          if not num2 then
                            num2 = 0
                          end

                          if num then
                            if num ~= userId2 then
                              if (os.time() - num2) <= 25 then
                                if num < userId2 then
                                  return true
                                end
                              end
                            end
                          end
                        end
                      end
                    end
                  end

                  if exitTo == 1 then
                    break
                  end

                  if exitTo == 2 then
                    if (os.time() - num2) <= 25 then
                      if num < userId2 then
                        return true
                      end
                    end
                  end
                end

                return false
              end

              local function fn41()
                local flag8 = false

                pcall(function()
                  if isfile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json") then
                    local ok, result = pcall(function()
                      return Services.HttpService:JSONDecode(readfile("AndepzaiHubKaitunGodMax/BlockAcc/servers.json"))
                    end)

                    if ok then
                      if type(result) == "table" then
                        if type(result.Accounts) == "table" then
                          local now4 = os.time()
                          local num

                          for _, account in pairs(result.Accounts) do
                            local exitTo = nil

                            if type(account) == "table" then
                              num = tonumber(account.UserId)
                              if num and (num ~= userId2) then
                                exitTo = 1
                              end
                            end

                            if exitTo == 1 then
                              if account.JobId ~= game.JobId then
                                continue
                              end

                              if account.PlaceId ~= game.PlaceId then
                                continue
                              end

                              if (now4 - (tonumber(account.UpdatedAt) or 0)) <= 25 then
                                if num < userId2 then
                                  flag8 = true
                                  return
                                end
                                continue
                              end

                              continue
                            end

                            if exitTo == 2 then
                              break
                            end
                          end

                          return
                        end
                      end
                    end
                  end
                end)

                return flag8
              end

              task.spawn(function()
                while task.wait(4) do
                  pcall(function()
                    fn37()
                    fn38()
                  end)
                end
              end)

              task.spawn(function()
                while task.wait(4) do
                  local flag8 = false

                  pcall(function()
                    flag8 = fn40() or fn41()
                    if flag8 then
                      n5 += 1
                      return
                    end
                    n5 = 0
                  end)

                  if flag8 and (n5 >= 2) and ((os.time() - n6) > 20) then
                    n6 = os.time()
                    SetTask("MainTask", "Hop Server - BlockAcc detected duplicate account (yielding to lower UserId)")
                    fn39()
                    Hop(8)
                    task.wait(8)
                  end
                end
              end)
            end

            Storage = {WRITE_DELAY = 1, Data = {}, Dirty = false}
            Services = {}

            setmetatable(Services, {__index = function(arg, arg2)
              return game:GetService(arg2)
            end})

            LocalPlayer = game.Players.LocalPlayer
            local str4 = "AndepzaiHubKaitunGodMax" .. ("/.storage_u_" .. tostring(LocalPlayer))

            Decode = function(arg)
              return Services.HttpService:JSONDecode(arg)
            end

            Encode = function(arg)
              return Services.HttpService:JSONEncode(arg)
            end

            Storage.Set = function(arg, arg2, arg3)
              if arg.Data[arg2] ~= arg3 then
                arg.Data[arg2] = arg3
                arg.Dirty = true
                return
              end
            end

            Storage.Get = function(arg, arg2)
              return arg.Data[arg2]
            end

            Storage.Save = function(arg)
              if arg.Dirty then
                writefile(str4, Encode(arg.Data))
                arg.Dirty = false
                return
              end
            end

            if not isfile(str4) then
              pcall(function()
                writefile(str4, "{}")
              end)
            end

            Storage.Data = {}

            pcall(function()
              Storage.Data = Decode(readfile(str4) or "{}")
            end)

            spawn(function()
              while task.wait(Storage.WRITE_DELAY) do
                if Storage.Dirty then
                  pcall(function()
                    Storage:Save()
                  end)
                end
              end
            end)

            CreateTraceback("Initalize", "Initalizing script...")

            task.spawn(function()
              pcall(function()
                local playerGui = LocalPlayer:FindFirstChild("PlayerGui")

                if playerGui then
                  if playerGui:FindFirstChild("Main") then
                    if playerGui.Main:FindFirstChild("Settings") then
                      if playerGui.Main.Settings:FindFirstChild("Buttons") then
                        local fastModeButton = playerGui.Main.Settings.Buttons:FindFirstChild("FastModeButton")

                        if fastModeButton then
                          if getconnections then
                            for _, v16 in ipairs(getconnections(fastModeButton.Activated)) do
                              pcall(v16.Function)
                            end

                            return
                          end
                        end
                      end
                    end
                  end
                end
              end)
            end)

            local tbl = {}
            local taskRetryAt = {}
            local schedulerBusy = false
            SetTask("MainTask", "n/a")
            SetTask("SideTask", "n/a")
            ParsingTimes = 101

            local function fn37(arg, arg2)
              if CurrentTask ~= arg then
                TweenController.Hovering = false
                TweenController.HoverCFrame = nil
              end

              if CurrentTask ~= arg then
                TweenController.Stop(false)
              end
              CurrentTask = arg

              pcall(function()
                ScriptStorage.Interface.SetText("DebugLine", arg)
              end)

                local ok, result = xpcall(function()
                  local handler = rawget(FunctionsHandler, arg)
                  local methods = handler and handler.Methods
                  local start = methods and methods.Start
                  if not start or type(start.Call) ~= "function" then
                    error("task handler unavailable: " .. tostring(arg))
                  end
                  start:Call(arg2)
              end, debug.traceback)

              if ok then
                if arg=="SoulGuitar" or arg=="CursedDualKatana" then
                  taskRetryAt[arg]=os.clock()+2
                end
                if arg=="Tushita" then
                  if arg2=="Longma" then taskRetryAt[arg]=os.clock()+10 end
                end
                if arg=="Yama" then
                  taskRetryAt[arg]=os.clock()+15
                  pcall(RefreshInventory)
                end
                return true
              end
              taskRetryAt[arg] = os.clock() + Config.TaskFailureRetrySeconds
              TweenController.Stop(false)
              CurrentTask = nil
              Report("[Andepzai Task " .. tostring(arg) .. "] " .. tostring(result))
              return false
            end

            local function refreshTask(name)
              if name=="Trevor" and (SeaIndex~=2 or not Config.AllowTrevorFruit) then return end

              if os.clock() < (taskRetryAt[name] or 0) then
                return nil
              end
              local handler = rawget(FunctionsHandler, name)
              if Config[name] == false then return nil end
              if not handler or not handler.Initalized then
                return nil
              end
              local methods = handler.Methods
              if not methods or not methods.Refresh or not methods.Start then
                return nil
              end
              local ok, result = xpcall(function()
                return methods.Refresh:Call(false)
              end, debug.traceback)
              if ok then
                return result
              end
              taskRetryAt[name] = os.clock() + Config.TaskFailureRetrySeconds
              Report("[Andepzai Refresh " .. name .. "] " .. tostring(result))
              return nil
            end

            local function selectTask()
              if _G.Stop then
                return
              end
              local liveLevel = tonumber(GetLiveLevel())
              if not liveLevel or liveLevel < 1 then return end
              ScriptStorage.PlayerData.Level = liveLevel
              local replicatedLimit = tonumber(LocalPlayer:GetAttribute("LevelCap"))
              MaxLevel = (replicatedLimit and replicatedLimit>=liveLevel and replicatedLimit<math.huge) and replicatedLimit or Config.MaxLevel
              local flag8 = (SeaIndex ~= 1) and CombatController.IsRaidActive()
              local raidController = FunctionsHandler.RaidController
              local flag9 = false

              if (((SeaIndex ~= 1) and raidController) and raidController.Initalized) and raidController.Methods.IsLocked then
                local ok, result = pcall(function()
                  return raidController.Methods.IsLocked:Call()
                end)

                if ok then
                  flag9 = result or flag9
                end
              end

              if flag8 or flag9 then
                if os.clock() >= (taskRetryAt.RaidController or 0) then
                  fn37("RaidController", flag9 or true)
                end
                return
              end

              local secret=refreshTask("SecretQuest")
              if secret then
                fn37("SecretQuest",secret)
                return
              end
              if (CurrentTask == "BossesTask") or (CurrentTask == "SpecialBossesTask") then
                local v16 = FunctionsHandler[CurrentTask]
                local refresh = (v16 and v16.Methods) and v16.Methods.Refresh
                local start = (v16 and v16.Methods) and v16.Methods.Start

                if refresh and start then
                  local v17 = refreshTask(CurrentTask)
                  if v17 then
                    if fn37(CurrentTask, v17) then
                      return
                    end
                  end
                end
              end

              for _, v16 in ipairs(TasksOrder) do
                local v17 = FunctionsHandler[v16]

                if not v17 then
                  if not tbl[v16] then
                    tbl[v16] = true
                  end
                elseif v17.Initalized then
                  local refresh = v17.Methods.Refresh
                  local start = v17.Methods.Start

                  if refresh and start then
                    local v18 = refreshTask(v16)
                    if v18 then
                      if fn37(v16, v18) then
                        return
                      end
                    end
                  end
                end
              end
            end

            RefreshTasksData = function()
              if schedulerBusy or _G.Stop then
                return
              end
              schedulerBusy = true
              local ok, result = xpcall(selectTask, debug.traceback)
              schedulerBusy = false
              if not ok then
                Report("[Andepzai Scheduler] " .. tostring(result))
              end
            end

            task.spawn(function()
              local statNames = {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"}
              local nextStat = 1
              while not _G.Stop do
                task.wait(0.3)
                if not Config.AutoStats then continue end
                if Config.BananaStats then
                  pcall(AddPoint)
                  continue
                end
                for offset = 0, #statNames - 1 do
                  local index = ((nextStat + offset - 1) % #statNames) + 1
                  local ok, attempted = pcall(AddPoint, statNames[index])
                  if ok and attempted then
                    nextStat = (index % #statNames) + 1
                    break
                  end
                end
              end
            end)

            task.spawn(function()
              pcall(RefreshRace)
            end)

            pcall(function()
              QuestController:RefreshQuest()
            end)

            pcall(RefreshInventory)

            Remotes.CommE.OnClientEvent:Connect(function(...)
              local tbl10 = {...}

              if tbl10[1] then
                if string.find(tostring(tbl10[1]), "Item") then
                  pcall(RefreshInventory)
                  return
                end
              end
            end)

            PlayersService.LocalPlayer.Idled:Connect(function()
              Services.VirtualUser:CaptureController()
              Services.VirtualUser:ClickButton2(Vector2.new())
            end)

            local function fn38()
              if Config.WebhookEnabled then
                if type(Config.WebhookUrl) ~= "string" then
                  return
                end

                if #Config.WebhookUrl < 10 then
                  return
                end

                local ok, result = pcall(function()
                  RefreshInventory()
                  SyncLiveMeleeTools()
                  local data = LocalPlayer:FindFirstChild("Data")
                  local character = LocalPlayer.Character
                  local str5

                  if data then
                    if data:FindFirstChild("Race") then
                      str5 = data.Race.Value or "Unknown"
                    else
                      str5 = "Unknown"
                    end
                  else
                    str5 = "Unknown"
                  end

                  local str6, devilFruit, v16, v17, v18, v19

                  if character then
                    if character:FindFirstChild("RaceTransformed") then
                      str6 = "V4"
                    else
                      v16, v17 = safeInvokeRemote(Remotes.CommF_, 3, "Wenlocktoad", "1")

                      if v16 then
                        if v17 ~= -2 then
                          v18, v19 = safeInvokeRemote(Remotes.CommF_, 3, "Alchemist", "1")
                          str6 = "V1"

                          if v18 then
                            if v19 == -2 then
                              str6 = "V2"
                            end
                          end
                        else
                          str6 = "V3"
                        end
                      else
                        v18, v19 = safeInvokeRemote(Remotes.CommF_, 3, "Alchemist", "1")
                        str6 = "V1"

                        if v18 then
                          if v19 == -2 then
                            str6 = "V2"
                          end
                        end
                      end
                    end

                    devilFruit = data and data:FindFirstChild("DevilFruit")
                  else
                    v16, v17 = safeInvokeRemote(Remotes.CommF_, 3, "Wenlocktoad", "1")

                    if v16 then
                      if v17 ~= -2 then
                        v18, v19 = safeInvokeRemote(Remotes.CommF_, 3, "Alchemist", "1")
                        str6 = "V1"

                        if v18 then
                          if v19 == -2 then
                            str6 = "V2"
                          end
                        end
                      else
                        str6 = "V3"
                        devilFruit = data and data:FindFirstChild("DevilFruit")
                      end
                    else
                      v18, v19 = safeInvokeRemote(Remotes.CommF_, 3, "Alchemist", "1")
                      str6 = "V1"

                      if v18 then
                        if v19 == -2 then
                          str6 = "V2"
                        end
                      end

                      devilFruit = data and data:FindFirstChild("DevilFruit")
                    end
                  end

                  local str7

                  if devilFruit then
                    str7 = devilFruit.Value or "None"
                  else
                    str7 = "None"
                  end

                  local str8 = tostring(str7)
                  local match = (str8:match("^(T%-Rex)") or str8:match("^([^%-]+)")) or str8

                  if LocalPlayer.Backpack then
                    local v20 = LocalPlayer.Backpack:FindFirstChild(str8)

                    if v20 then
                      character = v20
                      character = character:FindFirstChild("Level")
                    elseif character then
                      character = character:FindFirstChild(str8)
                      character = character and character:FindFirstChild("Level")
                    end
                  elseif character then
                    character = character:FindFirstChild(str8)
                    character = character and character:FindFirstChild("Level")
                  end

                  character = character and character.Value
                  local n5 = tonumber(character) or 0
                  local tbl10 = {}
                  local tbl11 = {}
                  local tbl12 = {}
                  local num

                  for k, v20 in pairs(ScriptStorage.MeleesOwned) do
                    local num = tonumber(ScriptStorage.Melees[k]) or 0
                    if v20 and num > 0 then
                      table.insert(tbl10, k .. " [" .. num .. "]")
                    end
                  end

                  local tbl13 = {}
                  local tbl14 = {}
                  local str9

                  for k, v20 in pairs(ScriptStorage.Backpack) do
                    local name2 = v20.Name or k
                    str9 = tostring(name2)

                    if v20.Type ~= "Blox Fruit" then
                      if v20.Type == "Accessory" then
                        if not tbl14[str9] then
                          tbl14[str9] = true
                          table.insert(tbl12, str9)
                        end
                      elseif ((str9 == "Cursed Dual Katana") and tbl14[str9]) or ((str9 ~= "Cursed Dual Katana") and (((str9 == "Yama") and tbl14[str9]) or ((str9 ~= "Yama") and (((str9 == "Tushita") and tbl14[str9]) or ((str9 ~= "Tushita") and ((str9 ~= "Skull Guitar") or tbl14[str9])))))) then
                        exitTo2 = 1
                      else
                        tbl14[str9] = true
                        table.insert(tbl12, str9)
                      end
                    else
                      local match2 = (str9:match("^(T%-Rex)") or str9:match("^([^%-]+)")) or str9

                      if not tbl13[match2] then
                        tbl13[match2] = true
                        table.insert(tbl11, match2)
                      end
                    end
                  end

                  table.sort(tbl10)
                  table.sort(tbl11)
                  table.sort(tbl12)

                  local function fn39(arg)
                    local str10 = table.concat(arg, ", ")

                    if #str10 > 992 then
                      str10 = str10:sub(1, 989) .. "..."
                    end

                    return "```\n" .. (str10 .. "\n```")
                  end

                  local name2 = LocalPlayer.Name
                  local n6

                  if data then
                    if data:FindFirstChild("Level") then
                      n6 = data.Level.Value or 0
                    else
                      n6 = 0
                    end
                  else
                    n6 = 0
                  end

                  local str10 = tostring(n6)
                  local str11 = tostring(str5)
                  local str12

                  if str8 ~= "None" then
                    str12 = match .. (" [" .. (n5 .. "]"))
                  else
                    str12 = "None"
                  end

                  local str13 = name2 .. ("||" .. ("\nLevel : " .. (str10 .. ("\nRace : " .. (str11 .. (" [" .. (str6 .. ("]" .. ("\nFruits : " .. str12)))))))))
                  local tbl15 = {username = "ANDEPZAI HUB", avatar_url = "https://i.pinimg.com/736x/5c/56/b1/5c56b155aa6c7736f192b47787d4052a.jpg", allowed_mentions = {parse = {}}}
                  local embeds = {}
                  local tbl16 = {author = {name = "ANDEPZAI HUB  •  PLAYER PROFILE", icon_url = "https://i.pinimg.com/736x/5c/56/b1/5c56b155aa6c7736f192b47787d4052a.jpg"}, title = "Account Overview", description = "Username : ||" .. str13, color = 16776960}
                  local fields = {}
                  local tbl17 = {name = "Melee", value = fn39(tbl10), inline = false}
                  local tbl18 = {name = "Inventory Fruit", value = fn39(tbl11), inline = false}
                  local tbl19 = {name = "Inventory", value = fn39(tbl12), inline = false}
                  fields[1] = tbl17
                  fields[2] = tbl18
                  fields[3] = tbl19
                  tbl16.fields = fields
                  tbl16.footer = {text = "ANDEPZAI HUB  •  Player Stats", icon_url = "https://i.pinimg.com/736x/5c/56/b1/5c56b155aa6c7736f192b47787d4052a.jpg"}
                  tbl16.timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
                  embeds[1] = tbl16
                  tbl15.embeds = embeds
                  local request_3 = nil

                  if type(http_request) == "function" then
                    request_3 = http_request
                  elseif type(request) == "function" then
                    request_3 = request
                  elseif type(syn) == "table" and type(syn.request) == "function" then
                    request_3 = syn.request
                  end

                  if not request_3 then
                    error("No HTTP request function available")
                  end

                  request_3({Url = Config.WebhookUrl, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = Services.HttpService:JSONEncode(tbl15)})
                end)

                if ok then
                  return
                end
                warn("[Webhook] " .. tostring(result))
                return
              end
            end

            task.spawn(function()
              local lastSent = 0

              while task.wait(30) do
                if (not Config.WebhookEnabled or (type(Config.WebhookUrl) ~= "string")) or (#Config.WebhookUrl < 10) then
                  lastSent = 0
                else
                  local interval = math.max(1, tonumber(Config.WebhookIntervalMinutes) or 5) * 60

                  if (lastSent == 0) or ((os.clock() - lastSent) >= interval) then
                    lastSent = os.clock()
                    fn38()
                  end
                end
              end
            end)

            local v16 = StartTick
            SetTask("MainTask", "Loaded In " .. (math.floor((tick() - v16) * 1000) .. "ms!"))
            QueueList = {}


            local function fn39()
              local ok, result = pcall(function()
                return require(game:GetService("ReplicatedStorage").Controllers.GachaClient)
              end)

              if ok then
                local ok2, result2 = pcall(result.CheckGachaAsync, "ZiolesGacha", "Blox Fruit Gacha")

                if ok2 then
                  if type(result2) ~= "table" then
                    return
                  end

                  if result2.RequirementsMet ~= true then
                    return
                  end
                  pcall(result.PurchaseGachaAsync, "ZiolesGacha")
                  return
                end

                return
              end
            end

            task.spawn(function()
              local n5 = 0
              local n6 = 0
              local n7 = 0

              while not _G.Stop and task.wait(1) do
                local ok, result = xpcall(function()
                  if _G.Stop then return end

                  if game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("SpinnerWindow") then
                    local closeButton = game:GetService("Players").LocalPlayer.PlayerGui.SpinnerWindow:FindFirstChild("CloseButton", true)

                    if closeButton then
                      if getconnections then
                        for _, v17 in ipairs(getconnections(closeButton.MouseButton1Click)) do
                          v17:Fire()
                        end

                        for _, v17 in ipairs(getconnections(closeButton.Activated)) do
                          v17:Fire()
                        end
                      end
                    end
                  end

                  local character = LocalPlayer.Character
                  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                  if CurrentTask~="SecretQuest" and humanoid and humanoid.Sit then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end

                  RefreshPlayerData()
                  pcall(ensureCombatHaki)

                  if runtimeUI then
                    if runtimeUI.SyncRuntimeUI then
                      pcall(runtimeUI.SyncRuntimeUI)
                    end
                  end

                  local raidController = FunctionsHandler.RaidController

                  if raidController then
                    if raidController.Initalized then
                      if raidController.Methods.IsLocked then
                        if not raidController.Methods.IsLocked:Call() then
                          if (os.time() - n5) > 3 then
                            n5 = os.time()
                            FunctionsHandler.MeleesController.Methods.Start:Call()
                          end
                        end
                      elseif (os.time() - n5) > 3 then
                        n5 = os.time()
                        FunctionsHandler.MeleesController.Methods.Start:Call()
                      end
                    elseif (os.time() - n5) > 3 then
                      n5 = os.time()
                      FunctionsHandler.MeleesController.Methods.Start:Call()
                    end
                  elseif (os.time() - n5) > 3 then
                    n5 = os.time()
                    FunctionsHandler.MeleesController.Methods.Start:Call()
                  end

                  if (os.time() - n6) > 60 then
                    n6 = os.time()

                    if Remotes.CommF_:InvokeServer("Cousin", "CheckTime", "DLCBoxData") == true then
                      Remotes.CommF_:InvokeServer("Cousin", "DLCBoxData")
                    end
                  end

                  if (os.time() - n7) >= 30 then
                    n7 = os.time()
                    fn39()
                    return
                  end
                end, debug.traceback)

                if not ok then
                  Report(result)
                end
              end
            end)

            task.spawn(function()
              pcall(RefreshTasksData)
            end)

            local nextTimedHop = StartTick + 1800
            while not _G.Stop and task.wait(0.25) do
              if Config.HopWhenIdle then
                if (os.time() - lastIdleTick) > 180 then
                  SetTask("MainTask", "Rejoining due idle in 3 min")
                  UnifiedReconnect("Rejoining due to idle in 3 min")
                  lastIdleTick = os.time()
                end
              end

              if Config.AutoHop and tick() >= nextTimedHop then
                SetTask("MainTask", "Hop Server - 30 min")
                nextTimedHop = tick() + (Hop("30 min server hop") and 1800 or 30)
              end

              local ok, result = xpcall(RefreshTasksData, debug.traceback)

              if not ok then
                Report(result)
              end
            end
          end
          end

        mmb = startKaitunBot
        local ok, result = xpcall(mmb, debug.traceback)

        if not ok then
          genv2.Andepzai = nil
          warn("[Andepzai Error]: " .. tostring(result))
          pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
              Title = "Andepzai Error",
              Text = tostring(result):sub(1, 100),
              Duration = 10
            })
          end)
        end

        local genv3 = getgenv()

        return true
      end

    end
  end
end
