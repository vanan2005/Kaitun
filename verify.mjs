import fs from 'node:fs';
import { LuauState } from 'luau-web';

const source = fs.readFileSync(new URL('./andepzaikaitun.lua', import.meta.url), 'utf8');
function section(start, end) {
  const a = source.indexOf(start);
  const b = source.indexOf(end, a + start.length);
  if (a < 0 || b < 0) throw new Error(`Missing source section: ${start}`);
  return source.slice(a, b);
}
const state = await LuauState.createAsync();
let passed = 0;
async function check(name, code) {
  const fn = state.loadstring(code, name, true);
  await fn();
  console.log(`PASS ${name}`);
  passed++;
}
try {
  state.loadstring(source, 'andepzaikaitun.lua', true);
  console.log('PASS whole-file Luau syntax');
  passed++;
  const scheduler = section('            local tbl = {}\n            local taskRetryAt', '            task.spawn(function()\n              local statNames');
  await check('scheduler isolation, retry, reentry and task handoff', `
local clock = 10
local os = {clock = function() return clock end}
local _G = {Stop = false}
local Config = {TaskFailureRetrySeconds = 3}
local SeaIndex = 1
local CurrentTask
local RefreshTasksData
local SetTask = function() end
local ScriptStorage = {Interface = {SetText = function() end}}
local reports, stops, farms, refreshes = {}, 0, 0, 0
local Report = function(text) table.insert(reports, text) end
local TweenController = {Stop = function() stops += 1 end}
local CombatController = {IsRaidActive = function() return false end}
local FunctionsHandler = {}
local TasksOrder = {'Broken', 'LevelFarm'}
local brokenMode = 'refresh'
FunctionsHandler.Broken = {Initalized = true, Methods = {
  Refresh = {Call = function()
    refreshes += 1
    RefreshTasksData()
    if brokenMode == 'refresh' then error('refresh failure') end
    return true
  end},
  Start = {Call = function() error('start failure') end}
}}
FunctionsHandler.LevelFarm = {Initalized = true, Methods = {
  Refresh = {Call = function() return 4 end},
  Start = {Call = function(_, mode) assert(mode == 4); farms += 1 end}
}}
${scheduler}
RefreshTasksData()
assert(farms == 1 and refreshes == 1 and #reports == 1)
RefreshTasksData()
assert(farms == 2 and refreshes == 1)
clock = 14
brokenMode = 'start'
RefreshTasksData()
assert(farms == 3 and refreshes == 2 and #reports == 2)
assert(CurrentTask == 'LevelFarm' and stops >= 3)
_G.Stop = true
RefreshTasksData()
assert(farms == 3)
`);
  const addPoint = section('              AddPoint = function(statName)', '              GetLiveLevel = function()');
  await check('stat batch validation and points bounds', `
local Config = {StatPointBatch = 999, SelectStats = {Melee = true}}
local amount, calls = nil, 0
local points = {Value = 2}
local stats = {FindFirstChild = function(_, name) return name == 'Melee' end}
local data = {FindFirstChild = function(_, name) return ({Points = points, Stats = stats})[name] end}
local LocalPlayer = {FindFirstChild = function() return data end}
local Remotes = {CommF_ = {InvokeServer = function(_, command, name, n)
  assert(command == 'AddPoint' and name == 'Melee'); amount = n; calls += 1
end}}
local AddPoint
${addPoint}
assert(AddPoint('Melee') and amount == 2)
assert(AddPoint('Sword') == false and calls == 1)
points.Value = 'invalid'
assert(AddPoint('Melee') == false)
points.Value = 5
Config.StatPointBatch = 0/0
assert(AddPoint('Melee') and amount == 1)
`);
  const matcher = section('              local function normalizeQuestTarget(name)', '              local function getCurrentClaimQuest()');
  const statWorker = section('              local statNames = {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"}', '\n            end)');
  await check('one new point per tick rotates all five stats', `
local _G = {Stop = false}
local names = {}
local task = {wait = function() if #names >= 5 then _G.Stop = true end end}
local AddPoint = function(name)
  if _G.Stop then return false end
  table.insert(names, name)
  return true
end
${statWorker}
assert(table.concat(names, ',') == 'Melee,Defense,Sword,Gun,Demon Fruit')
`);
  await check('quest target normalization and outer scope', `local questTargetMatches
do
${matcher}
end
assert(questTargetMatches('Military Soldiers (3/8)', 'Mil. Soldier'))
assert(not questTargetMatches('Bandit', 'Snow Bandit'))
assert(not questTargetMatches(nil, 'Bandit'))
`);
  const claim = section('              local function getExpectedQuestTarget(questId, questIndex)', '\n            end\n\n            ScriptStorage.MobRegions');
  await check('quest claiming validates requested family and abandons before start', `
local questTargetMatches
${matcher}
local active = 'Wrong Target'
local events = {}
local task = {wait = function() end}
local getCurrentClaimQuest = function() return active end
local QuestController = {CurrentQuestId = 'DifferentFamily', Quests = {
  Requested = {{Task = {Bandit = 8}}}
}, AbandonQuest = function() table.insert(events, 'abandon'); active = nil end}
local Remotes = {CommF_ = {InvokeServer = function(_, command, id, index)
  assert(command == 'StartQuest'); table.insert(events, 'start'); active = 'Bandit'; return 1
end}}
${claim}
local response, verified = QuestController.StartQuest('Requested', 1)
assert(response == 1 and verified and events[1] == 'abandon' and events[2] == 'start')
QuestController.StartQuest('Requested', 1)
assert(#events == 2)
local _, unknownVerified = QuestController.StartQuest('Unknown', 1)
assert(unknownVerified == false)
`);
  const haki = section('            local hakiToggleState = ', '            MeleeBuyRefreshCache = ');
  await check('Observation detector class and Buso activation', `
local clock = 10
local os = {clock = function() return clock end}
local Config = {['Buy Haki'] = {Buso = true, Observation = true}}
local active, invoked, buso, ken = false, 0, 0, 0
local detector = {IsA = function(_, class) return class == 'BindableFunction' end,
  Invoke = function() invoked += 1; return active end}
local events = {FindFirstChild = function() return detector end}
local rs = {FindFirstChild = function(_, name) return ({Events = events, Global = {}})[name] end}
local Services = {ReplicatedStorage = rs}
local LocalPlayer = {Character = {FindFirstChild = function() return nil end}, HasTag = function() return false end}
local Remotes = {CommF_ = {InvokeServer = function() buso += 1 end}, CommE = {FireServer = function() ken += 1 end}}
local require = function() return {OM = {setActive = function(_, enabled) active = enabled end}} end
local game = {GetService = function() return {FindFirstChild = function() return nil end} end}
local ensureCombatHaki
local FunctionsHandler = {LocalPlayerController = {Methods = {}, RegisterMethod = function(self, name, callback)
  self.Methods[name] = {Call = function(_, ...) return callback(...) end}
end}}
${haki}
ensureCombatHaki()
assert(buso == 1 and ken == 1 and active and invoked > 0)
ensureCombatHaki()
assert(buso == 1 and ken == 1)
`);
  const collection = section('          local ignoredDrops = ', '          do\n            local n5 = 0');
  await check('fruit handle targeting, pickup confirmation, timeout and retry', `
local clock = 10
local os = {clock = function() return clock end}
local Config = {DropRetrySeconds = 60, DropAttemptTimeoutSeconds = 90}
local workspace = {}
local typeof = function(value) return type(value) == 'table' and value.__kind or type(value) end
local movedTo, stops = nil, 0
local TweenController = {Playing = false, Stop = function() stops += 1 end,
  Create = function(cf) movedTo = cf end}
local ScriptStorage = {PlayerData = {Level = 605}, Backpack = {}}
local PlayersService = {FindFirstChild = function() return nil end}
local FruitList = {}
local FruitIdToName = function(value) return value end
local FruitNameToId = function(value) return value end
local SetTask = function() end
local Report = function() end
local isSubmergedPos = function() return false end
local ShouldPreemptForMeleeBuy = function() return false end
local CurrentTask = 'CollectDrops'
local handleCF, pivotCF = {Position = {}}, {Position = {}}
local handle = {CFrame = handleCF, IsA = function(_, class) return class == 'BasePart' end}
local fruit = {__kind = 'Instance', Name = 'Test Fruit', Parent = workspace,
  IsA = function(_, class) return class == 'Model' end,
  FindFirstChild = function(_, name) if name == 'Handle' then return handle end end,
  GetPivot = function() return pivotCF end}
workspace.GetChildren = function() return {fruit} end
local controller = {Methods = {}, Cache = {}}
function controller:RegisterMethod(name, callback) self.Methods[name] = callback end
function controller:Set(key, value) self.Cache[key] = value end
function controller:Get(key) return self.Cache[key] end
local FunctionsHandler = {CollectDrops = controller}
${collection}
assert(controller.Methods.Refresh() == fruit)
controller.Methods.Start()
assert(movedTo == handleCF and controller:Get('CurrentProgressLevel') == fruit and stops == 0)
clock = 101
controller.Methods.Start()
assert(controller:Get('CurrentProgressLevel') == nil and stops == 1)
assert(controller.Methods.Refresh() == nil)
clock = 162
assert(controller.Methods.Refresh() == fruit)
fruit.Parent = {}
controller.Methods.Start()
assert(controller:Get('CurrentProgressLevel') == nil and CurrentTask == nil)
`);
  console.log(`${passed} checks passed; no Roblox runtime was executed.`);
} finally {
  state.destroy();
}
