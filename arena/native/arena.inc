/* Included by cl_main.c in a private Xash build. The engine is the sole
 * owner of server state. Godot submits input to the usual usercmd pipeline. */
#if XASH_WIN32
// NET_Init initializes Winsock before the first client frame.
#include <winsock2.h>
static SOCKET arena_fd = INVALID_SOCKET;
#else
#include <arpa/inet.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <unistd.h>
#define INVALID_SOCKET (-1)
static int arena_fd = INVALID_SOCKET;
#endif
#include <math.h>
#include "arena_sentry.h"
#include "arena_pickups.h"
#include "arena_portals.h"
#include "arena_buildings.h"

static const char *arena_key;
static double arena_last;
static unsigned arena_buttons;
static float arena_pitch, arena_yaw;
static int arena_release;
static struct {
    unsigned look_id, anim_id, jump_changes, jump_down, secondary_tap;
    int anim;
    ArenaTurrets turrets;
    ArenaPickups pickups;
    ArenaPortals portals;
    ArenaBuildings buildings;
    char placement[256];
    int teams[MAX_CLIENTS + 1], kills[MAX_CLIENTS + 1], deaths[MAX_CLIENTS + 1];
    qboolean team_menu, camera;
    vec3_t eye, angles;
    int last_killer, last_victim, death_seq;
    int armor, weapon, clip, shots, fade;
    int count;
    const cl_entity_t *visible[MAX_CLIENTS];
    int flash[MAX_CLIENTS], pose[MAX_CLIENTS];
    int grenade_count, blast_count;
    vec3_t grenades[32], blasts[32];
    int grenade_ids[32];
    float scales[32];
    int impact_count;
    vec3_t impacts[32];
} arena;

static void Arena_Open( void )
{
    const char *port = getenv("ARENA_PORT");
    arena_key = getenv("ARENA_KEY");
    if (!port || !arena_key || strlen(arena_key) > 96 ||
        strspn(arena_key, "0123456789abcdefABCDEF") != strlen(arena_key))
        Sys_Error("Run with the Godot frontend");
    struct sockaddr_in dst = {
        .sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK),
        .sin_port = htons(atoi(port))
    };
    arena_fd = socket(AF_INET, SOCK_DGRAM, 0);
#if XASH_WIN32
    u_long nonblocking = 1;
    if (arena_fd == INVALID_SOCKET || ioctlsocket(arena_fd, FIONBIO, &nonblocking) != 0 ||
#else
    if (arena_fd == INVALID_SOCKET || fcntl(arena_fd, F_SETFL, O_NONBLOCK) < 0 ||
#endif
        connect(arena_fd, (struct sockaddr *)&dst, sizeof(dst)) < 0)
        Sys_Error("Cannot open local Godot socket");
    arena_last = host.realtime;
}

static void Arena_Key( int key )
{
    if (arena_release) Key_Event(arena_release, false);
    Key_Event(key, true);
    arena_release = key;
}

void Arena_ViewAnimation( int sequence )
{
    arena.anim = sequence;
    arena.anim_id++;
}

void Arena_SetAngle( void )
{
    // Don't overwrite a server camera turn with input from before a portal crossing.
    arena.look_id++;
    arena_pitch = remainderf(cl.viewangles[PITCH], 360.f);
    arena_yaw = cl.viewangles[YAW];
}

static void Arena_Input( void )
{
    char buf[320], key[97];
    if (arena_fd == INVALID_SOCKET) Arena_Open();
    if (arena_release) { Key_Event(arena_release, false); arena_release = 0; }
    for (int i = 0; i < 64; ++i) {
        int n = recv(arena_fd, buf, sizeof(buf)-1, 0);
        if (n <= 0) break;
        buf[n] = '\0';
        unsigned buttons, look_id;
        int action, offset=0;
        float pitch, yaw;
        if (sscanf(buf, "%96s %5u %f %f %u %3d%n", key, &buttons, &pitch, &yaw, &look_id, &action, &offset) != 6 ||
            strcmp(key, arena_key) || !isfinite(pitch) || !isfinite(yaw)) continue;
        arena_last = host.realtime;
        if (action == 9) { Cbuf_AddText("disconnect\nquit\n"); return; }
        if (cls.state != ca_active || Q_stricmp(clgame.mapname, "de_dust2_2x2")) continue;
        if ((buttons ^ arena_buttons) & IN_JUMP) arena.jump_changes++;
        if (!arena.placement[0] && (buttons & IN_ATTACK2) && !(arena_buttons & IN_ATTACK2))
            arena.secondary_tap = IN_ATTACK2;
        arena_buttons = buttons;
        if (look_id == arena.look_id) {
            arena_pitch = bound(-89.f, pitch, 89.f);
            arena_yaw = fmodf(yaw, 360.f);
        }
        switch (action) {
        case 1: case 2: case 3: {
            const int option = action == 3 ? 5 : action;
            if (arena.team_menu) Arena_Key('0' + option);
            else Cbuf_AddTextf("cmd jointeam %d\n", option);
            arena.team_menu = false;
            break;
        }
        case 10: Cbuf_AddText("ls2cmd run menu\n"); break;
        case 11: case 12: case 13: {
            unsigned menu, rev, node;
            if (sscanf(buf, "%*s %*u %*f %*f %*u %*d %5u %5u %5u", &menu, &rev, &node) != 3 ||
                !menu || menu > 65535 || rev > 65535 || node > 65535) break;
            if (action == 13) Cbuf_AddTextf("cmd ls2menu close %u\n", menu);
            else if (node) Cbuf_AddTextf("cmd ls2menu %s %u %u %u\n", action == 11 ? "sel" : "deny", menu, rev, node);
            break;
        }
        case 4: Cbuf_AddText("ls2cmd run guns\n"); break;
        case 5: Cbuf_AddText("cmd joinclass 5\n"); break;
        case 6: Cbuf_AddText("slot1\n"); break;
        case 14: Cbuf_AddText("slot2\n"); break;
        case 15: Cbuf_AddText("slot3\n"); break;
        case 16: Cbuf_AddText("slot4\n"); break;
        case 17: Cbuf_AddText("invprev\n"); break;
        case 18: Cbuf_AddText("invnext\n"); break;
        case 23: {
            unsigned volume;
            if (sscanf(buf+offset,"%3u",&volume)==1 && volume<=100)
                Cvar_SetValue("volume", 0.007f*volume);
            break;
        }
        case 22: {
            // Like pfnServerCmd, send one protocol line directly. No console parsing.
            if (buf[offset] != ' ') break;
            const char *line = buf+offset+1;
            if (strlen(line)>127 || strpbrk(line, "\r\n") ||
                (strncmp(line, "ls2say all ", 11) && strncmp(line, "ls2say team ", 12) &&
                 strncmp(line, "ls2cmd ", 7) && strncmp(line, "ls2input ", 9))) break;
            MSG_BeginClientCmd(&cls.netchan.message, clc_stringcmd);
            MSG_WriteString(&cls.netchan.message, line);
            break;
        }
        case 20: case 21: {
            if (!arena.placement[0] || !clgame.dllFuncs.pfnKey_Event) break;
            int button = action == 20 ? K_MOUSE1 : K_MOUSE2;
            const char *binding = action == 20 ? "+attack" : "+attack2";
            clgame.dllFuncs.pfnKey_Event(1, button, binding);
            clgame.dllFuncs.pfnKey_Event(0, button, binding);
            break;
        }
        case 19: Cbuf_AddText("lastinv\n"); break;
        }
    }
    if (host.realtime - arena_last > 0.22) {
        arena_buttons = arena.secondary_tap = arena.jump_changes = arena.jump_down = 0;
    }
    if (host.realtime - arena_last > 12) Cbuf_AddText("disconnect\nquit\n");
    if (cls.state == ca_disconnected) memset(&arena, 0, sizeof(arena));
}

static void Arena_Move( usercmd_t *cmd )
{
    if (Q_stricmp(clgame.mapname, "de_dust2_2x2") || host.realtime - arena_last > 0.22) return;
    // More than one Godot frame can arrive before this movement command.
    if (arena.jump_changes) {
        arena.jump_down ^= IN_JUMP;
        arena.jump_changes--;
    }
    unsigned b = (arena_buttons & ~IN_JUMP) | arena.jump_down | arena.secondary_tap;
    arena.secondary_tap = 0;
    if (arena.placement[0]) b &= ~(IN_ATTACK | IN_ATTACK2);
    cl.viewangles[PITCH] = cmd->viewangles[PITCH] = arena_pitch;
    cl.viewangles[YAW] = cmd->viewangles[YAW] = arena_yaw;
    int f = !!(b & IN_FORWARD) - !!(b & IN_BACK);
    int s = !!(b & IN_MOVERIGHT) - !!(b & IN_MOVELEFT);
    float speed = cl.local.maxspeed > 0 ? cl.local.maxspeed : 250.f;
    if (f && s) speed *= 0.70710678f;
    if (b & IN_RUN) speed *= 0.52f;
    cmd->forwardmove = speed * f;
    cmd->sidemove = speed * s;
    cmd->buttons = b & (IN_ATTACK | IN_JUMP | IN_DUCK | IN_FORWARD | IN_BACK |
                        IN_ATTACK2 | IN_USE | IN_MOVELEFT | IN_MOVERIGHT | IN_RELOAD | IN_SCORE);
}

// Capture names at the time of death, including players outside the camera.
static void Arena_SendDeath(const byte *p, int n)
{
    if (arena_fd == INVALID_SOCKET || n < 4 || p[0] > MAX_CLIENTS) return;
    const byte *end = memchr(p+3, 0, n-3);
    if (!end) return;
    byte packet[1 + 96 + 2*(3+255) + MAX_USERMSG_LENGTH];
    size_t used = 1 + strlen(arena_key);
    packet[0] = 'K';
    memcpy(packet+1, arena_key, used-1);
    for (int i=0; i<2; ++i) {
        int id = p[i];
        const char *name = id && id <= cl.maxclients ? cl.players[id-1].name : "";
        size_t len = strnlen(name, sizeof(cl.players[0].name));
        if (len > 255) len = 0;
        packet[used++] = id;
        packet[used++] = arena.teams[id];
        packet[used++] = len;
        memcpy(packet+used, name, len);
        used += len;
    }
    // Headshot byte and cause only. Ignore optional ReGameDLL extensions.
    size_t size = end - (p+2);
    if (size > MAX_USERMSG_LENGTH) return;
    memcpy(packet+used, p+2, size);
    send(arena_fd, (const char *)packet, used+size, 0);
}

void Arena_Message( const char *name, const byte *p, int n )
{
    if (n < 1) return;
    if (!strcmp(name, "LsBuild")) Arena_BuildingMessage(p, n);
    // All streams have independent sequence numbers and chunk boundaries.
    int kind = !strcmp(name, "LsDmg") && n == 5 ? 'D' : !strcmp(name, "LsMenu") ? 'M' : !strcmp(name, "LsToast") ? 'T' :
               !strcmp(name, "LsBuff") ? 'B' : !strcmp(name, "LsChat") ? 'C' :
               !strcmp(name, "LsPal") ? 'P' : 0;
    if (arena_fd != INVALID_SOCKET && n <= MAX_USERMSG_LENGTH && kind) {
        static unsigned char serial[256];
        unsigned char packet[MAX_USERMSG_LENGTH+100];
        size_t len = strlen(arena_key);
        packet[0] = kind;
        memcpy(packet+1, arena_key, len);
        packet[len+1] = ++serial[kind];
        memcpy(packet+len+2, p, n);
        send(arena_fd, (const char *)packet, len+2+n, 0);
    }
    if (!strcmp(name, "DeathMsg") && n >= 2 && p[1] > 0 && p[1] <= MAX_CLIENTS) {
        arena.last_killer = p[0];
        arena.last_victim = p[1];
        arena.death_seq++;
        Arena_SendDeath(p, n);
    }
    int id = p[0];
    if (!strcmp(name, "Battery") && n >= 2) arena.armor = p[0] | p[1] << 8;
    if (!strcmp(name, "VGUIMenu")) arena.team_menu = id == 2;
    if (!strcmp(name, "CurWeapon") && n >= 3 && p[0] && p[1] < MAX_LOCAL_WEAPONS) {
        arena.weapon = p[1]; arena.clip = (int8_t)p[2];
    }
    if (id < 1 || id > MAX_CLIENTS) return;
    if (!strcmp(name, "TeamInfo") && n >= 2) {
        arena.teams[id] = n >= 4 && !memcmp(p+1, "CT", 3) ? 2 :
                           n >= 11 && !memcmp(p+1, "TERRORIST", 10) ? 1 : 0;
        if (id == cl.playernum + 1 && arena.teams[id]) arena.team_menu = false;
    }
    if (!strcmp(name, "ScoreInfo") && n >= 5) {
        arena.kills[id] = (int16_t)(p[1] | p[2] << 8);
        arena.deaths[id] = (int16_t)(p[3] | p[4] << 8);
    }
}

static void Arena_Begin( void )
{
    arena.placement[0] = 0;
    arena.grenade_count = 0;
    arena.buildings.count = 0;
    arena.turrets.rocket_count = 0;
    if (cls.state != ca_active) Arena_ResetBuildings();
    arena.count = arena.fade = arena.turrets.count = arena.pickups.count = arena.portals.count = 0;
    arena.camera = false;
}

void Arena_Entity( const cl_entity_t *ent ) {
    if (ent->model && ent->index > 0 && !(ent->curstate.effects & EF_NODRAW) &&
        ent->curstate.movetype == MOVETYPE_BOUNCE && arena.grenade_count < 32 &&
        !strcmp(ent->model->name, "models/w_hegrenade.mdl")) {
        for (int i=0; i<3; ++i)
            if (!isfinite(ent->origin[i]) || fabsf(ent->origin[i]) > 65536.f) return;
        arena.grenade_ids[arena.grenade_count] = ent->index;
        VectorCopy(ent->origin, arena.grenades[arena.grenade_count]);
        arena.grenade_count++;
    }
    Arena_AddTurret(&arena.turrets, ent);
    Arena_AddPickup(&arena.pickups, ent);
    Arena_AddPortal(&arena.portals, ent);
    Arena_AddBuilding(&arena.buildings, ent);
}

// Mirror only the local placement ghost emitted by CHudLs2Place::CreateEntities.
void Arena_Ghost(const cl_entity_t *e)
{
    if (e->index || !e->model || e->curstate.renderfx != kRenderFxGlowShell ||
        e->curstate.rendermode != kRenderTransTexture || e->curstate.renderamt != 140) return;
    const char *models[] = {"models/ls2/lasermine.mdl", "models/ls2/dispenser.mdl",
                            "models/ls2/radar_v3.mdl", "models/ls2/sentry_base1_v4.mdl"};
    for (int i = 0; i < 3; i++)
        if (!isfinite(e->origin[i]) || !isfinite(e->angles[i])) return;
    for (int k = 0; k < 4; k++) {
        if (strcmp(e->model->name, models[k])) continue;
        snprintf(arena.placement, sizeof(arena.placement), "%d,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%d,%d,1",
                 e->curstate.rendercolor.g > e->curstate.rendercolor.r, k,
                 e->origin[0], e->origin[1], e->origin[2], e->angles[PITCH], e->angles[YAW],
                 e->curstate.skin, e->curstate.body, e->curstate.sequence);
        return;
    }
}

// Temporary effects arrive before Arena_Begin. Drain them once per sent frame.
void Arena_Blast(const float *point, float scale)
{
    if (arena.blast_count >= 32 || scale <= 0) return;
    for (int i=0; i<3; ++i)
        if (!isfinite(point[i]) || fabsf(point[i]) > 65536.f) return;
    arena.scales[arena.blast_count] = scale;
    VectorCopy(point, arena.blasts[arena.blast_count]);
    arena.blast_count++;
}

void Arena_Impact(const float *point)
{
    if (arena.impact_count>=32) return;
    for (int i=0; i<3; i++)
        if (!isfinite(point[i]) || fabsf(point[i])>65536.f) return;
    memcpy(arena.impacts[arena.impact_count++], point, sizeof(vec3_t));
}

void Arena_Player( const cl_entity_t *ent, int pose )
{
    if (ent->index < 1 || ent->index > MAX_CLIENTS || ent->index == cl.playernum+1 ||
        arena.count == MAX_CLIENTS || ent->curstate.effects & EF_NODRAW) return;
    arena.pose[arena.count] = pose;
    arena.flash[arena.count] = !!(ent->curstate.effects & EF_MUZZLEFLASH);
    arena.visible[arena.count++] = ent;
}

void Arena_Camera( const vec3_t eye, const vec3_t angles )
{
    if (arena.camera) return;
    VectorCopy(eye, arena.eye);
    VectorCopy(angles, arena.angles);
    arena.camera = true;
}

void Arena_Fade( int alpha ) { arena.fade = alpha; }

#define BOOLSTR(x) ((x) ? "true" : "false")
// Darwin limits UDP datagrams to 9216 bytes by default. Keep small frames
// unchanged. Split larger frames on loopback only, without altering server I/O.
static void Arena_SendFrame(const char *frame, size_t bytes)
{
    enum { CHUNK = 8000 };
    if (bytes <= CHUNK) {
        send(arena_fd, frame, bytes, 0);
        return;
    }
    static unsigned char serial;
    unsigned char packet[CHUNK + 100];
    size_t len = strlen(arena_key);
    packet[0] = 'F';
    memcpy(packet+1, arena_key, len);
    packet[len+1] = ++serial;
    packet[len+3] = (bytes + CHUNK - 1) / CHUNK;
    for (size_t pos=0; pos<bytes; pos+=CHUNK) {
        size_t n = bytes-pos < CHUNK ? bytes-pos : CHUNK;
        packet[len+2] = pos / CHUNK;
        memcpy(packet+len+4, frame+pos, n);
        if (send(arena_fd, (const char *)packet, len+4+n, 0) < 0) return;
    }
}

// One public scoreboard snapshot also supplies names for chat completion.
static void Arena_SendRoster(void)
{
    static double next;
    if (host.realtime < next) return;
    next = host.realtime + 0.25;
    unsigned char packet[4096];
    size_t used = strlen(arena_key)+1;
    packet[0] = 'N';
    memcpy(packet+1, arena_key, used-1);
    for (int i=0; i<cl.maxclients && i<MAX_CLIENTS; ++i) {
        const char *name = cl.players[i].name;
        size_t n = strnlen(name, sizeof(cl.players[i].name));
        if (!n || n>=sizeof(cl.players[i].name) || n>255 || used+n+9>sizeof(packet)) continue;
        int id = i+1;
        packet[used++] = id;
        packet[used++] = arena.teams[id];
        uint16_t stats[] = { (uint16_t)arena.kills[id], (uint16_t)arena.deaths[id], (uint16_t)cl.players[i].ping };
        for (int j=0; j<3; ++j) {
            packet[used++] = stats[j] & 255;
            packet[used++] = stats[j] >> 8;
        }
        packet[used++] = n;
        memcpy(packet+used, name, n);
        used += n;
    }
    send(arena_fd, (const char *)packet, used, 0);
}

static void Arena_Send( void )
{
    static int prev_weapon, prev_clip;
    char frame[64000], map[64];
    Q_strncpy(map, clgame.mapname, sizeof(map));
    map[strspn(map, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-")] = 0;
    int id = bound(1, cl.playernum + 1, MAX_CLIENTS);
    qboolean active = cls.state == ca_active && arena.camera && !cl.background;
    frame_t *snapshot = &cl.frames[cl.parsecountmod];
    int weapon = snapshot->clientdata.m_iId;
    int clip = arena.clip, ammo = 0, reload = 0, weapon_state = 0;
    float fov = active && cl.local.scr_fov > 0 ? cl.local.scr_fov : 90.f;
    if (weapon > 0 && weapon < MAX_LOCAL_WEAPONS && snapshot->weapondata[weapon].m_iId == weapon) {
        clip = snapshot->weapondata[weapon].m_iClip;
        ammo = snapshot->clientdata.vuser4[1];
        reload = snapshot->weapondata[weapon].m_fInReload;
        weapon_state = snapshot->weapondata[weapon].m_iWeaponState;
    } else weapon = arena.weapon;
    if (active && weapon == prev_weapon && clip >= 0 && clip < prev_clip) arena.shots += prev_clip - clip;
    prev_weapon = weapon;
    prev_clip = clip;
    int used = snprintf(frame, sizeof(frame),
        "{\"key\":\"%s\",\"map\":\"%s\",\"state\":%d,\"active\":%s,\"team_menu\":%s,"
        "\"eye\":[%.3f,%.3f,%.3f],\"angles\":[%.3f,%.3f,%.3f],\"aim\":[%.3f,%.3f],"
        "\"look_id\":%u,\"anim_id\":%u,\"anim\":%d,\"air_used\":%d,\"air_max\":%d,"
        "\"hp\":%d,\"armor\":%d,\"clip\":%d,\"ammo\":%d,\"weapon\":%d,\"weapon_state\":%d,\"fov\":%.2f,\"team\":%d,\"id\":%d,"
        "\"kills\":%d,\"deaths\":%d,\"dead\":%s,\"shots\":%d,\"reloading\":%s,"
        "\"last_killer\":%d,\"last_victim\":%d,\"death_seq\":%d,\"fade\":[%d,%d,%d,%d],\"placement\":[%s],\"impacts\":[",
        arena_key, map, cls.state, BOOLSTR(active), BOOLSTR(arena.team_menu),
        arena.eye[0], arena.eye[1], arena.eye[2], arena.angles[0], arena.angles[1], arena.angles[2],
        arena_pitch, arena_yaw, arena.look_id, arena.anim_id, arena.anim,
        (int)snapshot->clientdata.vuser1[1], (int)snapshot->clientdata.vuser1[2], cl.local.health, arena.armor, clip, ammo, weapon, weapon_state, fov,
        arena.teams[id], id, arena.kills[id], arena.deaths[id],
        BOOLSTR(!active || cl.local.health <= 0 || snapshot->clientdata.deadflag), arena.shots, BOOLSTR(reload),
        arena.last_killer, arena.last_victim, arena.death_seq,
        clgame.fade.fader, clgame.fade.fadeg, clgame.fade.fadeb, arena.fade, active ? arena.placement : "");
    int impacts = arena.impact_count;
    arena.impact_count = 0;
    for (int i=0; active && i<impacts; i++) {
        const float *p = arena.impacts[i];
        if (used < 0 || used >= sizeof(frame)) return;
        used += snprintf(frame+used, sizeof(frame)-used, "%s[%.2f,%.2f,%.2f]", i ? "," : "", p[0],p[1],p[2]);
    }
    if (used < 0 || used >= sizeof(frame)) return;
    int blasts = arena.blast_count;
    arena.blast_count = 0;
    used += snprintf(frame+used, sizeof(frame)-used, "],\"blasts\":[");
    for (int i=0; active && i<blasts; ++i) {
        const float *p = arena.blasts[i];
        if (used < 0 || used >= sizeof(frame)) return;
        used += snprintf(frame+used, sizeof(frame)-used, "%s[%.2f,%.2f,%.2f,%.1f]", i ? "," : "", p[0],p[1],p[2],arena.scales[i]);
    }
    if (used < 0 || used >= sizeof(frame)) return;
    used += snprintf(frame+used, sizeof(frame)-used, "],\"grenades\":[");
    for (int i=0; active && i<arena.grenade_count; ++i) {
        const float *p = arena.grenades[i];
        if (used < 0 || used >= sizeof(frame)) return;
        used += snprintf(frame+used, sizeof(frame)-used, "%s[%d,%.2f,%.2f,%.2f]", i ? "," : "", arena.grenade_ids[i],p[0],p[1],p[2]);
    }
    if (used < 0 || used >= sizeof(frame)) return;
    used += snprintf(frame+used, sizeof(frame)-used, "],\"players\":[");
    for (int i = 0; active && i < arena.count; i++) {
        const cl_entity_t *e = arena.visible[i];
        if (used < 0 || used >= sizeof(frame)) return;
        used += snprintf(frame+used, sizeof(frame)-used, "%s[%d,%d,%.3f,%.3f,%.3f,%.3f,%d,%d,%.2f,%s,%.2f,%.4f,%d,%.4f,%d,%d]",
            i ? "," : "", e->index, arena.teams[e->index], e->origin[0], e->origin[1],
            e->origin[2], e->angles[YAW], e->curstate.usehull == 1,
            e->curstate.sequence, (double)e->curstate.frame, BOOLSTR(arena.flash[i]),
            bound(-89.f, -3.f * remainderf(e->curstate.angles[PITCH], 360.f), 89.f),
            e->curstate.rendermode == kRenderTransTexture ? e->curstate.renderamt / 255.0 : 1.0,
            arena.pose[i] <= 2 ? arena.pose[i] : 0, e->curstate.animtime,
            e->curstate.fuser2 >= .5f, arena.pose[i] >= 3 ? arena.pose[i]-2 : 0);
    }
    if (used < 0 || used >= sizeof(frame)) return;
    size_t filled = Arena_AppendPickups(frame, sizeof(frame)-37144, used, active ? &arena.pickups : NULL);
    if (!filled) return;
    filled = Arena_AppendPortals(frame, sizeof(frame)-31000, filled, active ? &arena.portals : NULL);
    if (!filled) return;
    filled = Arena_AppendBuildings(frame, sizeof(frame)-19000, filled, active ? &arena.buildings : NULL);
    if (!filled) return;
    size_t bytes = Arena_EndPacket(frame, sizeof(frame), filled, active ? &arena.turrets : NULL);
    if (bytes) Arena_SendFrame(frame, bytes);
    if (active) Arena_SendRoster();
}
#undef BOOLSTR
