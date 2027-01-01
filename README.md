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
- auto stat allocation uses the supplied RealKid remote names, rotates one enabled stat per `0.3` second tick, validates the batch, and caps it to currently available points;
- level farming keeps the selected quest NPC as the island anchor, bounds matching enemies by the existing combat search distance, and refuses the global-spawn fallback while that anchor is active;
- quest claiming follows the Banana-style validation flow: GuideData is authoritative, a stale or wrong mob claim is abandoned before retrying, and the normal and underwater LevelFarm loops re-check the target before combat;
- runtime hardening rejects non-Model/non-Part objects before reading `PrimaryPart` or model CFrames, and the task dispatcher reports a missing handler instead of calling nil;
- shared CFrame, quest-matching, movement-stop and Haki helpers have function-level scope so later controllers can call them;
- quest refresh copies a selected family before filtering its boss entry, preserves ForgottenQuest while still in Sea 2, and rejects an empty repeatable family;
- quest claiming resolves the requested family instead of accepting any unrelated active claim;
- task selection is serialized; individual Refresh/Start failures are reported with their controller name and retried after `TaskFailureRetrySeconds`;
- collection targets the fruit Handle, waits for it to leave the ground, and releases movement on completion or `DropAttemptTimeoutSeconds`; failed attempts are skipped for `DropRetrySeconds`;
- the Observation detector uses the supplied Banana `Invoke()` path only for a BindableFunction;
- icon download from `https://raw.githubusercontent.com/vanan2005/Kaitun/main/1000383129.png` when the repository is public and the executor exposes `writefile` plus `getcustomasset` or `getsynasset`.

Run after the repository and icon URL are publicly readable:

Rejoin before loading an updated build. This build refuses duplicate startup in the same server because the supplied base does not safely dispose all prior workers and hooks. Loading this build over an older active run will leave that older run in place and emit a warning.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/vanan2005/Kaitun/main/andepzaikaitun.lua"))()
```

The local source is not tested in Roblox or Delta here. The supplied base selects quests dynamically from `ReplicatedStorage.Quests`; the requested `2800` to `3000` segment is configured, but its exact current-game quest mapping and RealKid-specific quest names remain unverified.

Offline regression checks, using `luau-web` pinned to `1.5.1`:

```sh
npm ci --ignore-scripts
npm test
```

These checks parse the entire script and execute extracted controller functions against mocks. They do not run Roblox, validate executor permissions, or prove live quest completion. See `FIXES.md` for the audit scope and remaining unknowns.
