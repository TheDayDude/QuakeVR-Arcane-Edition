# Judicator Sword

Judicators drop their own native sword model on fresh deaths. The existing enemy
loot multiplier still applies (100% at the default setting). Justice retains its
Hell Sword drop. Decorative sword debris is suppressed when usable loot spawns.
A sample is included in ad_test11 at the end of the melee weapon stock row.

Swing normally for base 20 damage versus the standard sword's 15. The existing
0.75 melee factor, swing speed, head hits and quad rules still apply. The model
uses a dedicated slot 35 with Hell Sword handling, its own grip/tip anchors,
two-hand support, parrying, throwing, holsters and saved inventory.

Hold either controller trigger while holding the sword to channel. With at least
1 mana, the held sword glows blue. A successful damage-dealing monster hit spends
exactly 1 real mana, doubles the hit damage, plays judge/magic_hit.wav, ignites
the target, and multiplies the normal damage-based knockback by 1.5. Both triggers
together still cost only 1 mana per hit. The last mana point grants a full hit;
subsequent swings use normal damage until mana is replenished.

Idle channeling, misses, scenery, reflected swings, invulnerable monsters and
throws do not spend mana. The glow stops when trigger is released, mana runs out,
or the weapon is holstered/dropped. Existing burn settings, water extinguishing,
fire resistance and boss/anchored-monster knockback protections remain in force.
Existing enchantments retain their state underneath the temporary channel glow.

Tuning: game/advr.qc (base swing damage), game/advr_judicator.qc (cost, channel
bonus and sound), game/advr_impacts.qc (channel push multiplier), and
Quake/vr/vr_ad_judicator.inc (model anchors). Regenerate model/anchors with
`python QC_AD/tools/make_judicator_model.py GAME/ad`.

Developer checks: `advr_selftest judicator` and `advr_selftest judicatorview`.
