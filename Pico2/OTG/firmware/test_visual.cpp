#include "visual.hpp"
#include <cassert>
int main(){
 VisualActivity a; a.clear(); uint8_t f[32];
 a.snapshot(f); for(int i=0;i<16;i++){assert(f[2*i]==0);assert(f[2*i+1]==255);}
 a.observe(0x90,60,90);a.observe(0x90,64,110);a.observe(0x80,64,0);
 a.observe(0x99,36,127);a.observe(0x99,36,0);
 a.snapshot(f);assert(f[0]==110&&f[1]==64);assert(f[18]==127&&f[19]==36);
 a.snapshot(f);assert(f[0]==90&&f[1]==60);assert(f[18]==0&&f[19]==255);
 a.observe(0xb0,123,0);a.snapshot(f);assert(f[0]==0&&f[1]==255);
 a.observe(0x9f,127,127);a.snapshot(f);assert(f[30]==127&&f[31]==127);
 a.clear();a.snapshot(f);assert(f[30]==0&&f[31]==255);
}
