class_name ForgeMechMaterials
extends RefCounted
## Material builders for the mech colourways.
##
## The reference model is painted with flat, slightly metallic plastics (see
## the GLB's own materials: metallic 0.25, roughness 0.62). Each builder
## returns a fresh material so per-colour overrides never mutate shared state.


## Painted plastic/metal part. Defaults match the reference GLB.
static func paint(color: Color, metallic: float = 0.25, roughness: float = 0.62) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


## Self-lit part (visor, status lights).
static func glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.0
	m.roughness = 0.5
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.2
	return m
