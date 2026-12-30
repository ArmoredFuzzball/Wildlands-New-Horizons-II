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

Caves Bridge has its Java source inside the jar under `source/`. RoadWeaver: Uncharted has its own project (see Rebuilding RoadWeaver: Uncharted); its jars up to 2.3.4, and `backups/roadweaver_uncharted-2.3.5-with-source.jar`, still hold a copy.

### RoadWeaver: Uncharted, `mods/roadweaver_uncharted-2.3.5.jar`

Called "Road Tiers" before 2.2.0 (2026-12-28). Only the visible name changed: mod list, settings tab ("Uncharted"), log lines ("[Uncharted]") and jar name. The mod ID `road_tiers`, package `nhfix.roadtiers`, `.cache/road_tiers/` and the saved player data keep the old name on purpose, because renaming them would lose explored maps. Since 2.3.0 our config files are in `config/roadweaver_uncharted/`. They were `config/road_tiers.json` (2.2.1: `config/roadweaver_uncharted.json`) and `config/road_map_icons.json`; the mod moves old files by itself at startup, unless the new one is already there (`ConfigFiles`).

The icon is `roadweaver_uncharted.png` in the jar, drawn by `tools/icon/draw.js` in the project (Node). `logoFile` shows it in the game's mod list, `iconFile` in the Modrinth App, which also takes the display name from the jar.

Add-on for RoadWeaver (required), with optional hooks into Areas and Random Village Names. It has 14 mixins: 13 into RoadWeaver, 1 into Random Village Names, none into Minecraft.

- Paves roads between "major" stops, directly or through exactly one minor stop. Other roads are natural paths. Half of paved roads get lamps.
- Replaces RoadWeaver's structure prediction with Minecraft's own selection logic (`ExactPredictor`), so stops are not missed or misnamed.
- Draws map icons per structure. Since 2.3.4 the village icon `road_tiers:item/villager_face` is in the jar, and an icon whose texture is missing falls back to RoadWeaver's own instead of a purple-black checkerboard. RoadWeaver's own villager face has no eyes while Fresh Animations is on, so ours stays. Shows undiscovered stops as "Undiscovered Location" until a player has been within 64 blocks. This applies to operators too, unless they turn on "Operators See Whole Map" (`operators_see_all`, off by default). It is a per-client setting on the Uncharted tab of RoadWeaver's settings screen.
- Labels a map stop with its Areas name on first arrival.
- Adds the structure type and a colour to new name signs ("Marshgrove Village"), and supports signs above y 256.
- Puts a "Crossroads" sign where roads lead but the structure failed to generate.
- Buries a "Spawn" sign below the `roadweaver:spawn_cabin` stop, which is the world spawn. The name is its entry in `structure_types`.

**Personal map** (added in 2.0.0; 2.3.5 installed on 2026-12-28; server and clients should have the same version. `backups/` holds 1.10.0, 2.0.0, 2.1.0 and 2.1.1 as `road_tiers-*.jar`, and 2.2.0 to 2.3.5):

- Each player's map shows only the background within `map_reveal_distance` (192, by the user's choice; 128 before 2.3.5) blocks of chunks they have been in. A road is shown whole once any part of it is in there, with the stops at its ends. `map_stops_ahead` is how many undiscovered stops in a row are shown: 2, by the user's choice (it was 1 before 2.1.1). `personal_map: false` turns it all off. The keys go in `settings.json`; without them the defaults apply. Each client reads its own copy, so changing it on the server does nothing for players.
- `Explored` works out the area from the visited chunks the server already stores per player, `PersonalMap` filters the roads and stops and draws the background. This also applies in singleplayer. Coordinate searches no longer bring up stops that are off the map.
- 2.1.0 adds the three map settings to the Uncharted tab, applied without a restart and saved to that player's own file. Any player can change them there, so anyone can turn their own limit off. Every setting was tested in a real client on a small server.
- Personal Map off shows all of the map, but unvisited stops stay question marks. "Operators See Whole Map" also names those stops, and only works for operators.
- `operators_see_all` also lifts this limit. Its switch was called "Operators See All Stops" before 2.0.0.
- It only hides things on the client: the server still sends full images of any area the player has partly explored, and all roads in view. Because only roads in view are sent, `Explored` remembers how many steps ahead each stop is.
- Copies move to `.cache/road_tiers/explored/`. The first start deletes `.cache/road_tiers/map/`, 1.10.0's copies. The server's own images are never touched.
- Finished roads carry no stop names, so they are matched to a connection by their ends (within 160 blocks), or since 2.3.3 through the road they join if RoadWeaver cut them off there.
- Tested with a small server, two players at once, returning players, and 1.10.0 mixed with 2.0.0 both ways (an old client still sees everything). The user reported on 2026-12-28 that 2.1.1 seems to work in the pack. Not tested: planned but unbuilt roads in a real world (script check only).

**Map background on servers** (added in 1.10.0; the server and clients need the same jar):

- It shows the map background on dedicated servers. RoadWeaver saves it as PNG images in `<world>/data/roadweaver/map/` and its map only reads them from disk, so on a server the background is empty. No config fixes that.
- `MapTileSync` (server) sends the images in view, about 320 KB per second per player, only to players who may open the map. `RemoteTiles` (client) keeps copies in `.cache/road_tiers/explored/` and checks them every 10 seconds while the map is open. `MapBackgroundMixin` draws them.
- Areas RoadWeaver has not sampled stay empty, and "Sample Current View" still works only in singleplayer.
- Tested with a separate small server and client: images identical, changed and deleted images followed, access refused without permission, and 1.9.1 and 1.10.0 can connect to each other. The user confirmed it on the real server with the full pack. Singleplayer not tested with 1.10.0.

Config: `config/roadweaver_uncharted/settings.json` (rules, `structure_types`, `type_colors`; the `_help` key explains each) and `config/roadweaver_uncharted/map_icons.json` (first matching pattern wins). Restart after editing.

**RoadWeaver and Random Village Names updates can break it**, since it patches their internals. Test before updating either (currently 2.3.2 and 6.0).

### `mods/caves_bridge-1.0.0.jar`

Lets Alex's Caves biomes generate when Lithostitched biome injectors (such as Hybrid Aquatic) wrap the overworld. Without it no Alex's Caves biome appears. It cannot be a datapack.

### `mods/create_train_whistles-1.1.0.jar`

"Create: Train Whistles", our Create add-on, installed on 2026-12-29. Server and clients both need it. Its source is a Gradle project in `C:\Users\Armor\Documents\Development\Minecraft\Create-Train-Whistles` (not a git repository yet); its README covers how it works, testing (`gradlew e2e`) and adding more whistles.

- Adds the Dual Steam Whistle (`create_train_whistles:dual_whistle`): sounds two notes on a redstone signal, without a tank or boiler by the user's choice, and is the horn of a train it stands on.
- Since 1.0.8 it is heard 128 blocks away, by the user's choice (Create's own whistle: 64), as long as the train is loaded for the player. An empty hand tunes it a semitone down, sneaking a semitone up; the wrench changes the octave. A train keeps the tuning its whistle had when it was assembled.
- Since 1.1.0 it also has the Locomotive Dashboard (`create_train_whistles:locomotive_dashboard`): a panel with gauges and levers, shaped and placed like Create's copycat panel. Only for looks, by the user's choice.
- Three mixins patch Create's train sounds, so **a Create update can break it**. Test before updating (currently 6.0.10). The project reads Create's jar from this `mods/` folder; change `create_jar` in its `gradle.properties` when that file is renamed.
- Tested in a small client with a real train, also with Steam 'n' Rails, Create: Connected and Threaded Trains, and on a small dedicated server. The user tried 1.0.0 in the pack on 2026-12-29 and was happy with it. 1.0.1 and 1.0.2 only change colours: a shroud like Steam 'n' Rails' black locometal and brass whistles. 1.0.3 lines up the two whistles. 1.0.4 adds steam while it sounds as a train horn (Create makes none for its own whistle there). 1.0.5 starts that steam at the whistle instead of ahead of it on a moving train; tested only at about 4 blocks per second. 1.0.6 makes that steam non-solid, because Async Particles lets moving trains push solid particles blocks ahead; include that mod when testing particles on trains. The user confirmed on 2026-12-29 that the steam now trails correctly. 1.0.7 starts it a quarter block higher on trains, to clear the roof. Weather2's wind blows the steam sideways, also from a standing train; the user is fine with that. 1.0.9 plays the train horn on redstone too, by the user's choice, instead of Create's organ-like boiler whistle. 1.0.8 (range and tuning), 1.0.9 and 1.1.0 (dashboard) are tested in the small client only. 1.0.0 to 1.0.9 are in `backups/`.

### `mods/create_moving_fluid_hatch-1.0.0.jar`

"Create: Moving Fluid Hatch", our add-on, installed on 2026-12-29. Server and clients both need it. It makes the Fluid Hatch of Create: Dragons Plus work on contraptions and trains, also while they move. Its source is a Gradle project in `C:\Users\Armor\Documents\Development\Minecraft\Create-Moving-Fluid-Hatch` (not a git repository yet); its README covers how it works and testing (`gradlew e2e`).

- It registers the hatch with Create's own registry for clicks on moving blocks and calls the hatch's own methods. No mixins, and Dragons Plus's jar is unchanged.
- Trains assembled before it was installed must be taken apart and assembled again once.
- **An update of Create or Dragons Plus can break it.** Test before updating (currently 6.0.10 and 1.11.10), and change the jar names in its `gradle.properties` when those files are renamed. Drop it if Dragons Plus adds this itself.
- Tested in a small client on a bearing, a standing and a moving train, also with Steam 'n' Rails, Create: Connected and Threaded Trains, and on a small dedicated server. The user confirmed on 2026-12-29 that it fills buckets on a train in the full pack. Not tested: sneaking.

### `mods/create_moving_paintings-1.0.0.jar`

"Create: Moving Paintings", our add-on, installed on 2026-12-29. Server and clients both need it. Graffiti and paintings from Immersive Paintings stay on Create's trains and contraptions instead of falling off when they are assembled, and are back on the wall when they are taken apart. Its source is a Gradle project in `C:\Users\Armor\Documents\Development\Minecraft\Create-Moving-Paintings` (not a git repository yet); its README covers how it works and testing (`gradlew e2e`).

- A painting goes along if the one block it was placed on is part of the contraption. It can't be clicked or broken while riding. Vanilla paintings and item frames are not included.
- Before removing the mod, take trains with paintings apart, or those paintings are lost.
- Two mixins into Create, and it draws with Immersive Paintings' own renderer, so **an update of either can break it**. Test before updating (currently 6.0.10 and 0.8.3), and change the jar names in its `gradle.properties` when those files are renamed.
- Tested in a small client on two bearings, a standing and a moving train, also with Steam 'n' Rails, Create: Connected, the main graphics mods and the pack's shaders. A small dedicated server starts with it. Not tested: the full pack, and a player on a server.

### `mods/create_moving_doors-1.1.0.jar`

"Create: Moving Doors and Shutters", our add-on, installed on 2026-12-30. Server and clients both need it. The sliding doors of Let's Do Hearth and Timber (barn, hayloft, stable) and the Let's Do shutters (Furniture, Meadow) work on Create's trains and contraptions, also while they move. Its source is a Gradle project in `C:\Users\Armor\Documents\Development\Minecraft\Create-Moving-Doors` (not a git repository yet); its README covers how it works and testing (`gradlew e2e`).

- A click opens the whole shutter column, by the user's choice; sneaking moves only one. It replaced the datapack `moving_shutters`, which opened them one at a time. Another Furniture's shutters have their own Create support and are left alone.
- Since 1.1.0 sliding doors and normal hinged doors can also stand on a narrow block that reaches the top of its space along the door: copycat half panels, layers and panels, and Steam 'n' Rails headstocks (not upside-down ones). Placed from outside, the door turns to sit flush above it. This part also patches Minecraft's own door class. 1.0.0 is in `backups/`.
- Without it, a sliding door falls apart and drops as an item when a train is assembled. Doors can't be reinforced or recoloured while riding.
- Trains with sliding doors that were assembled before it was installed must be taken apart and assembled again once.
- Mixins into Create, the three sliding doors and Minecraft's door, so **an update of Create, Hearth and Timber or Foundation can break it**. Test before updating (currently 6.0.10, 1.0.7 and 1.1.5), and change the jar names in its `gradle.properties` when those files are renamed.
- Tested in a small client on a bearing, a standing and a moving train, also with Steam 'n' Rails, Create: Connected, Threaded Trains, Moving Paintings, Sodium and Iris. A small dedicated server starts with it. Not tested: the full pack, and a player on a server.

### `mods/despawn-simulation-distance-1.2.0+neoforge.1.21.1.jar`

"Despawn Simulation Distance (NeoForge port)", our port of the Fabric mod by DarkCows (CC0; the original calls a method that 1.21.1 does not have), installed on 2026-12-29. Only the server needs it, or the client in singleplayer. With a simulation distance below 8, mobs freeze before they reach the 128 blocks at which they despawn, and keep filling the mob cap. This despawns them once they are horizontally farther from the nearest player than the simulation distance (times 16 blocks). At 8 or more it changes nothing. Its source is a Gradle project in `C:\Users\Armor\Documents\Development\Minecraft\Despawn-Simulation-Distance` (not a git repository yet); its README covers how it works and testing.

- One mixin into Minecraft's own despawn check, no config. The game's own discard still runs, so Amendments drops picked up items, and still keeps such mobs for 10 minutes first.
- **Limit with C2ME:** it runs no despawn checks in chunks outside the simulation distance. Mobs left behind by walking or sprinting away despawn; mobs left behind by a teleport can stay frozen and count toward the mob cap.
- Let Me Despawn does not replace it: that mod decides which mobs may despawn, not how far away.
- Tested on a small server with a simulated player, also with Let Me Despawn, Amendments, Naturalist, Lithium and C2ME. Not tested: the full pack, and a real player.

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
- Sparse Structures (`spreadFactor: 2.5`, no separate mansion entry) multiplies structure spacing on top of any datapack value. The number of structures falls with its square: 2.5 gives about 36% fewer than the earlier 2, by the user's choice on 2026-12-27. Spacings are rounded down to whole chunks. Changing it moves every structure not generated yet, so in existing worlds roads already planned can lead to nothing (Uncharted names those "Crossroads").

## Loot rarity: read before tuning

**RAR-Compat makes Artifacts ignore its own config.** Everything in `config/artifacts/` is inert, whatever it says. Artifacts also join the Relics loot pool. Change artifact rarity in `datapacks/artifact_rarity`.

Last full-pack measurement, per 1,000 new chunks: about 2.7 relics, 2.8 artifacts, 1.8 mimics, 9 campsites and 9 iron ingots. Tests that leave out RAR-Compat give wrong numbers.

## Roads, names and areas

A structure can be in up to four places. Keep them in step when adding or removing one:

1. `config/roadweaver/roadweaver.json`, `structureWhitelist` (124 entries): is it a road stop? The blacklist wins over the whitelist. `#minecraft:village` covers Towns and Towers and Trek villages.
2. `datapacks/structure_names/data/randomvillagenames/tags/worldgen/structure/named_villages.json`: does it get a sign?
3. `config/roadweaver_uncharted/settings.json`: is it major, what type word and colour does it get?
4. `config/roadweaver_uncharted/map_icons.json`: which icon?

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
| `config/create-server.toml` | `trainTopSpeed` and `trainTurningTopSpeed` = 5 (defaults 28 and 14): unfuelled trains are slow, by the user's choice on 2026-12-29. Hand-driven ones do about 3.75, because of `manualTrainSpeedModifier`. Fuelled trains keep the defaults |
| `config/create_connected-common.toml` | `copycats = false` under `[feature_categories]`, which overrides the individual copycat toggles |
| `config/resourcepackoverrides.json` | Makes most resource packs required and sets their starting order (see Resource packs) |
| `config/BBEConfig.json` | `optimize.sign` = `false`. Better Block Entities bakes signs into the terrain while Amendments draws its own swinging hanging signs, so with it on a static copy stays behind the moving one |
| `config/supplementaries-common.toml` | Cages and jars accept all mobs, including babies |
| `config/improvedmobs/` | No stealing, no difficulty scaling or its display, endermen and zombified piglins stay neutral |
| `config/item_obliterator.json5` | Removes the watering can and the infinite foods |
| `config/fallingtree.json` | `maxSize = 275` logs (was 100), by the user's choice on 2026-12-28, and `maxScanSize = 1000` (was 500), also by the user's choice. Larger trees are not felled |
| `config/trimseffects-config2.json` | One trimmed armour piece gives its effect: diamond level 1, netherite level 2, other materials nothing. Effects are ordered by trim rarity, strongest on the rarest (silence: resistance, down to eye: glowing). Saturation is left out on purpose: too strong |
| `config/morerelics-common.toml` | Loot chances at a quarter of default |
| `terralith.json`, `alexscaves-general.toml`, `lmft.json`, `streamsreflowing.properties` | Login messages off |
| `config/via_romana.json` | `"visualworkbench:"` in `block_string_blacklist`. Without it, creating a world crashes with "Target block tags ... not empty" |

`config/alexscaves_biome_generation/*.json` has adjusted continentalness ranges: the five land cave biomes start at 0.05 (defaults 0.4 to 0.6), and `abyssal_chasm` is moved to -0.38 to -0.25 (default -0.95 to -0.65). This accounts for Tectonic's world height and deep oceans: with the default values practically no Alex's Caves biomes could spawn. Keep these values while Tectonic is installed. They are needed as well as `caves_bridge`.

## Resource packs

`config/resourcepackoverrides.json` enables 21 packs for new players, in the order of `default_packs`. The groups `base` (3) and `required` (11) can't be turned off. When a required pack is added, removed or its file is renamed, change `default_packs`, its group and the `resourcePacks` line in `options.txt`, which ships with the pack.

- **Optional packs** are only in `default_packs`: they start on, and players can turn them off. These are Enchantment Outlines, the three bushy leaves packs (`file/Better-Leaves-9.6.zip`, `mod/meadow:resourcepacks/betterleaves`, `vinery:bushy_leaves`), and since 2026-12-28 the three Immersive Interfaces packs (main, Modded, Addon), which belong together.
- **Never set `fixed_position` to true.** Minecraft does not save fixed packs in `options.txt`. After a player changes any pack, the next start re-adds them mostly alphabetically, which breaks the order below. Without it the order is saved, but players can reorder packs.
- `default_packs` is used only when `options.txt` has no pack selection yet, or after a failed reload.
- Order that matters: Icons, Immersive Interfaces, Immersive Interfaces Modded and Immersive Interfaces Addon on top, in that order.

`Epic Fight Eyes.zip` is our own pack, removed on 2026-12-28 while Epic Fight is off, by the user's choice. Get it back with `git show 6d5e904:"resourcepacks/Epic Fight Eyes.zip"` if Epic Fight returns, add it to `default_packs`, the `required` group and `options.txt`, and keep it above Fresh Animations and Fresh Moves.

- Fresh Animations paints faces without eyes and adds the eyes as moving model parts. Epic Fight draws its own models for the mobs it patches, so their eyes went missing. The pack paints the eyes back onto those textures. Hoglin and zoglin are left out on purpose.
- The textures are **generated copies** of Fresh Animations' own. Rebuild them if an update changes those.
- It also holds a copy of the village map icon, which is not needed since Uncharted 2.3.4 has it in the jar. The pack can be disabled together with Epic Fight.

## Server deployment

Copy the pack over, then run `bash serverify.sh` in the server folder (`--dry-run` to preview). It deletes the client-only mods by name prefix and refuses to run outside Linux.

- Add new client-only mods to its list.
- Never add SimplyTooltips: it is marked client-only, but Simply More needs it on the server.
- RoadWeaver: Uncharted, Caves Bridge, Create: Train Whistles, Create: Moving Fluid Hatch, Create: Moving Paintings, Create: Moving Doors and Shutters, Areas and Random Village Names stay on the server. Server and clients need matching `datapacks/` and `config/`.

## Known issues

- **Do not update the Kaleidoscope mods one at a time.** Since 2026-12-28 the set is Cookery 1.8.0, End 1.1.4, Compat 2.10.0 (beta) and the original Lib 1.4.2. Lib 1.4.1 loaded after Cookery while End 1.1.4 needs Lib first and loads before Cookery, a dependency cycle that stopped the game from starting. Lib 1.4.2 dropped that ordering, so our modified copy of 1.4.1 (`-loadorder.jar`) is gone. The user's client started and opened a world with this set on 2026-12-28; cooking and the dedicated server are not tested with 1.4.2. Compat 2.9.7 and Lib 1.4.0 crash with Cookery 1.8.0. End 1.1.5 loads after Cookery, which then crashes on `kaleidoscope_end:dragon_egg_shell`; it is no longer on Modrinth. To go back: Cookery 1.7.0, Lib 1.4.0 and Compat 2.9.7-Patch.2 are in `backups/`.
- **Accessories is our own copy** since 2026-12-28: `accessories-neoforge-1.1.0-beta.54+1.21.1-sodiumfix.jar`. Its only change: in the class `MPOATVConstructingVertexConsumerMixin_SodiumImpl`, the method `push` is renamed to `sodium$push`, as Sodium 0.8 calls it. With the original, drawing a Sophisticated Backpack in the accessories menu fails (`AbstractMethodError ... sodium$push`) and the inventory slots disappear. Beta.54 was the newest version. When a newer Accessories supports Sodium 0.8, use that and drop our copy. The original is in `backups/`. Only clients need the fix. The user confirmed on 2026-12-28 that it works.
- **Do not add ServerCore back while C2ME is installed.** ServerCore 1.5.19 with C2ME 0.4.0-alpha.0.124 loses block updates: doors open by half, and crops harvested by one player still show for others. C2ME records changes in loaded but inactive chunks; ServerCore skips those chunks and still clears its send list, so that chunk section stays stuck. C2ME contains a workaround (`notickvd.mixin.servercore`) but does not list it in `c2me-notickvd.mixins.json`, so it never loads. ServerCore has no setting for it. Removed on 2026-12-27, which the user confirmed fixed the server. The alternative is the Java argument `-Dcom.ishland.c2me.notickvd.disable=true`, tested only on a small server without players.
- **Do not update Sounds to 3.0.0.** It crashed the client while loading on 2026-12-30 (`ConfigClassHandler.instance() because "this.handler" is null`). Its new profile resource pack needs the mod's settings, which load later than Moonlight and Supplementaries read all packs. 2.8.0 and MRU 1.0.48 were put back that day. 3.0.0 was the newest version then; try a later one only if its changelog mentions a fix, and check that the game reaches the main menu.
- Modrinth's "the updated filename belongs to another content item" comes from a leftover record of a file that used to be in the profile.
- Weather2 2.8.7 logs hundreds of `CoroUtilColor.getColors` errors, because CoroUtil 1.3.8 lacks that method. Client-side only; leaf particles are lost. Not fixed.
- Loot table errors at startup (mostly `dndecor`) and recipe errors for absent mods are harmless.
- Distant Horizons logs "Failed to create cached rough sampler" once per launch, because C2ME's density function compiler rejects its cache. The rough pass over new distant terrain is slower; nothing else is affected. Setting `useDensityFunctionCompiler` to `false` in `config/c2me.toml` should avoid it, but gives up C2ME's speed-up for normal chunks. Left alone on purpose.
- Celestisynth 1.3.9's `WintereisSpikesFeature` searches downwards for ground with no lower limit. Distant Horizons stops it at a million blocks and logs "Feature placement", which is harmless. In normal chunks bedrock should stop it. If the game hangs while generating cold biomes, suspect this first.
- RoadWeaver logs `计算待生成路径指纹失败` because a terrain formula cannot be encoded. Only the precomputed route of unbuilt roads is not saved, and it is worked out again when needed. Finished roads and the list of planned roads are saved. Left alone on purpose.

## Reading crashes

- "Failed to create player model" from Wavey Capes is usually fallout. Look earlier in `logs/latest.log` for the first mod that failed to load.
- A black main menu, or a crash straight after updates, has usually been one mod failing to load. Compare against git: `git status --short mods` shows what changed, and `git show HEAD:"mods/<jar>"` recovers an old jar.

## Rebuilding RoadWeaver: Uncharted

The source is a Gradle project in `C:\Users\Armor\Documents\Development\Minecraft\RoadWeaver-Uncharted` since 2026-12-28 (own git repository, not part of this one). Change the mod there, not in the old build folders or the `source/` copy inside older jars. Its README explains the layout.

1. Raise `mod_version` in `gradle.properties`, and update the description in `neoforge.mods.toml` if features changed.
2. `./gradlew build` makes `build/libs/roadweaver_uncharted-<version>.jar` and runs the 242 checks; a failed check fails the build. 2.3.3 matches and draws roads that RoadWeaver cut off where they join another road. That fix is only in the client part.
3. Run `./gradlew e2e`: it tests with a real server and hidden clients (game closed, 7 GB of memory free). The project's `CLAUDE.md` lists what it covers. Then install: Remove the old jar when adding the new one, and keep a copy in `backups/`.

## Test setup (temporary files, may be gone)

These live under `%LOCALAPPDATA%\Temp\claude\s\`. A Windows cleanup can delete them, so check that they exist first.

| Path | What it is |
|---|---|
| `172488556004\scratchpad\tiers\` | Old build folder (1.10.0): `src/`, `out/` (jar contents), `cp2.txt` (compile classpath; add Areas, Random Village Names and Cloth Config) |
| `172488556004\scratchpad\tiers\t\` | Client checks: applies the mixins to the real RoadWeaver classes without starting the game. Main class `ht.Main`, classpath `cp4.txt` plus Cloth Config, needs `-Dstate=<172488556004 scratchpad>\state.json`. Run it from `tiers\` with the argument `t/dump`. 151 checks passed at 1.10.0. It does not cover `VillageSignMixin` |
| `494356835364\scratchpad\build\` | Old Uncharted build folder, replaced by the Gradle project. It was newer than `tiers\`: `src/`, `final9/out/` (jar contents; `final2/` to `final8/` are older versions), `cpfull.txt` (complete compile classpath), `t/` (client checks, 221 passed; use `final9/out` in place of `out` in the classpath) |
| `494356835364\scratchpad\e2e\` | Replaced by `gradlew e2e` in the Uncharted project. Small server plus real clients. `node run5.js` (new players), `run4.js` (returning players), `mixA.js` and `mixB.js` (1.10.0 mixed with 2.0.0), `run8.js` (1, 2 and 3 stops ahead, compared with a separate count), `run15.js` (the settings tab, and a picture of the mod list). About a minute each |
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
- **Undiscovered stops** are hidden on the client only. If the server lacks Uncharted, nothing is hidden.
- **Alex's Caves** replaces about 15% of suspicious sand and gravel finds with a cave tablet, on top of the archaeology tables.
- **Relics** rolls once per chest against a chance built into the mod (33%), so `relic_rarity` scales that roll instead of changing its config.
- **Dependency overrides** in `fml.toml`: `-mod` only relaxes the version requirement. It does not remove load ordering.
- **Epic Fight's `initialMode`** applies only when a player first joins a world, and each world stores its own copy of the setting. The 7 worlds that existed on 2026-12-27 need `/gamerule initialMode 0`, and players who already joined them must switch themselves.

## Not yet confirmed in the real game

Tested by script or config check only, so look here first if something seems off:

- The "Spawn" area sign and map label added in 1.9.1.
- Food removal, trim effects, Improved Mobs changes, and the final artifact and relic rarity.
- Signs at `minecraft:mansion`, `structory:dense_forest_ruin` and the ten small stops added last.
- Epic Fight starting in vanilla mode, and copycats being off.
- The village map icon with eyes. The eyes on the mobs themselves are confirmed.
- `maxThreads = -1`: one clean launch so far. About 10 would be convincing.

## Leftovers

- `backups/2026-12-26_before-removing-kaleidoscope-end.zip` (about 240 MB, ignored by git) is an old world backup. The user may delete it.
- A small add-on to fix the Weather2 errors was offered and not answered.
