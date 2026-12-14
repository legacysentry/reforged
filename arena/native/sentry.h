#pragma once
#include <math.h>
#include <stdio.h>
#include <string.h>

/* A snapshot of the studio models accepted for this frame. No radar,
 * motion records or lookups by entity index: those can outlive visibility.
 * The LegacySentry client's HUD_AddEntity has already animated the head. */
enum { ARENA_BASE = 1, ARENA_HEAD = 2, ARENA_MAX_TURRETS = 128, ARENA_MAX_ROCKETS = 48 };
typedef struct {
    int id, team, parts, level, sequence, body, base_body;
    float origin[3], yaw, pitch, base_yaw, health;
} ArenaTurret;

typedef struct {
    int id;
    float origin[3], pitch, yaw;
} ArenaRocket;

typedef struct {
    int count;
    ArenaTurret items[ARENA_MAX_TURRETS];
    int rocket_count;
    ArenaRocket rockets[ARENA_MAX_ROCKETS];
} ArenaTurrets;

static void Arena_AddTurret(ArenaTurrets *list, const cl_entity_t *e)
{
    static const struct { const char *path; int part, level; } models[] = {
        {"models/ls2/sentry_base1_v4.mdl", ARENA_BASE, 1},
        {"models/ls2/sentry_base2_v4.mdl", ARENA_BASE, 2},
        {"models/ls2/sentry_base_v3.mdl",  ARENA_BASE, 3},
        {"models/ls2/sentry1_v4.mdl", ARENA_HEAD, 1},
        {"models/ls2/sentry2_v4.mdl", ARENA_HEAD, 2},
        {"models/ls2/sentry3_v3.mdl", ARENA_HEAD, 3},
        {"models/ls2/sentry4_v3.mdl", ARENA_HEAD, 4},
    };
    if (!e->model || e->index <= 0 || (e->curstate.effects & EF_NODRAW) ||
        e->curstate.renderfx == kRenderFxHologram ||
        (e->curstate.rendermode != kRenderNormal && e->curstate.renderamt <= 0)) return;

    /* Match CHudLs2Build::AddEntity. A visible projectile can outlive
     * the watcher or enter view with its launcher outside the PVS. */
    if (!strcmp(e->model->name, "models/rpgrocket.mdl")) {
        if (list->rocket_count >= ARENA_MAX_ROCKETS) return;
        for (int i=0; i<3; ++i)
            if (!isfinite(e->origin[i]) || fabsf(e->origin[i]) > 65536.f) return;
        if (!isfinite(e->angles[0]) || !isfinite(e->angles[YAW])) return;
        ArenaRocket *r = &list->rockets[list->rocket_count++];
        r->id = e->index;
        memcpy(r->origin, e->origin, sizeof r->origin);
        r->pitch = e->angles[0];
        r->yaw = e->angles[YAW];
        return;
    }

    int part = 0, level = 0;
    for (size_t i = 0; i < sizeof(models) / sizeof(*models); ++i) {
        if (strcmp(e->model->name, models[i].path)) continue;
        part = models[i].part;
        level = models[i].level;
        break;
    }
    if (!part || !isfinite(e->angles[YAW])) return;
    float pos[3] = {e->origin[0], e->origin[1], e->origin[2] - (part == ARENA_HEAD ? 16 : 0)};
    if (!isfinite(pos[0]) || !isfinite(pos[1]) || !isfinite(pos[2])) return;
    const int team = (e->curstate.colormap & 255) ? 2 : 1;
    const float hp = fmaxf(0, fminf(1, (e->curstate.skin - 2) / 253.f));
    ArenaTurret *s = NULL;
    for (int i = 0; i < list->count; ++i) {
        ArenaTurret *other = &list->items[i];
        if (other->team != team || fabsf(other->origin[0] - pos[0]) > 1 ||
            fabsf(other->origin[1] - pos[1]) > 1 || fabsf(other->origin[2] - pos[2]) > 1) continue;
        s = other;
        break;
    }
    if (!s) {
        if (list->count >= ARENA_MAX_TURRETS) return;
        s = &list->items[list->count++];
        *s = (ArenaTurret){.id=e->index, .team=team, .level=level, .yaw=e->angles[YAW],
                           .base_yaw=e->angles[YAW], .health=hp};
    }
    if (!s->parts || part == ARENA_BASE) memcpy(s->origin, pos, sizeof(pos));
    s->parts |= part;
    s->health = fminf(s->health, hp);
    if (part == ARENA_BASE) {
        s->id = e->index;
        s->base_yaw = e->angles[YAW];
        s->base_body = e->curstate.body;
    } else {
        s->level = level;
        s->yaw = e->angles[YAW];
        s->pitch = e->curstate.controller[1] * (100.f / 255.f) - 50;
        s->sequence = e->curstate.sequence;
        s->body = e->curstate.body;
    }
}

/* TE_TRACER arrives before the visible list is rebuilt. Keep events until
 * this frame is serialized, even when the previous visible list was empty.
 * Only emit a trail for an actual visible head at the event's origin. */
typedef struct {
    float start[3], end[3];
    unsigned serial;
} ArenaTrail;
static ArenaTrail arena_trails[ARENA_MAX_TURRETS];
static int arena_trail_count;

void Arena_TurretTrail(const float *start, const float *end)
{
    static unsigned serial;
    if (arena_trail_count >= ARENA_MAX_TURRETS) return;
    for (int i=0; i<3; ++i)
        if (!isfinite(start[i]) || !isfinite(end[i]) ||
            fabsf(start[i]) > 65536.f || fabsf(end[i]) > 65536.f) return;
    ArenaTrail *trail=&arena_trails[arena_trail_count++];
    memcpy(trail->start,start,sizeof trail->start);
    memcpy(trail->end,end,sizeof trail->end);
    trail->serial=++serial;
}

/* Server sentry.muzzle is 20 units above the head, 36 above the plinth.
 * Coalesce a burst in a single frame to its last visible streak. */
static const ArenaTrail *Arena_TrailFor(const ArenaTurret *s, int count)
{
    if (!(s->parts & ARENA_HEAD)) return NULL;
    while (count>0) {
        const ArenaTrail *t=&arena_trails[--count];
        if (fabsf(t->start[0]-s->origin[0])<1 &&
            fabsf(t->start[1]-s->origin[1])<1 &&
            fabsf(t->start[2]-s->origin[2]-36)<1) return t;
    }
    return NULL;
}

static size_t Arena_EndPacket(char *frame, size_t cap, size_t used, const ArenaTurrets *list)
{
    int trails = arena_trail_count;
    arena_trail_count = 0;
    const char key[] = "],\"turrets\":[";
    if (used >= cap || cap - used < sizeof(key) + 2) return 0;
    memcpy(frame + used, key, sizeof(key)-1);
    used += sizeof(key)-1;
    for (int i = 0; list && i < list->count; ++i) {
        const ArenaTurret *s = &list->items[i];
        const ArenaTrail *trail=Arena_TrailFor(s,trails);
        char suffix[64]="";
        if (trail) snprintf(suffix,sizeof suffix,",%u,%.3f,%.3f,%.3f",
            trail->serial,trail->end[0],trail->end[1],trail->end[2]);
        int n = snprintf(frame + used, cap - used, "%s[%d,%d,%.2f,%.2f,%.2f,%.2f,%d,%.2f,%d,%.3f,%.2f,%d,%d,%d%s]",
            i ? "," : "", s->id, s->team, s->origin[0], s->origin[1], s->origin[2], s->yaw,
            s->level, s->pitch, s->sequence, s->health, s->base_yaw, s->parts, s->body, s->base_body, suffix);
        if (n < 0 || (size_t)n + 3 > cap - used) break;
        used += (size_t)n;
    }
    if (list && list->rocket_count) {
        const char rockets[] = "],\"rockets\":[";
        if (cap - used >= sizeof rockets + 2) {
            memcpy(frame + used, rockets, sizeof rockets - 1);
            used += sizeof rockets - 1;
            for (int i=0; i<list->rocket_count; ++i) {
                const ArenaRocket *r = &list->rockets[i];
                int n = snprintf(frame + used, cap - used, "%s[%d,%.2f,%.2f,%.2f,%.2f,%.2f]",
                    i ? "," : "", r->id, r->origin[0], r->origin[1], r->origin[2], r->pitch, r->yaw);
                if (n < 0 || (size_t)n + 3 > cap - used) break;
                used += (size_t)n;
            }
        }
    }
    memcpy(frame + used, "]}", 3);
    return used + 2;
}
