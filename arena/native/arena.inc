/* Included by cl_main.c in a private Xash build. The engine is the sole
 * owner of server state. Godot submits input to the usual usercmd pipeline. */
#include <arpa/inet.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <unistd.h>
#include <math.h>
#include "arena_sentry.h"
#include "arena_pickups.h"

static int arena_fd = -1;
static const char *arena_key;
static double arena_last;
static unsigned arena_buttons;
static float arena_pitch, arena_yaw;
static int arena_release;
static struct {
    ArenaTurrets turrets;
    ArenaPickups pickups;
    int teams[MAX_CLIENTS + 1], kills[MAX_CLIENTS + 1], deaths[MAX_CLIENTS + 1];
    qboolean team_menu, camera;
    vec3_t eye, angles;
    int last_killer, last_victim, death_seq;
    int armor, weapon, clip, shots, fade;
    int count;
    const cl_entity_t *visible[MAX_CLIENTS];
    int flash[MAX_CLIENTS];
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
    if (arena_fd < 0 || fcntl(arena_fd, F_SETFL, O_NONBLOCK) < 0 ||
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

static void Arena_Input( void )
{
    char buf[192], key[97];
    if (arena_fd < 0) Arena_Open();
    if (arena_release) { Key_Event(arena_release, false); arena_release = 0; }
    for (int i = 0; i < 64; ++i) {
        ssize_t n = recv(arena_fd, buf, sizeof(buf)-1, 0);
        if (n <= 0) break;
        buf[n] = '\0';
        unsigned buttons;
        int action;
        float pitch, yaw;
        if (sscanf(buf, "%96s %5u %f %f %3d", key, &buttons, &pitch, &yaw, &action) != 5 ||
            strcmp(key, arena_key) || !isfinite(pitch) || !isfinite(yaw)) continue;
        arena_last = host.realtime;
        if (action == 9) { Cbuf_AddText("disconnect\nquit\n"); return; }
        if (cls.state != ca_active || Q_stricmp(clgame.mapname, "de_dust2_2x2")) continue;
        arena_buttons = buttons;
        arena_pitch = bound(-89.f, pitch, 89.f);
        arena_yaw = fmodf(yaw, 360.f);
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
            if (sscanf(buf, "%*s %*u %*f %*f %*d %5u %5u %5u", &menu, &rev, &node) != 3 ||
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
        case 19: Cbuf_AddText("lastinv\n"); break;
        }
    }
    if (host.realtime - arena_last > 0.22) arena_buttons = 0;
    if (host.realtime - arena_last > 12) Cbuf_AddText("disconnect\nquit\n");
    if (cls.state == ca_disconnected) memset(&arena, 0, sizeof(arena));
}

static void Arena_Move( usercmd_t *cmd )
{
    if (Q_stricmp(clgame.mapname, "de_dust2_2x2") || host.realtime - arena_last > 0.22) return;
    unsigned b = arena_buttons;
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
                        IN_USE | IN_MOVELEFT | IN_MOVERIGHT | IN_RELOAD);
}

void Arena_Message( const char *name, const byte *p, int n )
{
    if (n < 1) return;
    int menu = !strcmp(name, "LsMenu");
    // Forward the original, chunked menu records separately from world snapshots.
    int buffs = !strcmp(name, "LsBuff");
    if (arena_fd >= 0 && n <= 256 && (menu || buffs || !strcmp(name, "LsToast"))) {
        static unsigned char serial[3];
        unsigned char packet[356];
        size_t len = strlen(arena_key);
        packet[0] = buffs ? 'B' : menu ? 'M' : 'T';
        memcpy(packet+1, arena_key, len);
        packet[len+1] = ++serial[buffs ? 2 : menu];
        memcpy(packet+len+2, p, n);
        send(arena_fd, packet, len+2+n, 0);
    }
    if (!strcmp(name, "DeathMsg") && n >= 2 && p[1] > 0 && p[1] <= MAX_CLIENTS) {
        arena.last_killer = p[0];
        arena.last_victim = p[1];
        arena.death_seq++;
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
    arena.count = arena.fade = arena.turrets.count = arena.pickups.count = 0;
    arena.camera = false;
}

void Arena_Entity( const cl_entity_t *ent ) {
    Arena_AddTurret(&arena.turrets, ent);
    Arena_AddPickup(&arena.pickups, ent);
}

void Arena_Player( const cl_entity_t *ent )
{
    if (ent->index < 1 || ent->index > MAX_CLIENTS || ent->index == cl.playernum+1 ||
        arena.count == MAX_CLIENTS || ent->curstate.effects & EF_NODRAW) return;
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
static void Arena_Send( void )
{
    static int prev_weapon, prev_clip;
    char frame[49152], map[64];
    Q_strncpy(map, clgame.mapname, sizeof(map));
    map[strspn(map, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-")] = 0;
    int id = bound(1, cl.playernum + 1, MAX_CLIENTS);
    qboolean active = cls.state == ca_active && arena.camera && !cl.background;
    frame_t *snapshot = &cl.frames[cl.parsecountmod];
    int weapon = snapshot->clientdata.m_iId;
    int clip = arena.clip, ammo = 0, reload = 0;
    if (weapon > 0 && weapon < MAX_LOCAL_WEAPONS && snapshot->weapondata[weapon].m_iId == weapon) {
        clip = snapshot->weapondata[weapon].m_iClip;
        ammo = snapshot->clientdata.vuser4[1];
        reload = snapshot->weapondata[weapon].m_fInReload;
    } else weapon = arena.weapon;
    if (active && weapon == prev_weapon && clip >= 0 && clip < prev_clip) arena.shots += prev_clip - clip;
    prev_weapon = weapon;
    prev_clip = clip;
    int used = snprintf(frame, sizeof(frame),
        "{\"key\":\"%s\",\"map\":\"%s\",\"state\":%d,\"active\":%s,\"team_menu\":%s,"
        "\"eye\":[%.3f,%.3f,%.3f],\"angles\":[%.3f,%.3f,%.3f],\"aim\":[%.3f,%.3f],"
        "\"hp\":%d,\"armor\":%d,\"clip\":%d,\"ammo\":%d,\"weapon\":%d,\"team\":%d,\"id\":%d,"
        "\"kills\":%d,\"deaths\":%d,\"dead\":%s,\"shots\":%d,\"reloading\":%s,"
        "\"last_killer\":%d,\"last_victim\":%d,\"death_seq\":%d,\"fade\":[%d,%d,%d,%d],\"players\":[",
        arena_key, map, cls.state, BOOLSTR(active), BOOLSTR(arena.team_menu),
        arena.eye[0], arena.eye[1], arena.eye[2], arena.angles[0], arena.angles[1], arena.angles[2],
        cl.viewangles[0], cl.viewangles[1], cl.local.health, arena.armor, clip, ammo, weapon,
        arena.teams[id], id, arena.kills[id], arena.deaths[id],
        BOOLSTR(!active || cl.local.health <= 0 || snapshot->clientdata.deadflag), arena.shots, BOOLSTR(reload),
        arena.last_killer, arena.last_victim, arena.death_seq,
        clgame.fade.fader, clgame.fade.fadeg, clgame.fade.fadeb, arena.fade);
    for (int i = 0; active && i < arena.count; i++) {
        const cl_entity_t *e = arena.visible[i];
        if (used < 0 || used >= sizeof(frame)) return;
        used += snprintf(frame+used, sizeof(frame)-used, "%s[%d,%d,%.3f,%.3f,%.3f,%.3f,%d,%d,%.2f,%s,%.2f,%.4f]",
            i ? "," : "", e->index, arena.teams[e->index], e->origin[0], e->origin[1],
            e->origin[2], e->angles[YAW], e->curstate.usehull == 1,
            e->curstate.sequence, (double)e->curstate.frame, BOOLSTR(arena.flash[i]),
            bound(-89.f, -3.f * remainderf(e->curstate.angles[PITCH], 360.f), 89.f),
            e->curstate.rendermode == kRenderTransTexture ? e->curstate.renderamt / 255.0 : 1.0);
    }
    if (used < 0 || used >= sizeof(frame)) return;
    size_t filled = Arena_AppendPickups(frame, sizeof(frame)-16000, used, active ? &arena.pickups : NULL);
    if (!filled) return;
    size_t bytes = Arena_EndPacket(frame, sizeof(frame), filled, active ? &arena.turrets : NULL);
    if (bytes) send(arena_fd, frame, bytes, 0);
}
#undef BOOLSTR
