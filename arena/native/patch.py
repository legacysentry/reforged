"""Install the Godot frontend callbacks into a disposable Waf source copy."""
import sys
import shutil
from pathlib import Path

engine = Path(sys.argv[1])
here = Path(__file__).parent
if engine.resolve() != (here / ".cache/xash3d-fwgs/engine").resolve():
    sys.exit("only the local build tree can be patched")


def replace(file, anchor, new):
    path = engine / file
    code = path.read_text()
    if code.count(anchor) != 1:
        sys.exit(f"LegacySentry engine API changed: {file}: {anchor!r}")
    path.write_text(code.replace(anchor, new))


def after(file, anchor, code):
    replace(file, anchor, anchor + "\n\t" + code)


# Only the adapter's window stays hidden. The original rendering pipeline
# still decides which entities and effects belong to a frame.
replace("platform/sdl2/vid_sdl2.c", "SDL_ShowWindow( host.hWnd );\n\tSDL_RaiseWindow( host.hWnd );",
        "/* Godot owns the foreground window. */")
shutil.copyfile(here / "arena.inc", engine / "client/arena.inc")
shutil.copyfile(here / "arena.h", engine / "client/arena.h")
shutil.copyfile(here / "sentry.h", engine / "client/arena_sentry.h")
shutil.copyfile(here / "pickups.h", engine / "client/arena_pickups.h")
shutil.copyfile(here / "portals.h", engine / "client/arena_portals.h")
shutil.copyfile(here / "buildings.h", engine / "client/arena_buildings.h")
for unit in ("cl_main.c", "cl_frame.c", "cl_view.c", "parse/cl_parse.c", "dll_int/cl_game.c"):
    after("client/" + unit, '#include "client.h"', '#include "arena.h"')
main = "client/cl_main.c"
after(main, '#include "ls2_update.h"', '#include "arena.inc"')
after(main, "Harness_Frame();", "Arena_Input();")
after(main, "Harness_ApplyMove( cmd );", "if( active ) Arena_Move( cmd );")
after(main, "// emit visible entities", "Arena_Begin();")
after(main, "// update the screen\n\tSCR_UpdateScreen ();", "Arena_Send();")
after("client/cl_frame.c", '#include "studio.h"', """
// Use the original rig's sequence labels, which vary by player model.
static int Arena_Pose(cl_entity_t *ent)
{
    if (!ent->model || ent->model->type != mod_studio) return 0;
    studiohdr_t *hdr = Mod_StudioExtradata(ent->model);
    int seq = ent->curstate.sequence;
    if (!hdr || seq < 0 || seq >= hdr->numseq) return 0;
    const mstudioseqdesc_t *sequences = (const mstudioseqdesc_t *)((byte *)hdr + hdr->seqindex);
    const char *label = sequences[seq].label;
    if (!Q_stricmp(label, "ref_aim_grenade") || !Q_stricmp(label, "crouch_aim_grenade")) return 3;
    if (!Q_stricmp(label, "ref_shoot_grenade") || !Q_stricmp(label, "crouch_shoot_grenade")) return 4;
    if (!Q_stricmp(label, "head_flinch")) return 2;
    return !Q_stricmp(label, "gut_flinch");
}
""")
after("client/cl_frame.c", "if( !ref.dllFuncs.R_AddEntity( ent, entityType ))\n\t\treturn false;",
      "if( entityType == ET_PLAYER ) Arena_Player( ent, Arena_Pose(ent) );\n\telse if( entityType == ET_NORMAL ) Arena_Entity( ent );\n\telse if( entityType == ET_TEMPENTITY ) Arena_Ghost( ent );")
after("client/cl_view.c", "clgame.dllFuncs.pfnCalcRefdef( &rp );", "Arena_Camera( rp.vieworg, rp.viewangles );")
after("client/parse/cl_parse.c", "Harness_UserMsg( clgame.msg[i].name, pbuf, iSize );",
      # Only Godot owns command input. The hidden palette would capture focus on a prompt.
      'Arena_Message( clgame.msg[i].name, pbuf, iSize );\n\tif( !Q_strcmp( clgame.msg[i].name, "LsPal" )) return;')
after("client/dll_int/cl_game.c", "int alpha = V_FadeAlpha( sf );", "Arena_Fade( alpha );")
after("client/parse/cl_parse.c", "cl.local.weaponsequence = iAnim;", "Arena_ViewAnimation( iAnim );")
after("client/parse/cl_parse.c", "MSG_ReadVec3Angles( msg, cl.viewangles );", "Arena_SetAngle();")
# The server includes the exact endpoints of visible sentry effects.
after("client/cl_tent.c", '#include "client.h"',
      "extern void Arena_Blast(const float *, float);\nextern void Arena_Impact(const float *);\nextern void Arena_TurretTrail(const float *, const float *);")
after("client/cl_tent.c", "R_TracerEffect( pos, pos2 );", "Arena_TurretTrail(pos, pos2);")
after("client/cl_tent.c", "R_BloodSprite( pos, color, modelIndex, decalIndex, scale );", "Arena_Impact(pos);")
after("client/cl_tent.c", "else R_BloodStream( pos, pos2, color, count );", "Arena_Impact(pos);")
after("client/cl_tent.c", "R_Explosion( pos, modelIndex, scale, frameRate, flags );",
      "Arena_Blast(pos, scale);")
