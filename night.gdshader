shader_type sky;
#include "res://moonlight.gdshaderinc"
void sky() {
 COLOR=moonlight(EYEDIR,TIME);
}
