#include <assert.h>

enum { EF_NODRAW=128, kRenderFxHologram=16, kRenderNormal=0 };
typedef struct { const char *name; } Model;
typedef struct {
    int index;
    const Model *model;
    float origin[3], angles[3];
    struct { int effects, renderfx, rendermode, renderamt; } curstate;
} cl_entity_t;
#include "portals.h"

int main(void)
{
    ArenaPortals l={0};
    Model model={"models/ls2/portal.mdl"};
    cl_entity_t e={.model=&model,.index=185,.origin={420,-80,-30},.angles={90,180,22.5f}};
    e.curstate.effects = EF_NODRAW;
    Arena_AddPortal(&l,&e);
    e.curstate.effects=0;
    e.curstate.renderfx=kRenderFxHologram;
    Arena_AddPortal(&l,&e);
    e.curstate.renderfx=0;
    e.curstate.rendermode=1;
    Arena_AddPortal(&l,&e);
    e.curstate.rendermode=0;
    e.origin[0]=NAN;
    Arena_AddPortal(&l,&e);
    e.origin[0]=420;
    assert(l.count==0);
    Arena_AddPortal(&l,&e);
    char frame[6144]="[";
    size_t n=Arena_AppendPortals(frame,sizeof(frame),1,&l);
    assert(n==strlen(frame));
    assert(!strcmp(frame,"[],\"portals\":[[185,0,420.00,-80.00,-30.00,90.000,180.000,22.500]"));
    model.name="models/ls2/portal_green1.mdl";
    Arena_AddPortal(&l,&e);
    model.name="models/ls2/portal_green2.mdl";
    Arena_AddPortal(&l,&e);
    model.name="models/ls2/portal_green3.mdl";
    Arena_AddPortal(&l,&e);
    assert(l.count==3 && l.items[1].kind==1 && l.items[2].kind==2);
    model.name="models/ls2/portal.mdl";
    for (int i=0;i<100;i++) Arena_AddPortal(&l,&e);
    assert(l.count==64);
    n=Arena_AppendPortals(frame,sizeof(frame),1,&l);
    assert(n==strlen(frame) && frame[n-1]==']');
    assert(!Arena_AppendPortals(frame,4,0,NULL));
    n=Arena_AppendPortals(frame,30,1,&l);
    assert(!strcmp(frame,"[],\"portals\":[") && n==strlen(frame));
    puts("Portal snapshots OK");
}
