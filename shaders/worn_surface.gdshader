// Worn surface, both sides drawn (the kit's pieces are given in either winding). See worn_surface.gdshaderinc.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/worn_surface.gdshaderinc"
