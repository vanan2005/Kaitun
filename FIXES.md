# Andepzai Kaitun repair audit

## Source provenance

- Current project: `andepzaikaitun.lua`.
- Supplied Banana core: `BananaKaitunFullSource.txt` and `BananaKaitunFullSource_updated.txt`. Their executable code is identical; the updated attachment adds a prose request at its end.
- Supplied Banana reference: `banana_deobfuscated_v3.luau`, particularly `GetQuestData`, `TakeQuestLevel`, `ObservationActive` and `TurnOnObservation`.
- Supplied RealKid reference: `01_RealKidHub_BloxFruits.lua`, particularly `Fn_statsSetings`.
- Supplied evidence: `message(1).txt` and the user's screenshots. A mixed log is not proof that every logged error belongs to this script.

## Repairs in this revision

1. Fixed lexical scope of the quest matcher, safe CFrame resolver, movement stop and combat-Haki maintenance function. A local declaration inside a child block cannot be called from sibling controllers.
2. Serialized task selection and isolated each controller's Refresh and Start errors, allowing eligible later tasks to run after a non-raid controller fails. Errors include the controller name. Active raid cooldown does not dispatch incompatible farming.
3. Removed the deferred recursive scheduler call from collection. Completion releases movement and lets the normal scheduler select its next eligible task.
4. Collection now aims at a valid Handle before a model pivot, waits for the fruit to leave its ground parent, and bounds a failed approach by a configurable timeout and retry delay. Close distance alone is not proof of pickup.
5. Stat allocation rotates between enabled stats, validates the batch and caps it to available points. Rotating avoids a fixed Melee-first order consuming each newly awarded point.
6. Quest requests validate the requested quest family, abandon an unrelated active target before claiming, and return a separate validation flag. Unknown quest data is not certified as a successful matching claim.
7. Quest filtering copies the family table before removing a boss entry, rejects an empty result, and keeps ForgottenQuest eligible while the player remains in Sea 2.
8. Quest-anchored combat rejects matching enemies beyond the existing combat search radius.
9. Observation detection checks BindableFunction before using the supplied Invoke path. Buso/Observation retry throttles remain in place.
10. Duplicate startup is blocked before global configuration is overwritten. Rejoin is required to replace an older active run; this revision does not claim safe hot reload of the supplied base's hooks.
11. Repeated identical errors are throttled, rather than suppressed forever. Raid Start errors propagate after its busy flag is cleared.

## Validation and limits

Run `npm ci --ignore-scripts` followed by `npm test`. The test runner checks whole-file Luau syntax and executes source-extracted scheduler, stat, quest and Haki/collection logic with mock objects. No Roblox client, game compiler or executor was run.

Unverified items remain: current game build identity and quest definitions; live Sea travel; streaming-dependent NPC and spawn availability; actual Haki ownership/activation; all optional item, Godhuman, CDK, Soul Guitar and special quest completion; the exact requested RealKid-specific 2800–3000 progression. Configuring MaxLevel to 3000 does not implement or verify an unidentified special quest line.

The supplied base still uses executor-dependent primitives. Capability errors from another script or executor cannot be attributed or repaired from a mixed traceback alone. A fresh-server run of this revision and its first relevant traceback are needed for any remaining live-runtime failure.
