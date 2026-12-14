/* Compile with: cc -std=c11 -Wall -Wextra -Werror sentry_test.c -o /tmp/arena-sentry-test */
#include <assert.h>
#include <stdint.h>

enum { EF_NODRAW=128, kRenderFxHologram=16, kRenderNormal=0, YAW=1 };
typedef struct { const char *name; } Model;
typedef struct {
    int index;
    const Model *model;
    float origin[3], angles[3];
    struct {
        int effects, renderfx, rendermode, renderamt, colormap, skin, sequence, body;
        uint8_t controller[4];
    } curstate;
} cl_entity_t;

#include "sentry.h"

static void check_rockets(void)
{
    ArenaTurrets list = {0};
    Model model = {"models/rpgrocket.mdl"};
    cl_entity_t e = {.index=267, .model=&model, .origin={-130,54,18}, .angles={-30,65,0}};
    e.curstate.effects = EF_NODRAW;
    Arena_AddTurret(&list, &e);
    e.curstate.effects = 0;
    e.origin[0] = NAN;
    Arena_AddTurret(&list, &e);
    assert(!list.rocket_count);
    e.origin[0] = -130;
    Arena_AddTurret(&list, &e);
    assert(!list.count && list.rocket_count==1);
    const char prefix[] = "{\"players\":[";
    char buf[5000] = "{\"players\":[";
    const char expected[] = "{\"players\":[],\"turrets\":[],\"rockets\":[[267,-130.00,54.00,18.00,-30.00,65.00]]}";
    size_t n = Arena_EndPacket(buf, sizeof buf, strlen(prefix), &list);
    assert(n==strlen(expected) && !strcmp(buf,expected));
    for (size_t cap=strlen(prefix); cap<=sizeof expected; ++cap) {
        n = Arena_EndPacket(buf, cap, strlen(prefix), &list);
        assert(!n || (n<cap && (!strcmp(buf,expected) ||
            !strcmp(buf,"{\"players\":[],\"turrets\":[]}") ||
            !strcmp(buf,"{\"players\":[],\"turrets\":[],\"rockets\":[]}"))));
    }
    for (int i=0; i<ARENA_MAX_ROCKETS; ++i) {
        e.index++;
        Arena_AddTurret(&list,&e);
    }
    assert(list.rocket_count==ARENA_MAX_ROCKETS);
    n = Arena_EndPacket(buf,sizeof buf,strlen(prefix),NULL);
    assert(n && !strstr(buf,"\"rockets\""));
}

int main(void)
{
    check_rockets();
    ArenaTurrets list = {0};
    Model base = {"models/ls2/sentry_base_v3.mdl"}, head = {"models/ls2/sentry4_v3.mdl"};
    cl_entity_t e = {.index=110, .model=&base, .origin={-130,54,18}, .angles={0,65,0},
                     .curstate={.skin=255, .body=1, .colormap=150 | 160 << 8}};
    Arena_AddTurret(&list, &e);
    assert(list.count == 1 && list.items[0].parts == 1 && list.items[0].level == 3);
    cl_entity_t h = e;
    h.index=126; h.model=&head; h.origin[2]+=16; h.angles[1]=115;
    h.curstate.controller[1]=255; h.curstate.sequence=1; h.curstate.body=5; h.curstate.skin=128;
    Arena_AddTurret(&list, &h);
    assert(list.count == 1 && list.items[0].parts == 3 && list.items[0].level == 4);
    char buf[24576] = "{\"players\":[";
    const char expected[] = "{\"players\":[],\"turrets\":[[110,2,-130.00,54.00,18.00,115.00,4,50.00,1,0.498,65.00,3,5,1]]}";
    size_t n = Arena_EndPacket(buf, sizeof(buf), strlen(buf), &list);
    assert(n == strlen(expected) && !strcmp(buf, expected));
    const float start[]={-130,54,54}, end[]={32,-60,12};
    Arena_TurretTrail(start,end);
    Arena_TurretTrail((float[]){-130,54,80},end);
    Arena_TurretTrail(start,(float[]){NAN,0,0});
    n=Arena_EndPacket(buf,sizeof buf,strlen("{\"players\":["),&list);
    assert(n && strstr(buf,",1,32.000,-60.000,12.000]]}"));
    n=Arena_EndPacket(buf,sizeof buf,strlen("{\"players\":["),&list);
    assert(n && !strcmp(buf,expected));
    Arena_TurretTrail(start,end);
    list.items[0].parts=ARENA_BASE;
    n=Arena_EndPacket(buf,sizeof buf,strlen("{\"players\":["),&list);
    assert(n && !strstr(buf,"32.000"));
    list.count = 0;
    Arena_AddTurret(&list, &h);
    assert(list.items[0].parts == 2 && list.items[0].origin[2] == 18);
    Arena_AddTurret(&list, &e);
    assert(list.count == 1 && list.items[0].level == 4 && list.items[0].id == 110);
    h.origin[2] += 100;
    Arena_AddTurret(&list, &h);
    assert(list.count == 2);
    list.count = 0;
    e.curstate.effects = EF_NODRAW;
    Arena_AddTurret(&list, &e);
    e.curstate.effects = 0;
    e.curstate.renderfx = kRenderFxHologram;
    Arena_AddTurret(&list, &e);
    e.curstate.renderfx = 0;
    e.curstate.rendermode = 1;
    Arena_AddTurret(&list, &e);
    e.curstate.rendermode = 0;
    base.name = "models/ls2/sentry_drone_v3.mdl";
    Arena_AddTurret(&list, &e);
    assert(!list.count);
    h.curstate.colormap = 0;
    for (int i=0; i<=ARENA_MAX_TURRETS; i++) {
        h.origin[0] += 30;
        h.index++;
        Arena_AddTurret(&list, &h);
    }
    assert(list.count == ARENA_MAX_TURRETS && list.items[0].team == 1);
    n = Arena_EndPacket(buf, sizeof(buf), 3000, &list);
    assert(n > 3000 && n < sizeof(buf) && !strcmp(buf+n-2, "]}"));
    assert(!Arena_EndPacket(buf, 16, 16, &list));
    puts("Sentry packet, visibility, state and pairing tests passed");
}
