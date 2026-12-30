# AutoLoot

Takes every item from a corpse when the loot window opens. Holding the auto-loot modifier (Shift by default) loots by hand. Items on a per-character loot filter are left on the corpse.

## Empty corpses

If a corpse has nothing to take, the loot window closes on its own instead of staying open. This also applies when the auto-loot modifier is held. A corpse where every item is on the loot filter is different: the window stays open so you can still see the items left on it.

## Loot filter

Filtered items are saved per character in `Pudge_QoLChar`, keyed by item ID, with the item's name as the value.

Commands:

- `/pqolfilter add <item link>`: add an item. Type the command, then shift-click the item.
- `/pqolfilter remove <item link>`: remove an item.
- `/pqolfilter list`: show the filter with item names.

You can also add an item from the delete confirmation dialog. When you delete an item, the dialog has an "Add to loot filter" button. It adds the item and keeps the dialog open, so you can still confirm or cancel the delete. The item is found by name in your bags, because the dialog gives only the name.

Items added with a plain ID (not a link) are shown as "item <id>" in the list. An older entry from before names were stored may show this way too.

## Client notes

This client doesn't provide `GetItemInfo`, so the addon doesn't use it:

- The loot filter list uses the name saved in the filter instead of a lookup.
- The delete-dialog lookup reads the name from the bag link's brackets and gets the ID from the bag slot.

The bag item iterator, `EnumerateValidItems`, sometimes returns only an index. That bug is in `Vendoring/JunkTint.lua`, not this folder, and is fixed there by skipping index values.

## Status

Tested in game:

- The loot filter stores items.
- `/pqolfilter list` shows the stored names.
- `/pqolfilter remove` removes an item.

Not yet tested:

- Looting with the filter active, to confirm filtered items are left on the corpse.

## Open items

See `todo.md` and `bugs.md` in this folder.
