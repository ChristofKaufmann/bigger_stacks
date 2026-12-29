# Bigger Stacks

[![ContentDB](https://content.luanti.org/packages/ChristofKaufmann/bigger_stacks/shields/title/)](https://content.luanti.org/packages/ChristofKaufmann/bigger_stacks/) [![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE) [![Luanti 5.0+](https://img.shields.io/badge/Luanti-5.0%2B-informational)](https://www.luanti.org/) [![Games: any](https://img.shields.io/badge/games-any-green)](https://content.luanti.org/packages/?type=game)

A Luanti mod that changes how many items fit on one inventory slot, e.g. 99 instead of 64.

Stackable items are sorted into two groups by their original stack size, and each group gets its own configurable new stack size:

| Original stack size | Setting | Default | Typical items |
| --- | --- | --- | --- |
| 2–31 | `bigger_stacks_stack_max_2_31` | 99 | e.g. snowballs, eggs, signs (16 in some games) |
| 32 and more | `bigger_stacks_stack_max_32` | 99 | most blocks and items (64 or 99) |

Any positive integer is accepted, up to the engine limit of 65535 items per stack. Larger values are clamped to 65535.

The mod does not depend on a specific game. It has been tested with Mineclonia and Minetest Game on Luanti 5.18.

## Installation

In the main menu of Luanti, open *Content → Browse online content*, search for "Bigger Stacks" and install it. Then enable the mod for your world.

Alternatively, copy or clone this folder into the `mods` folder of your Luanti user directory.

## Configuration

Open *Settings → Content: Mods → Bigger Stacks* in the main menu, or add the settings to `minetest.conf`:

```ini
bigger_stacks_stack_max_2_31 = 99
bigger_stacks_stack_max_32 = 99
```

The settings are read when the world starts, so restart the world after changing them.

## Removing the mod

Removing the mod later loses no items. Bigger stacks stay as they are.

## More

- [CHANGELOG.md](CHANGELOG.md): changes between versions.
- [CONTRIBUTING.md](CONTRIBUTING.md): how the mod behaves in detail, e.g. with unstackable items, containers and redstone.

## License

MIT, see [LICENSE](LICENSE).
