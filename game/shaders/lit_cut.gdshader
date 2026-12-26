shader_type spatial;
render_mode cull_disabled;
// Trup hráčova letounu: v pohledu z kabiny vynechá okolí hlavy pilota.
#define CUT
#define SKODA
#include "lit_body.gdshaderinc"
