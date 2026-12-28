# New Horizons II

Minecraft 1.21.1 NeoForge modpack (about 360 mods), run from a Modrinth App profile on Windows and also deployed to a dedicated Linux server. This folder is both the live game instance and the git repo. State described here: 2026-12-27.

- NeoForge 21.1.268, FML 4.0.45. Sinytra Connector is installed, so some Fabric mods run too.
- Work happens on `moonshot2`; `main` is the PR target.

## Working rules

- **The game must be closed before swapping jars or editing config.** Check for `javaw.exe`. Never kill it: it is the user's game. Some mods rewrite their config while running.
- Commit only when asked. The usual dirty files (`config/asyncparticles`, `iris.properties`, `rsls.properties`, `packetfixer.properties`, `structure_cache_overworld.json` and similar) are rewritten by the game on each launch.
- Prefer a datapack or config change over a new mod. Code mods only where nothing else works.
- Do not change signs that already exist in a world. New naming applies to new signs only.
- Text-edit JSON configs. Parsing and re-saving them reformats unrelated values.
- Adding one more structure to the sign or road lists follows a proven pattern; the user is happy to skip a server test for that.
- Python and jq are not installed. Node, Git Bash and JDK 21 (`C:\Program Files\Eclipse Adoptium\jdk-21*`) are.

## Custom mods (no public source; keep them)

The Java sources are inside each jar under `source/`.

### `mods/road_tiers-1.10.0.jar`

Add-on for RoadWeaver (required), with optional hooks into Areas and Random Village Names. It has 14 mixins: 13 into RoadWeaver, 1 into Random Village Names, none into Minecraft.

- Paves roads between "major" stops, directly or through exactly one minor stop. Other roads are natural paths. Half of paved roads get lamps.
- Replaces RoadWeaver's structure prediction with Minecraft's own selection logic (`ExactPredictor`), so stops are not missed or misnamed.
- Draws map icons per structure. Shows undiscovered stops as "Undiscovered Location" until a player has been within 64 blocks. This applies to operators too, unless they turn on "Operators See All Stops" (`operators_see_all`, off by default). It is a per-client setting on the Road Tiers tab of RoadWeaver's settings screen.
- Labels a map stop with its Areas name on first arrival.
- Adds the structure type and a colour to new name signs ("Marshgrove Village"), and supports signs above y 256.
- Puts a "Crossroads" sign where roads lead but the structure failed to generate.
- Buries a "Spawn" sign below the `roadweaver:spawn_cabin` stop, which is the world spawn. The name is its entry in `structure_types`.

**Map background on servers** (added in 1.10.0; the server and clients need the same jar):

- It shows the map background on dedicated servers. RoadWeaver saves it as PNG images in `<world>/data/roadweaver/map/` and its map only reads them from disk, so on a server the background is empty. No config fixes that.
- `MapTileSync` (server) sends the images in view, about 320 KB per second per player, only to players who may open the map. `RemoteTiles` (client) keeps copies in `.cache/road_tiers/map/` and checks them every 10 seconds while the map is open. `MapBackgroundMixin` draws them.
- Areas RoadWeaver has not sampled stay empty, and "Sample Current View" still works only in singleplayer.
- Tested with a separate small server and client: images identical, changed and deleted images followed, access refused without permission, and 1.9.1 and 1.10.0 can connect to each other. The user confirmed it on the real server with the full pack. Singleplayer not tested with 1.10.0.

Config: `config/road_tiers.json` (rules, `structure_types`, `type_colors`; the `_help` key explains each) and `config/road_map_icons.json` (first matching pattern wins). Restart after editing.

**RoadWeaver and Random Village Names updates can break it**, since it patches their internals. Test before updating either (currently 2.3.2 and 6.0).

### `mods/caves_bridge-1.0.0.jar`

Lets Alex's Caves biomes generate when Lithostitched biome injectors (such as Hybrid Aquatic) wrap the overworld. Without it no Alex's Caves biome appears. It cannot be a datapack.

## Datapacks

The Global Packs mod loads everything in `datapacks/` into every world. Folders and zips both load, so do not keep both forms of one pack.

| Pack | Effect |
|---|---|
| `artifact_rarity` | Rarer campsites (count 12 against a default of 40), 15% mimics, rarer campsite artifacts, about 4% artifacts from suspicious sand/gravel. Beach sand is deliberately unchanged |
| `relic_rarity` | Relics and More Relics loot roll at 25% |
| `iron_ingot_rarity` | Iron ingots half as common in loot; 193 loot tables, mob drops excluded |
| `molten_vents_rarity` | Vent chance 1 in 4000 on land, 1 in 3000 underwater |
| `village_spacing` | Village spacing back to vanilla 34/8 with Trek's villages kept |
| `structure_names` | Tag of the 191 structures that get a name sign |
| `bundle_bridge` | Makes Easy Shulker Boxes leave bundles to Vanilla Backport, which fixes bundle scrolling |

- `iron_ingot_rarity` and the archaeology tables hold **generated copies** of other mods' loot tables. After those mods change their loot, the copies are stale and need regenerating.
- Sparse Structures (`spreadFactor: 2.5`, no separate mansion entry) multiplies structure spacing on top of any datapack value. The number of structures falls with its square: 2.5 gives about 36% fewer than the earlier 2, by the user's choice on 2026-12-27. Spacings are rounded down to whole chunks. Changing it moves every structure not generated yet, so in existing worlds roads already planned can lead to nothing (Road Tiers names those "Crossroads").

## Loot rarity: read before tuning

**RAR-Compat makes Artifacts ignore its own config.** Everything in `config/artifacts/` is inert, whatever it says. Artifacts also join the Relics loot pool. Change artifact rarity in `datapacks/artifact_rarity`.

Last full-pack measurement, per 1,000 new chunks: about 2.7 relics, 2.8 artifacts, 1.8 mimics, 9 campsites and 9 iron ingots. Tests that leave out RAR-Compat give wrong numbers.

## Roads, names and areas

A structure can be in up to four places. Keep them in step when adding or removing one:

1. `config/roadweaver/roadweaver.json`, `structureWhitelist` (124 entries): is it a road stop? The blacklist wins over the whitelist. `#minecraft:village` covers Towns and Towers and Trek villages.
2. `datapacks/structure_names/data/randomvillagenames/tags/worldgen/structure/named_villages.json`: does it get a sign?
3. `config/road_tiers.json`: is it major, what type word and colour does it get?
4. `config/road_map_icons.json`: which icon?

- Names come from 1,027 fantasy names in `config/serilum/randomvillagenames.json`. Each is used once per world.
- Roads are planned once per area. Whitelist or prediction changes only show in a new world or unplanned areas.
- `roadWidth` stays at 3 or less.
- Ruins and old dungeons are never major.
- Left out as road stops on purpose: ocean villages and outposts, `explorify:mausoleum`, `betterdungeons:zombie_dungeon`, `structory:taiga_ruin_surface`, `structory:northern_ruin`, `structory:abandoned_camp`, `friendsandfoes:iceologer_cabin`, `friendsandfoes:illusioner_shack`. They have no surface feature, sit in water, or are too small. `structory:taiga_ruin_underground` does have a surface feature and stays.

## Config choices to preserve

| File | Setting |
|---|---|
| `config/fml.toml` | `maxThreads = -1` (the default), on trial since 2026-12-27. It was 1 because of a race in Moonlight (`BlockSetInternalImpl.getOrAddQueue`) that crashed 2 of 8 launches on 2026-12-24. Moonlight 3.9.9 still has that code, but the race needs several mods registering Every Compat modules at once, and Every Compat was removed on 2026-12-26. Set it back to 1 if a crash names `getOrAddQueue` or if Every Compat comes back |
| `config/epicfight-common.toml` | `initialMode = 0`: players start in vanilla mode and opt in with the "Toggle EpicFight/Vanilla Mode" key (Delete). Keep `canSwitchPlayerMode = true`. Mobs keep Epic Fight's animations and attacks for everyone, by the user's choice |
| `config/create_connected-common.toml` | `copycats = false` under `[feature_categories]`, which overrides the individual copycat toggles |
| `config/resourcepackoverrides.json` | Makes most resource packs required and sets their starting order (see Resource packs) |
| `config/BBEConfig.json` | `optimize.sign` = `false`. Better Block Entities bakes signs into the terrain while Amendments draws its own swinging hanging signs, so with it on a static copy stays behind the moving one |
| `config/supplementaries-common.toml` | Cages and jars accept all mobs, including babies |
| `config/improvedmobs/` | No stealing, no difficulty scaling or its display, endermen and zombified piglins stay neutral |
| `config/item_obliterator.json5` | Removes the watering can and the infinite foods |
| `config/trimseffects-config2.json` | One trimmed armour piece gives its effect: diamond level 1, netherite level 2, other materials nothing. Effects are ordered by trim rarity, strongest on the rarest (silence: resistance, down to eye: glowing). Saturation is left out on purpose: too strong |
| `config/morerelics-common.toml` | Loot chances at a quarter of default |
| `terralith.json`, `alexscaves-general.toml`, `lmft.json`, `streamsreflowing.properties` | Login messages off |
| `config/via_romana.json` | `"visualworkbench:"` in `block_string_blacklist`. Without it, creating a world crashes with "Target block tags ... not empty" |

`config/alexscaves_biome_generation/*.json` has adjusted continentalness ranges: the five land cave biomes start at 0.05 (defaults 0.4 to 0.6), and `abyssal_chasm` is moved to -0.38 to -0.25 (default -0.95 to -0.65). This accounts for Tectonic's world height and deep oceans: with the default values practically no Alex's Caves biomes could spawn. Keep these values while Tectonic is installed. They are needed as well as `caves_bridge`.

## Resource packs

`config/resourcepackoverrides.json` enables 22 packs for new players, in the order of `default_packs`. The groups `base` (3) and `required` (15) can't be turned off. When a required pack is added, removed or its file is renamed, change `default_packs`, its group and the `resourcePacks` line in `options.txt`, which ships with the pack.

- **Optional packs** are only in `default_packs`: they start on, and players can turn them off. These are Enchantment Outlines and the three bushy leaves packs (`file/Better-Leaves-9.6.zip`, `mod/meadow:resourcepacks/betterleaves`, `vinery:bushy_leaves`).
- **Never set `fixed_position` to true.** Minecraft does not save fixed packs in `options.txt`. After a player changes any pack, the next start re-adds them mostly alphabetically, which puts Epic Fight Eyes below Fresh Animations and removes the eyes. Without it the order is saved, but players can reorder packs.
- `default_packs` is used only when `options.txt` has no pack selection yet, or after a failed reload.
- Order that matters: Epic Fight Eyes above Fresh Animations and its extensions; then Icons, Immersive Interfaces, Immersive Interfaces Modded and Immersive Interfaces Addon on top.

`resourcepacks/Epic Fight Eyes.zip` is our own pack. Keep it above Fresh Animations and Fresh Moves.

- Fresh Animations paints faces without eyes and adds the eyes as moving model parts. Epic Fight draws its own models for the mobs it patches, so their eyes went missing. The pack paints the eyes back onto those textures. Hoglin and zoglin are left out on purpose.
- The textures are **generated copies** of Fresh Animations' own. Rebuild them if an update changes those.
- It also holds the village map icon `road_tiers:item/villager_face`, used by `config/road_map_icons.json`. Without the pack, villages show a missing texture on the map.

## Server deployment

Copy the pack over, then run `bash serverify.sh` in the server folder (`--dry-run` to preview). It deletes the client-only mods by name prefix and refuses to run outside Linux.

- Add new client-only mods to its list.
- Never add SimplyTooltips: it is marked client-only, but Simply More needs it on the server.
- Road Tiers, Caves Bridge, Areas and Random Village Names stay on the server. Server and clients need matching `datapacks/` and `config/`.

## Known issues

- **Do not update the Kaleidoscope mods one at a time.** Cookery 1.7.0, End 1.1.4, Lib 1.4.0 and Compat 2.9.7-Patch.2 are held back as a set. End 1.1.5 loads after Cookery, and Cookery 1.8.0 then crashes on `kaleidoscope_end:dragon_egg_shell`. Compat 2.9.7 also crashes with Cookery 1.8.0; Compat 2.10.0 fixes that part. Wait for an End version newer than 1.1.5, then update all four together. An `fml.toml` dependency override does not help: it creates a dependency cycle.
- **Do not add ServerCore back while C2ME is installed.** ServerCore 1.5.19 with C2ME 0.4.0-alpha.0.124 loses block updates: doors open by half, and crops harvested by one player still show for others. C2ME records changes in loaded but inactive chunks; ServerCore skips those chunks and still clears its send list, so that chunk section stays stuck. C2ME contains a workaround (`notickvd.mixin.servercore`) but does not list it in `c2me-notickvd.mixins.json`, so it never loads. ServerCore has no setting for it. Removed on 2026-12-27, which the user confirmed fixed the server. The alternative is the Java argument `-Dcom.ishland.c2me.notickvd.disable=true`, tested only on a small server without players.
- Modrinth's "the updated filename belongs to another content item" comes from a leftover record of a file that used to be in the profile.
- Weather2 2.8.7 logs hundreds of `CoroUtilColor.getColors` errors, because CoroUtil 1.3.8 lacks that method. Client-side only; leaf particles are lost. Not fixed.
- Loot table errors at startup (mostly `dndecor`) and recipe errors for absent mods are harmless.
- Distant Horizons logs "Failed to create cached rough sampler" once per launch, because C2ME's density function compiler rejects its cache. The rough pass over new distant terrain is slower; nothing else is affected. Setting `useDensityFunctionCompiler` to `false` in `config/c2me.toml` should avoid it, but gives up C2ME's speed-up for normal chunks. Left alone on purpose.
- Celestisynth 1.3.9's `WintereisSpikesFeature` searches downwards for ground with no lower limit. Distant Horizons stops it at a million blocks and logs "Feature placement", which is harmless. In normal chunks bedrock should stop it. If the game hangs while generating cold biomes, suspect this first.
- RoadWeaver logs `计算待生成路径指纹失败` because a terrain formula cannot be encoded. Only the precomputed route of unbuilt roads is not saved, and it is worked out again when needed. Finished roads and the list of planned roads are saved. Left alone on purpose.

## Reading crashes

- "Failed to create player model" from Wavey Capes is usually fallout. Look earlier in `logs/latest.log` for the first mod that failed to load.
- A black main menu, or a crash straight after updates, has usually been one mod failing to load. Compare against git: `git status --short mods` shows what changed, and `git show HEAD:"mods/<jar>"` recovers an old jar.

## Rebuilding Road Tiers

1. Extract the jar. `source/` holds the Java files, flattened. Classes are in package `nhfix.roadtiers`, and the `*Mixin` classes in `nhfix.roadtiers.mixin`.
2. Compile with `javac --release 21 -proc:none`. The classpath needs the patched client jar `neoforge-21.1.268-client.jar` **first**, then the other NeoForge, FML, Mixin and Minecraft libraries from `ModrinthApp/meta/libraries`, then RoadWeaver (including jars nested inside it), Areas, Random Village Names and Cloth Config from `mods/`.
3. Replace the classes and `source/` in the extracted folder, raise the version in `META-INF/neoforge.mods.toml`, and repack with `jar --create`.
4. Test on a copy of the pack as a dedicated server before installing. Remove the old jar when adding the new one.


## Test setup (temporary files, may be gone)

These live under `%LOCALAPPDATA%\Temp\claude\s\`. A Windows cleanup can delete them, so check that they exist first.

| Path | What it is |
|---|---|
| `172488556004\scratchpad\tiers\` | Road Tiers build folder: `src/`, `out/` (jar contents), `cp2.txt` (compile classpath; add Areas, Random Village Names and Cloth Config) |
| `172488556004\scratchpad\tiers\t\` | Client checks: applies the mixins to the real RoadWeaver classes without starting the game. Main class `ht.Main`, classpath `cp4.txt` plus Cloth Config, needs `-Dstate=<172488556004 scratchpad>\state.json`. Run it from `tiers\` with the argument `t/dump`. 151 checks passed at 1.10.0. It does not cover `VillageSignMixin` |
| `646203325928\scratchpad\full\` | Dedicated server copy of the pack without client-only mods. Its `mods`, `config` and `datapacks` are copies: sync them before testing |
| `646203325928\scratchpad\sv\run.sh` | Starts that server on a **new world each time**, runs a survey and stops by itself. Output is `full\run.txt`; look for `Done (` and `SURVEY`. Create empty files `full\nameonly` and `full\colour` first for the short sign survey (about 3 to 5 minutes) |
| `180466342642\scratchpad\` | Build files for `Epic Fight Eyes.zip`: `pack/` is its contents, `js/build.js` generates the eye textures. Run `js/icon.js` after it, since `build.js` does not make the map icon |

- `full\mods\survey.jar` is a test-only mod. Never copy it into the pack.
- If the setup is gone, any dedicated NeoForge server with the pack's mods, after `serverify.sh`, does the same job. Partial mod sets have given wrong results for both loot and structure prediction.
- The test server is `java.exe`; the user's game is `javaw.exe`.
- A server test cannot catch problems in client-only mods. Only launching the game does.

## How things behave (hard to find out)

- **Name signs** appear only once a player has the structure's chunks loaded. A headless server never places any unless the test sends the chunk-watch event itself. The sign stands at the north-west corner of the structure's start chunk, two blocks north, which can be some distance from the building. None is placed within 15 blocks of another area sign.
- **Sign data** is in `<world>/data/randomvillagenames/<dimension>/`. A structure recorded there is never signed again, even if the sign is broken.
- **Map labels** are stored per world name in `config/roadweaver/mapdata/<world>/notes.json`, so two singleplayer worlds with the same name share them.
- **RoadWeaver's spawn cabin** never gets built, although it is a stop with roads. None of the 7 saved worlds had it on 2026-12-27. The user is fine with that.
- **Undiscovered stops** are hidden on the client only. If the server lacks Road Tiers, nothing is hidden.
- **Alex's Caves** replaces about 15% of suspicious sand and gravel finds with a cave tablet, on top of the archaeology tables.
- **Relics** rolls once per chest against a chance built into the mod (33%), so `relic_rarity` scales that roll instead of changing its config.
- **Dependency overrides** in `fml.toml`: `-mod` only relaxes the version requirement. It does not remove load ordering.
- **Epic Fight's `initialMode`** applies only when a player first joins a world, and each world stores its own copy of the setting. The 7 worlds that existed on 2026-12-27 need `/gamerule initialMode 0`, and players who already joined them must switch themselves.

## Not yet confirmed in the real game

Tested by script or config check only, so look here first if something seems off:

- The "Spawn" area sign and map label added in 1.9.1.
- The Road Tiers settings tab added in 1.9.0. The game starts and loads a world with 1.9.0, but nobody has reported seeing the tab.
- Food removal, trim effects, Improved Mobs changes, and the final artifact and relic rarity.
- Signs at `minecraft:mansion`, `structory:dense_forest_ruin` and the ten small stops added last.
- Epic Fight starting in vanilla mode, and copycats being off.
- The village map icon with eyes. The eyes on the mobs themselves are confirmed.
- `maxThreads = -1`: one clean launch so far. About 10 would be convincing.

## Leftovers

- `backups/2026-12-26_before-removing-kaleidoscope-end.zip` (about 240 MB, ignored by git) is an old world backup. The user may delete it.
- A small add-on to fix the Weather2 errors was offered and not answered.
