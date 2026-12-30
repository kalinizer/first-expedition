class_name SurfacePreset extends Resource
## One material of the world. They are files in assets/world/surfaces; tools/world/surfaces.py writes them from one table.
## All of them are drawn by render/shaders/world.gdshader in one call: a preset is a row of numbers there, never a material of its own.

@export var layer: String = "ashlar"                       ## the picture, see Surfaces.LAYERS
@export var tint: Color = Color.WHITE                      ## the colour the surface has on average
@export_range(0.5, 6.0) var metres: float = 2.56           ## how much ground one picture covers: 512 pixels in 2.56 m is the house density, 200 a metre
@export_range(0.0, 2.0) var rough: float = 1.0             ## times the roughness of the picture
@export_range(0.0, 1.0) var metal: float = 0.0
@export_range(0.0, 2.0) var relief: float = 1.0            ## strength of the normal map
@export_range(0.0, 1.0) var wear: float = 0.5              ## how bare rounded edges are rubbed
@export_range(0.0, 1.0) var moss: float = 0.3              ## how readily moss and snow lie on it
@export_range(0.0, 1.0) var vary: float = 0.4              ## how much one piece differs from the next
@export_range(0.0, 4.0) var glow: float = 0.0              ## light of its own
@export_range(0.0, 1.0) var dirt: float = 0.5              ## how dirty it is near the ground
@export var picture: bool = false                          ## shown once and whole, not repeated: banners, windows, seals
