// worn_tint drawn from both sides: hanging cloth, canopies, curtains, sheet iron (D-222). See worn_surface.gdshaderinc.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#define WORN_TINT
#include "res://shaders/worn_surface.gdshaderinc"
