#pragma once
#include <math.h>
#include <stdio.h>
#include <string.h>

/* The server owns pairing, transfers and exit occupancy. This is solely the
 * visible studio entity list, including tilted personal portal surfaces. */
enum { ARENA_MAX_PORTALS = 64 };
typedef struct {
    int id, kind;
    float origin[3], angles[3];
} ArenaPortal;
typedef struct {
    int count;
    ArenaPortal items[ARENA_MAX_PORTALS];
} ArenaPortals;

static void Arena_AddPortal(ArenaPortals *list, const cl_entity_t *e)
{
    if (!e->model || e->index <= 0 || (e->curstate.effects & EF_NODRAW) ||
        e->curstate.renderfx == kRenderFxHologram ||
        (e->curstate.rendermode != kRenderNormal && e->curstate.renderamt <= 0) ||
        list->count >= ARENA_MAX_PORTALS) return;
    const char *path = e->model->name;
    int kind;
    if (!strcmp(path, "models/ls2/portal.mdl")) kind = 0;
    else if (!strcmp(path, "models/ls2/portal_green1.mdl")) kind = 1;
    else if (!strcmp(path, "models/ls2/portal_green2.mdl")) kind = 2;
    else return;
    for (int i=0; i<3; ++i)
        if (!isfinite(e->origin[i]) || !isfinite(e->angles[i])) return;
    ArenaPortal *p = &list->items[list->count++];
    p->id = e->index;
    p->kind = kind;
    memcpy(p->origin, e->origin, sizeof(p->origin));
    memcpy(p->angles, e->angles, sizeof(p->angles));
}

/* Append an open array, to be closed by Arena_EndPacket. */
static size_t Arena_AppendPortals(char *frame, size_t cap, size_t used, const ArenaPortals *list)
{
    const char key[] = "],\"portals\":[";
    if (used >= cap || cap-used < sizeof(key)) return 0;
    memcpy(frame+used, key, sizeof(key)-1);
    used += sizeof(key)-1;
    for (int i=0; list && i<list->count; ++i) {
        const ArenaPortal *p = &list->items[i];
        int n = snprintf(frame+used, cap-used, "%s[%d,%d,%.2f,%.2f,%.2f,%.3f,%.3f,%.3f]",
                         i ? "," : "", p->id, p->kind, p->origin[0], p->origin[1], p->origin[2],
                         p->angles[0], p->angles[1], p->angles[2]);
        if (n < 0 || (size_t)n >= cap-used) break;
        used += n;
    }
    frame[used] = 0;
    return used;
}
