# Mana potions

Blue versions of AD's red health flask restore 15 mana, up to the player's
current mana capacity. Full-mana and dead players cannot consume them. They
use normal AD item touch handling, including VR hand pickup.

When a map loads, each active health flask or vial has a 25% chance to create
one potion beside it. Health boxes in base maps are excluded. The original
health pickup is unchanged. The placement tries four sides and skips the
potion if none offers a clear path, room for the full potion, and ground
within two units under every corner. Placement waits for the health potion
to settle and preserves its exact Z coordinate; only X or Y changes.
Hidden, triggered items
and runtime drops do not create bonus potions. Respawning health does not
reroll loot. Generated potions persist in saves.

The map entity classname is `item_mana_potion`; its model is
`progs/advr_mana_potion.mdl`. Regenerate the model with:

```powershell
python QC_AD/tools/make_mana_potion.py GAME/ad GAME/id1
```

Implementation: `game/items.qc`, precache in `game/world.qc`, and the focused
`ADVR_TestManaPotion` fixture in `game/advr_magic_tests.qc`.
