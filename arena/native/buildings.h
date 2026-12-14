#pragma once
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* LsBuild is event-based. Retain the last effect, but only export it together
 * with a visible model of the right kind, entity index AND origin. */
enum { ARENA_MAX_BUILDINGS=128, ARENA_BUILD_IDS=4096 };
typedef struct {
    int16_t origin[3], direction[3];
    uint16_t stop;
    uint8_t record, state, period;
    uint32_t slots;
} ArenaBuildFX;
static ArenaBuildFX arena_build_fx[ARENA_BUILD_IDS];

// LsBuild uses the same first/last fragment flags as the other LS2 streams.
// The longest record we consume is 13 bytes plus 32 dispenser recipients.
static struct {
    unsigned char bytes[13+32];
    size_t used;
    int receiving;
} arena_build_packet;

static void Arena_ResetBuildings(void)
{
    arena_build_packet.receiving = 0;
    memset(arena_build_fx, 0, sizeof arena_build_fx);
}

static unsigned Arena_BuildWord(const unsigned char *p)
{
    return p[0] | (unsigned)p[1]<<8;
}

static void Arena_BuildingRecord(const unsigned char *data, size_t len)
{
    if (!data || !len) return;
    if (len==1 && *data==4) { Arena_ResetBuildings(); return; }
    if (len<3) return;
    unsigned id=Arena_BuildWord(data+1);
    if (!id || id>=ARENA_BUILD_IDS) return;
    ArenaBuildFX fx={0};
    fx.record=data[0];
    if (fx.record==5 && len==20 && data[3]<=3) {
        fx.state=data[3];
        fx.period=data[17];
        fx.stop=Arena_BuildWord(data+18);
        for (int i=0; i<3; i++) {
            fx.origin[i]=(int16_t)Arena_BuildWord(data+5+2*i);
            fx.direction[i]=(int16_t)Arena_BuildWord(data+11+2*i);
        }
    } else if (fx.record==3 && len>=13 && data[12]<=32 && len==13u+data[12]) {
        for (int i=0; i<3; i++) fx.origin[i]=(int16_t)Arena_BuildWord(data+3+2*i);
        fx.origin[2]-=30; /* beamsPacket starts 30 units above the floor */
        for (size_t i=13; i<len; i++)
            if (data[i]>=1 && data[i]<=32) fx.slots|=UINT32_C(1)<<(data[i]-1);
    } else return;
    arena_build_fx[id]=fx;
}

static void Arena_BuildingMessage(const unsigned char *data, size_t len)
{
    if (!data || !len || (data[0] & ~3u)) {
        arena_build_packet.receiving = 0;
        return;
    }
    unsigned flags = *data++;
    --len;
    if (flags & 1) {
        arena_build_packet.used = 0;
        arena_build_packet.receiving = 1;
    }
    if (!arena_build_packet.receiving) return;
    if (len > sizeof arena_build_packet.bytes - arena_build_packet.used) {
        arena_build_packet.receiving = 0;
        return;
    }
    memcpy(arena_build_packet.bytes + arena_build_packet.used, data, len);
    arena_build_packet.used += len;
    if (flags & 2) {
        arena_build_packet.receiving = 0;
        Arena_BuildingRecord(arena_build_packet.bytes, arena_build_packet.used);
    }
}

typedef struct {
    int id, kind, skin, body, sequence, level;
    float origin[3], pitch, yaw;
} ArenaBuilding;
typedef struct {
    int count;
    ArenaBuilding items[ARENA_MAX_BUILDINGS];
} ArenaBuildings;

static void Arena_AddBuilding(ArenaBuildings *list, const cl_entity_t *e)
{
    if (!e->model || e->index<=0 || (e->curstate.effects & EF_NODRAW) ||
        e->curstate.renderfx==kRenderFxHologram ||
        (e->curstate.rendermode!=kRenderNormal && e->curstate.renderamt<=0) ||
        list->count>=ARENA_MAX_BUILDINGS) return;
    const char *path=e->model->name;
    int kind, level=1;
    if (!strcmp(path,"models/ls2/lasermine.mdl")) kind=0;
    else if (!strcmp(path,"models/ls2/radar_v3.mdl")) kind=2;
    else if (!strcmp(path,"models/ls2/dispenser.mdl")) kind=1;
    else if (!strncmp(path,"models/ls2/dispenser",20) && path[20]>='2' &&
             path[20]<='4' && !strcmp(path+21,".mdl")) { kind=1; level=path[20]-'0'; }
    else return;
    for (int i=0; i<3; ++i)
        if (!isfinite(e->origin[i]) || !isfinite(e->angles[i])) return;
    ArenaBuilding *p=&list->items[list->count++];
    p->id=e->index;
    p->kind=kind;
    p->level=level;
    p->skin=e->curstate.skin;
    p->body=e->curstate.body;
    p->sequence=e->curstate.sequence;
    p->pitch=e->angles[0];
    p->yaw=e->angles[1];
    memcpy(p->origin,e->origin,sizeof p->origin);
}

static size_t Arena_AppendBuildings(char *frame, size_t cap, size_t used, const ArenaBuildings *list)
{
    const char key[]="],\"buildings\":[";
    if (used>=cap || cap-used<sizeof key) return 0;
    memcpy(frame+used,key,sizeof key);
    used+=sizeof key-1;
    for (int i=0; list && i<list->count; ++i) {
        const ArenaBuilding *p=&list->items[i];
        ArenaBuildFX fx={0};
        if (p->id<ARENA_BUILD_IDS) fx=arena_build_fx[p->id];
        for (int j=0; j<3; j++)
            if (fabsf(fx.origin[j]-p->origin[j])>1.f) fx.record=0;
        if (!((p->kind==0 && fx.record==5 && fx.state) || (p->kind==1 && fx.record==3)))
            memset(&fx,0,sizeof fx);
        int n=snprintf(frame+used,cap-used,
            "%s[%d,%d,%.2f,%.2f,%.2f,%.3f,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%u]",
            i?",":"",p->id,p->kind,p->origin[0],p->origin[1],p->origin[2],p->pitch,p->yaw,
            p->skin,p->body,p->sequence,p->level,fx.state,fx.period,fx.stop,fx.direction[0],
            fx.direction[1],fx.direction[2],(unsigned)fx.slots);
        if (n<0 || (size_t)n>=cap-used) break;
        used+=n;
    }
    frame[used]=0;
    return used;
}
