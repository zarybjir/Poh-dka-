shader_type sky;
#include "obloha.gdshaderinc"
void sky() { COLOR = nebe(EYEDIR, POSITION); }
