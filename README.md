# Kaitun

`andepzaikaitun.lua` is a single-file Luau build based on the supplied Andepzai Kaitun source.

Included in the local build:

- level-farm target configured as `3000`;
- Sea 1 quest-line gate at `700` and Sea 2 quest-line gate at `1500`, so travel waits for the current Sea boundary;
- existing quest, sea travel, inventory, item, melee, Godhuman, boss, and hop controllers from the supplied base;
- `KAITUN` HUD label, `ANDEPZAI HUB` dashboard title, and the supplied `1000383129.png` icon loader;
- quest detection through `HUDRoot.Root.HUD.CoreSafeArea.QuestWindow.Title_1`, `TrackedQuestFrame`, and `Main.Quest`, with start retries and NPC refresh;
- quest-NPC fallback matching through the live `workspace.NPCs`/`ReplicatedStorage.NPCs` containers, plus guarded map lookups for Sea travel, Library, Tushita, Yama, and CDK flows;
- initialized Kaitun timing state, corrected raid fruit pricing dispatch, and safe fruit-name parsing for unknown inventory IDs;
- automatic combat Haki activation for Buso and Observation, with active-state checks, retry throttling, `KenDisabled` handling, and the artifact-derived `Global.OM`/`CommE` path;
- auto stat allocation follows the supplied RealKid `Fn_statsSetings` handlers: enabled `Defense`, `Melee`, `Sword`, `Gun`, and `Demon Fruit` entries are processed every `0.3` seconds using the supplied `Stats Value` default `1`;
- level farming keeps the selected quest NPC as the island anchor, chooses the nearest matching live spawn, and refuses the global-spawn fallback while that quest anchor is active, so it cannot jump to a later island just because the local spawn has not streamed in yet;
- quest claiming follows the Banana-style validation flow: GuideData is authoritative, a stale or wrong mob claim is abandoned before retrying, and the normal and underwater LevelFarm loops re-check the target before combat;
- runtime hardening rejects non-Model/non-Part objects before reading `PrimaryPart` or model CFrames, and the task dispatcher reports a missing handler instead of calling nil;
- icon download from `https://raw.githubusercontent.com/vanan2005/Kaitun/main/1000383129.png` when the repository is public and the executor exposes `writefile` plus `getcustomasset` or `getsynasset`.

Run after the repository and icon URL are publicly readable:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/vanan2005/Kaitun/main/andepzaikaitun.lua"))()
```

The local source is not tested in Roblox or Delta here. The supplied base selects quests dynamically from `ReplicatedStorage.Quests`; the requested `2800` to `3000` segment is configured, but its exact current-game quest mapping and RealKid-specific quest names remain unverified.
