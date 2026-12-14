#pragma once
#include <math.h>
#include <stdio.h>
#include <string.h>

/* Visible world entities only. The server owns kind, position, pickup and respawn. */
enum { ARENA_MAX_PICKUPS = 256 };
typedef struct {
    int id, kind;
    float pos[3], yaw;
} ArenaPickup;

typedef struct {
    int count;
    ArenaPickup items[ARENA_MAX_PICKUPS];
} ArenaPickups;

static void Arena_AddPickup(ArenaPickups *list, const cl_entity_t *e)
{
    if (!e->model || e->index <= 0 || (e->curstate.effects & EF_NODRAW) ||
        e->curstate.renderfx == kRenderFxHologram ||
        (e->curstate.rendermode != kRenderNormal && e->curstate.renderamt <= 0) ||
        !isfinite(e->origin[0]) || !isfinite(e->origin[1]) || !isfinite(e->origin[2]) ||
        !isfinite(e->angles[YAW]) || list->count >= ARENA_MAX_PICKUPS) return;
    const char *path = e->model->name;
    int kind;
    if (!strcmp(path, "models/ls2/power.mdl")) {
        int skin = e->curstate.skin;
        if (skin < 0 || skin > 4) return;
        kind = 4 + skin;
    } else if (!strcmp(path, "models/w_medkit.mdl")) kind = 0;
    else if (!strcmp(path, "models/w_battery.mdl")) kind = 1;
    else if (!strcmp(path, "models/w_assault.mdl")) kind = 2;
    else if (!strcmp(path, "models/w_hegrenade.mdl") && e->curstate.movetype == MOVETYPE_TOSS) kind = 3;
    else if (!strcmp(path, "models/w_m249.mdl") && (e->curstate.effects & EF_DIMLIGHT)) kind = 9;
    else if (!strcmp(path, "models/w_backpack.mdl") && e->curstate.renderfx == kRenderFxGlowShell) kind = 10;
    else return;
    ArenaPickup *p = &list->items[list->count++];
    p->id = e->index;
    p->kind = kind;
    p->yaw = e->angles[YAW];
    memcpy(p->pos, e->origin, sizeof(p->pos));
}

/* Leave the array open. Arena_EndPacket closes it before writing turrets. */
static size_t Arena_AppendPickups(char *frame, size_t cap, size_t used, const ArenaPickups *list)
{
    const char key[] = "],\"pickups\":[";
    if (used >= cap || cap - used < sizeof(key) + 32) return 0;
    memcpy(frame + used, key, sizeof(key)-1);
    used += sizeof(key)-1;
    for (int i = 0; list && i < list->count; i++) {
        const ArenaPickup *p = &list->items[i];
        int n = snprintf(frame + used, cap - used, "%s[%d,%d,%.2f,%.2f,%.2f,%.2f]",
                         i ? "," : "", p->id, p->kind, p->pos[0], p->pos[1], p->pos[2], p->yaw);
        if (n < 0 || (size_t)n + 32 >= cap - used) break;
        used += n;
    }
    frame[used] = 0;
    return used;
}
