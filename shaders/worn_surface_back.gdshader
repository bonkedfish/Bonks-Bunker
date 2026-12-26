// Worn surface that culls back faces (materials with "cull_back"). See worn_surface.gdshaderinc.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://shaders/worn_surface.gdshaderinc"
