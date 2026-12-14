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
for unit in ("cl_main.c", "cl_frame.c", "cl_view.c", "parse/cl_parse.c", "dll_int/cl_game.c"):
    after("client/" + unit, '#include "client.h"', '#include "arena.h"')
main = "client/cl_main.c"
after(main, '#include "ls2_update.h"', '#include "arena.inc"')
after(main, "Harness_Frame();", "Arena_Input();")
after(main, "Harness_ApplyMove( cmd );", "if( active ) Arena_Move( cmd );")
after(main, "// emit visible entities", "Arena_Begin();")
after(main, "// update the screen\n\tSCR_UpdateScreen ();", "Arena_Send();")
after("client/cl_frame.c", "if( !ref.dllFuncs.R_AddEntity( ent, entityType ))\n\t\treturn false;",
      "if( entityType == ET_PLAYER ) Arena_Player( ent );\n\telse if( entityType == ET_NORMAL ) Arena_Entity( ent );")
after("client/cl_view.c", "clgame.dllFuncs.pfnCalcRefdef( &rp );", "Arena_Camera( rp.vieworg, rp.viewangles );")
after("client/parse/cl_parse.c", "Harness_UserMsg( clgame.msg[i].name, pbuf, iSize );",
      "Arena_Message( clgame.msg[i].name, pbuf, iSize );")
after("client/dll_int/cl_game.c", "int alpha = V_FadeAlpha( sf );", "Arena_Fade( alpha );")
