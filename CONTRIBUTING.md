# Contributing to Bigger Stacks

This file describes how the mod behaves in detail. Players find an overview in [README.md](README.md). Background on why the code is the way it is, and how to test it, is in [AGENTS.md](AGENTS.md).

Bug reports and pull requests are welcome. Please add user-facing changes to [CHANGELOG.md](CHANGELOG.md) under `Unreleased`.

## Behaviour in detail

- Unstackable items (stack size 1) such as tools, armor and filled buckets stay unstackable on purpose. The engine does not support stacks of tools: it resets every tool stack to one item when it loads an inventory, so the extra tools would be lost. And games often assume that other unstackable items exist only once per slot. For example, emptying a stack of water buckets in Minetest Game would turn the whole stack into a single empty bucket.
- Items that a game registers late (e.g. enchanted tools in Mineclonia) are adjusted too.
- Chests, hoppers, furnaces and other containers use the new stack sizes; in Mineclonia, a hopper fills a chest slot up to 99 and a furnace keeps smelting past 64.
- Mineclonia's redstone comparators measure how full a container is relative to the stack size. With bigger stacks, the same number of items gives a weaker signal (a chest full of 64-item stacks no longer gives the full signal), so redstone contraptions that depend on exact signal strengths may behave differently.
- Mineclonia's villagers raise their prices with demand up to the stack size of the item, so prices can now go up to 99 instead of 64.

## Translations

The files `locale/bigger_stacks.<language>.tr` translate the mod's description (`mod.conf`). Luanti 5.9 and later shows the translated description in the content list of the main menu, and ContentDB on the package page. The names and explanations of settings (`settingtypes.txt`) cannot be translated, because Luanti looks them up only in its own translations.

The left side of each line must match the English text exactly. When `description` in `mod.conf` changes, change it in every file as well. Keep translated descriptions within 200 characters; ContentDB cuts off the rest.

Corrections and further languages are very welcome: the translations other than German have not been checked by native speakers.

## Removing the mod

Removing the mod later loses no items. Stacks that are bigger than the original stack size stay as they are when the world is loaded, and can still be moved as a whole. New items are not added to them; they go to another slot. Hoppers take items from them one by one and fill other slots only up to the original size. A furnace whose output slot holds more than the original stack size stops smelting until the slot is emptied, as with a full slot. Tested with Mineclonia.
