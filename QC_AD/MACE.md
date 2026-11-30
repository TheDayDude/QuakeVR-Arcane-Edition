# Mace Ogre weapon

Fresh Mace Ogre deaths drop one usable mace at the default drop multiplier.
The normal enemy-drop setting still applies; zero disables drops. The real
weapon replaces decorative mace debris. Grab it with an empty hand and swing
it like a sword. It supports either hand, two-handed grip, parrying, throwing,
holsters, enchantments and saved inventory.

Balance follows the current knight sword: base 15 damage, multiplied by the
existing 0.75 melee balance and swing-speed factor. Surviving enemies receive
a small, mass-scaled shove (90 horizontal / 20 upward before the existing
push settings). Bosses, anchored creatures and stone enemies retain their
movement protections. Mace hits add a 35% chance of requesting native pain,
with a two-second cooldown on success and a 0.25-second attempt cooldown.
Bosses, zombies, stone enemies and knocked-down enemies retain their stagger
protections. Ordinary enemy pain reactions can still happen independently.

The model comes from AD's original `progs/w_ogremac.mdl`, retaining its skins,
UVs and topology. `tools/make_mace_model.py <AD-directory>` rebuilds
`runtime/progs/advr_mace.mdl` and the engine grip/head calibration in
`Quake/vr/vr_ad_mace.inc`. Import the model with the project's Blender importer
for manual artwork or geometry edits.

Saved weapon records use an additional high bit for kind 16; existing weapon
and read-tome bits retain their original meaning. No existing saves are
rewritten by installation.

Developer checks: `advr_selftest mace` tests identity, loot duplication,
parry eligibility, encoding compatibility, map inventory transfer, damage,
knockback, stagger probability boundaries, cooldown and protected targets.
`advr_selftest maceview` equips a mace for inspection. Use disposable test
sessions; these fixtures reset inventory. Headset feel requires playtesting.

The mace is available beside the flail in `ad_test11` at range position
`384 64 40`. Range setup fills missing weapon kinds without duplicating
existing stock markers. Restart the map to refresh its stock.
