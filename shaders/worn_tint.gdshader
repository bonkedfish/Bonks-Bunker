// Worn surface tinted piece by piece by its vertex colour (D-218 S, Kearney High): one material serves every colour of a look. See worn_surface.gdshaderinc.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#define WORN_TINT
#include "res://shaders/worn_surface.gdshaderinc"
