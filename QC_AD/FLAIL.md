# Death Sergeant flail

Kill a fresh Death Sergeant and grab its dropped flail with an empty hand.
Swing the handle to swing the chain and spiked head. The moving head deals
blunt impact damage; touching enemies with the handle does not perform an axe
attack. Either hand works. The head ignores players and tracked hands.
The weapon supports the existing holsters, drop/catch, enchantment records,
saves and map inventory transfer. It is also on the developer test range.

Death Sergeants drop one usable flail instead of their previous hellknight
sword. The normal enemy-drop chance multiplier still applies, and zero disables
the drop. Decorative weapon debris is suppressed when the real weapon drops.
Existing dead enemies do not acquire retroactive loot.

This port adapts the held-head physics and chain rendering from
[vittorioromeo/quakevr next](https://github.com/vittorioromeo/quakevr/tree/c1fc940bdd274b57d7d8bba2941f20269f679b63),
under GPL-2.0, to Arcane Edition's weapon records and AD damage callbacks.
The dropped/holstered model is a complete rigid assembly; the articulated chain
simulation runs while held. Upstream's loose flail simulation is not included.

## Tuning and editing

- `vr_flail_chain`: chain length in metres (0.6).
- `vr_flail_mass`: head mass in kg (3).
- `vr_flail_damage`, `vr_flail_min_speed`, `vr_flail_min_damage`,
  `vr_flail_max_damage`: speed-based impact damage and limits.
- `vr_flail_max_speed`: speed cap (12 m/s).
- `vr_flail_drag`: damping; `vr_flail_rattle`: chain sound volume.

`tools/make_flail_model.py <AD-directory>` extracts the original AD
`progs/w_blueflail.mdl` and generates `runtime/progs/advr_flail.mdl` (handle),
`advr_flail_head.mdl` (head), and `advr_flail_world.mdl` (complete assembly).
Original embedded skins and UV seams are retained. It also regenerates
`Quake/vr/vr_ad_flail.inc`, which calibrates the handle endpoint and grip.
These three models can be imported into Blender using the project's importer.

## Validation

`advr_selftest flail` checks loot, duplicate prevention, statue/drop settings,
head-only damage, owner immunity, both hand records, and inventory transfer.
`advr_selftest flailview` equips one for inspection; `flaildual` equips both.
These are destructive developer fixtures for a disposable test session.
Mock VR also verifies both physical heads while moving the controllers and
checks bounded chain extension. Headset swing feel still needs playtesting.

The handle is thinned perpendicular to its shaft to 55% of its original width.
The hand grip is fitted directly to the shaft center in either hand; the
length, head geometry and UV layout are retained.
