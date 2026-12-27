# AGENTS.md

Notes for agents working on this mod. README.md is an overview for players, CONTRIBUTING.md describes the behaviour in detail; this file holds what was learned by trying things out (verified with Luanti 5.18).

## Testing setup

- There is no separate server binary in current Luanti packages; use `luanti --server`.
- Engine source: <https://github.com/luanti-org/luanti> (check out the tag matching the installed version). The builtin Lua part (`builtin/game/register.lua`, `builtin/game/item.lua`) is also shipped with every installation.
- Mineclonia is the most useful test game: it uses stack sizes 64, 16 and 1. In Minetest Game most items already stack to 99.
- Do not test in your own Luanti user directory. Create worlds and user directories in a temporary directory (`$S` below) and symlink this mod into them.

## Engine facts that shaped the code

- Tool stacks are impossible. `ItemStack` forces `count = 1` for items of type `tool` whenever a stack is built from a string (`src/inventory.cpp`, constructor and `deSerialize`). The server can hold 2 tools in one slot (e.g. via `inv:add_item`), but the client shows no count, and after a world reload the saved `default:axe_steel 2` comes back as one axe: the second tool is lost. That is why `init.lua` skips `def.type == "tool"` and leaves stack size 1 untouched.
- Other stack-1 items are not safe to stack either: games assume one item per slot. Minetest Game's bucket `on_place` returns `ItemStack("bucket:bucket_empty")`, which replaces a whole stack of water buckets by one empty bucket. A setting for stack size 1 existed and was removed for these reasons; do not reintroduce it.
- Empty buckets are stackable (Mineclonia 16, Minetest Game 99); only filled buckets have stack size 1.
- Item counts are u16, so 65535 is the hard limit.
- `air` and `ignore` report `stack_max` 64; they are skipped on purpose together with `""` (hand) and `unknown`.
- Mineclonia registers about 100 items (enchanted tool/armor variants) in its own `register_on_mods_loaded` callbacks, after ours has run. Hence the `core.register_item` wrapper installed at the end of our callback. `core.override_item` calls `register_item_raw`, not `core.register_item`, so the wrapper does not recurse (the `busy` flag is only a safeguard).

## settingtypes.txt pitfalls

- The readable name must not contain parentheses. `name (Stack size (originally 2–31)) int ...` is rejected with `ERROR[Main]: Invalid line in .../settingtypes.txt` and the setting silently disappears from the menu. Check the log after every change.
- The settings menu shows the readable name on one line, clipped to the width of the input field (about 45 characters in a 1280×720 window). Longer names are cut off; keep them short and put details into the comment above.
- Keep the readable names in sync with the long description in `.cdb.json`.

## Headless server test

Create a world with `world.mt` (`gameid = mineclonia`, `backend = sqlite3`), symlink this folder to `world/worldmods/bigger_stacks`, and add a small test mod in `world/worldmods/` that `depends = bigger_stacks`. It logs what it wants to check in `register_on_mods_loaded` and in `core.after(0, ...)` and then calls `core.request_shutdown()`.

```bash
printf '%s\n' "port = 30123" "bigger_stacks_stack_max_32 = 70000" > "$S/test.conf"
rm -f "$S/log.txt"   # the log file is appended, not overwritten
timeout 120 luanti --server --world "$S/world" --config "$S/test.conf" --logfile "$S/log.txt"
grep -E 'bigger_stacks|mytest|ERROR' "$S/log.txt"
```

Settings for the mod go into the `--config` file. A histogram of `stack_max` over `core.registered_items` quickly shows whether all items were changed; compare the counts at `on_mods_loaded` and at runtime to catch late registrations.

To test removing the mod, run the server twice on the same world: in the first run the test mod fills node inventories (chests, furnace) with stacks of 99 and stores a phase marker in mod storage, then remove the `bigger_stacks` symlink and let the second run check and use the inventories. Node timers (hoppers, furnaces) and ABMs only run in active blocks; without players, `core.forceload_block` the positions and start the timers with `core.get_node_timer(pos):start(...)` after placing nodes by `set_node`. Count the items of each kind over all inventories before and after to detect losses. Engine behaviour behind the results: loading does not shrink stacks bigger than `stack_max`, and `ItemStack:add_item` puts a whole stack into an empty slot without splitting it (`ItemStack::addItem` in `src/inventory.cpp`). Mineclonia's comparators clamp their output to 15 (`math.min(15, ...)`), so oversized stacks cannot produce invalid signal strengths.

To test persistence, use a client run (below). Without `player_backend` in `world.mt`, players are stored as text files, so the saved inventory is readable in `world/players/<name>`. Start the world a second time and log the inventory on join.

## In-game screenshots (inventory)

Run a real client in a virtual X display (needs `Xvfb` and ImageMagick):

```bash
Xvfb :78 -screen 0 2560x1440x24 & XP=$!
DISPLAY=:78 luanti --go --world "$S/world" --name Player --config "$S/client.conf" --logfile "$S/log.txt" & LP=$!
# wait until the test mod logs its marker, then a few seconds more for rendering
DISPLAY=:78 import -window root "$S/inventory.png"
kill $LP; sleep 2; kill $XP
cwebp -q 90 -m 6 -sharp_yuv -metadata none "$S/inventory.png" -o screenshots/inventory-mineclonia.webp
```

- The screenshots are stored as WebP (ContentDB accepts PNG, JPEG and WebP). With the 3D scene, lossy WebP is much smaller than lossless; for the settings window with its flat areas, lossless is smaller.
- ContentDB refuses screenshots smaller than 920×517 and recommends at least 1280×720. The whole window at 2560×1440 with doubled GUI size is sharp and has a good format (16:9).
- `client.conf`: `screen_w = 2560`, `screen_h = 1440`, `gui_scaling = 2`, `hud_scaling = 2`, `enable_sound = false`, `language = en` (otherwise the UI follows the system locale), a free `port`.
- The test mod waits until the player is out of Mineclonia's limbo (`mcl_biome_dispatch.in_limbo(player)`) plus some seconds for loading the terrain, fills the inventory, sets `core.set_timeofday(0.5)`, hides the chat lines (`hud_set_flags({chat = false})`), and after `core.after(2, ...)` shows the game's own inventory with `core.show_formspec(name, "", player:get_inventory_formspec())`, then logs a marker. The script waits for that marker in the log.
- Mineclonia item names differ from the obvious ones: planks are `mcl_trees:wood_oak` (alias `mcl_core:wood`), there is no `mcl_core:torch`. Check `ItemStack(s):is_known()`.
- Two clients that run a world cannot start at the same time (`Failed to bind socket`), the main menu can run next to one.

## Main menu screenshot (settings)

```bash
mkdir -p "$S/user/mods" && ln -s "$PWD" "$S/user/mods/bigger_stacks"
printf 'language = en\nscreen_w = 2560\nscreen_h = 1440\ngui_scaling = 2\nenable_sound = false\nmenu_clouds = false\n' > "$S/user/minetest.conf"
(DISPLAY=:79 LUANTI_USER_PATH="$S/user" luanti --config "$S/user/minetest.conf" --logfile "$S/log.txt" & echo $! > "$S/luanti.pid")
```

- `LUANTI_USER_PATH` gives Luanti a fresh user directory, so no existing config or mod list is touched.
- Navigate with `xdotool` and check each step with a screenshot. At 2560×1440 with `gui_scaling = 2`: settings gear at (2275, 183); the category list is at x ≈ 740, "Bigger Stacks" after scrolling down at (740, 1190). The mouse wheel (`click 5`) scrolls the category list only after a `mousemove` over it; clicking the scrollbar arrow or dragging the thumb did not work. "Bigger Stacks" is the last entry under "Content: Mods".
- The menu remembers the last selected category, so a repeated click sequence can land elsewhere. Restart Luanti for a clean state.
- Crop to the settings window: `convert in.png -trim +repage "$S/settings.png"`, then `cwebp -lossless -z 9 -metadata none "$S/settings.png" -o screenshots/settings.webp`.
- Do not start background processes with `setsid`: it can fork, so `$!` is not the Luanti PID and an old instance keeps running on the same display. Use a subshell as above and stop the processes by PID.

## ContentDB

- `.cdb.json` sets the package page. Valid values come from the schema `https://content.luanti.org/api/cdb_schema/` and the tag list `https://content.luanti.org/api/tags/`. Write it with a JSON library, because `long_description` is Markdown inside a JSON string.
- The long description is written for ContentDB readers and deliberately differs from README.md (ContentDB's own guidance: no title heading, no license, no repo links; images are not shown in the Luanti client).
- `mod.conf` `description` and `.cdb.json` `short_description` are the same text.
- Screenshots in `screenshots/` must be uploaded on ContentDB by hand; they are excluded from releases via `.gitattributes`. Check the release contents with `git archive HEAD | tar t` (needs at least one commit).

## Conventions

- Code, comments, docs and setting texts in English.
- Markdown: one line per paragraph or list item, no hard wraps.
- Mod folder name equals the `name` in `mod.conf` (lowercase).
- User-facing changes go into `CHANGELOG.md` under `## Unreleased`, briefly and from the player's view (details belong in CONTRIBUTING.md, background in this file). README.md stays short and non-technical: an overview for players. For a release, rename the heading to the version and date (`## 1.0.0 – 2027-01-15`) and tag the commit `v1.0.0`. Pushing the tag starts `.github/workflows/release.yml`, which creates a GitHub release with that changelog section and publishes the version on ContentDB (repository secret `CONTENTDB_TOKEN`). The workflow is the same file in all of the author's mods.
- `author` in `mod.conf` is the ContentDB username, `ChristofKaufmann`.
