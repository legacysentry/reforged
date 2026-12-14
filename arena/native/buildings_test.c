#include <assert.h>
enum { EF_NODRAW=128, kRenderFxHologram=16, kRenderNormal=0 };
typedef struct { const char *name; } Model;
typedef struct {
    int index;
    const Model *model;
    float origin[3], angles[3];
    struct { int effects, renderfx, rendermode, renderamt, skin, body, sequence; } curstate;
} cl_entity_t;
#include "buildings.h"

int main(void)
{
    ArenaBuildings l={0};
    Model model={"models/ls2/lasermine.mdl"};
    cl_entity_t e={.model=&model,.index=185,.origin={420,-80,-30},.angles={90,180,0}};
    e.curstate.effects=EF_NODRAW;
    Arena_AddBuilding(&l,&e);
    e.curstate.effects=0;
    e.curstate.renderfx=kRenderFxHologram;
    Arena_AddBuilding(&l,&e);
    e.curstate.renderfx=0;
    e.curstate.rendermode=1;
    Arena_AddBuilding(&l,&e);
    e.curstate.rendermode=0;
    e.origin[0]=NAN;
    Arena_AddBuilding(&l,&e);
    e.origin[0]=420;
    assert(!l.count);
    unsigned char mine[]={3,5,185,0,2,1,164,1,176,255,226,255,0,0,0,0,255,127,7,8,2};
    unsigned char feed[]={3,3,186,0,164,1,176,255,0,0,255,0,0,2,1,32};
    Arena_BuildingMessage(mine,sizeof mine-1);
    assert(!arena_build_fx[185].state);
    Arena_BuildingMessage(mine,sizeof mine);
    Arena_BuildingMessage(feed,sizeof feed);
    char frame[2048];
    assert(Arena_AppendBuildings(frame,sizeof frame,0,&l)==strlen("],\"buildings\":["));
    Arena_AddBuilding(&l,&e);
    model.name="models/ls2/dispenser4.mdl";
    e.index++;
    Arena_AddBuilding(&l,&e);
    model.name="models/ls2/radar_v3.mdl";
    e.index++;
    Arena_AddBuilding(&l,&e);
    assert(l.count==3 && l.items[1].level==4 && l.items[2].kind==2);
    size_t n=Arena_AppendBuildings(frame,sizeof frame,0,&l);
    assert(n==strlen(frame) && strstr(frame,",2,7,520,0,0,32767,0]") && strstr(frame,",2147483649]"));
    assert(Arena_AppendBuildings(frame,6,0,&l)==0);
    assert(Arena_AppendBuildings(frame,22,0,&l)==strlen("],\"buildings\":["));
    l.items[0].origin[0]+=2;
    Arena_AppendBuildings(frame,sizeof frame,0,&l);
    assert(!strstr(frame,"32767"));
    // A complete message is [first|last, record, ...], even for a reset.
    unsigned char stop[]={3,3,186,0,164,1,176,255,0,0,255,0,0,0};
    Arena_BuildingMessage(stop,sizeof stop);
    assert(!arena_build_fx[186].slots && arena_build_fx[185].state);
    unsigned char first[]={1,3,186,0,164,1};
    unsigned char last[]={2,176,255,0,0,255,0,0,2,1,32};
    Arena_BuildingMessage(last,sizeof last);
    Arena_BuildingMessage(first,sizeof first);
    assert(!arena_build_fx[186].slots);
    Arena_BuildingMessage(last,sizeof last);
    assert(arena_build_fx[186].slots==UINT32_C(2147483649));
    unsigned char oversize[47]={1};
    Arena_BuildingMessage(oversize,sizeof oversize);
    Arena_BuildingMessage(last,sizeof last);
    assert(arena_build_fx[186].slots==UINT32_C(2147483649));
    unsigned char clear[]={3,4};
    Arena_BuildingMessage(clear,sizeof clear);
    assert(!arena_build_fx[185].state && !arena_build_fx[186].slots);
    puts("Buildings OK");
}
