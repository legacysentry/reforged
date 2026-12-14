#include <assert.h>
enum { YAW=1, EF_NODRAW=128, EF_DIMLIGHT=4, kRenderFxHologram=16, kRenderFxGlowShell=19, kRenderNormal=0, MOVETYPE_TOSS=6 };
typedef struct { const char *name; } Model;
typedef struct {
    int index;
    const Model *model;
    float origin[3], angles[3];
    struct { int effects, renderfx, rendermode, renderamt, skin, movetype; } curstate;
} cl_entity_t;
#include "pickups.h"
int main(void)
{
    char buffer[49152]="{\"players\":[";
    Model m={"models/ls2/power.mdl"};
    cl_entity_t e={.model=&m,.origin={1,2,-3},.index=64};
    ArenaPickups list={0};
    for (int i=0;i<5;i++){
        e.curstate.skin=i;
        Arena_AddPickup(&list,&e);
        assert(list.items[i].kind==4+i);
    }
    e.curstate.skin=5;
    Arena_AddPickup(&list,&e);
    m.name="models/w_hegrenade.mdl";
    Arena_AddPickup(&list,&e);
    e.curstate.movetype=MOVETYPE_TOSS;
    Arena_AddPickup(&list,&e);
    assert(list.count==6 && list.items[5].kind==3);
    m.name="models/w_medkit.mdl";
    e.curstate.effects=EF_NODRAW;
    Arena_AddPickup(&list,&e);
    assert(list.count==6);
    e.curstate.effects=0;
    for(int i=0;i<300;i++) Arena_AddPickup(&list,&e);
    assert(list.count==256);
    size_t n=Arena_AppendPickups(buffer,sizeof(buffer),strlen(buffer),&list);
    assert(n==strlen(buffer) && strstr(buffer,"],\"pickups\":[[64,4,1.00,2.00,-3.00,0.00]"));
    assert(!Arena_AppendPickups(buffer,20,19,&list));
    puts("Pickup visibility, variants and packet limits OK");
}
