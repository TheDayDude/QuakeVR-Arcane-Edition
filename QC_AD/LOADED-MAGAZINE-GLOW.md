# Loaded magazine glow

Loaded magazine infusion is sent independently from the weapon enchantment for both hands and all six holsters. The next loaded ammunition package supplies the color; empty clips and plain ammunition supply no glow. Firing continues to use the existing permanent ammunition metadata.

The alias shader isolates integrated magazine geometry by its collapsed position in the empty reference pose. Stationary receiver vertices at that same position are excluded. Separate loaded magazine props inherit the ammunition color directly. Weapon enchantment remains independent.

Validation: engine build; all shader variants compile/link in mock VR; ammoenchant fixture passes; loaded fire magazine reports code 249 while the weapon enchant remains 0. Model checks confirm every affected triangle belongs to collapsed magazine geometry on nail, nail2, light and plasma models.

The runtime executable in outputs/QuakeVR/ironwail-ad.exe is updated. Existing release archives are unchanged.
