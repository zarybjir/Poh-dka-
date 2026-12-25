shader_type spatial;
render_mode cull_back;
// Trup hráčova letounu: v pohledu z kabiny vynechá okolí hlavy pilota.
#define CUT
#include "lit_body.gdshaderinc"
