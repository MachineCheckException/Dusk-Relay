# Dusk Relay

Original game, level, visual design, sound effects and Kontur implementation.
No commercial game IWAD, music, character art or original campaign is bundled.

## Engine references and adaptations

DoomGeneric, revision [e257a09527062bfb986b6e5e0780839b6cbd5b71](https://github.com/ozkl/doomgeneric/tree/e257a09527062bfb986b6e5e0780839b6cbd5b71).
The following routines were adapted to Kontur on 2026-12-28.

* [w_wad.c](https://github.com/ozkl/doomgeneric/blob/e257a09527062bfb986b6e5e0780839b6cbd5b71/doomgeneric/w_wad.c) to `src/wad.k`. The WAD directory uses checked little-endian reads, uppercase names, eight-byte hashing and index chains preserving reverse precedence.
* [r_main.c](https://github.com/ozkl/doomgeneric/blob/e257a09527062bfb986b6e5e0780839b6cbd5b71/doomgeneric/r_main.c) to `src/bsp.k`. Partition side and subsector lookup use floating-point coordinates with Y down and validated child indices.
* [i_video.c](https://github.com/ozkl/doomgeneric/blob/e257a09527062bfb986b6e5e0780839b6cbd5b71/doomgeneric/i_video.c) to `src/indexed.k`. A fixed RGB888 target and optional indexed framebuffer replace the generic bitfield output.
* [doomgeneric.h](https://github.com/ozkl/doomgeneric/blob/e257a09527062bfb986b6e5e0780839b6cbd5b71/doomgeneric/doomgeneric.h) and the SDL port informed the platform boundary. The new adapter has its own ABI, scancodes and mouse handling. No upstream engine binary is linked.

Copyright (C) 1993-1996 id Software, Inc.

Copyright (C) 2005-2014 Simon Howard

The adapted engine is free software under the GNU General Public License, version 2 or (at your option) any later version, without warranty. See `licenses/GPL-2.0.txt`. When sharing a binary, supply corresponding source, build scripts and notices.

## Palette

The 768-byte file `assets/base.lmp` is the [Freedoom base palette](https://github.com/freedoom/freedoom/blob/feecabe22fd1da73a149ca8abd2b0b82026347bf/lumps/playpal/playpal-base.lmp), revision `feecabe22fd1da73a149ca8abd2b0b82026347bf`. The map compiler embeds it as PLAYPAL. The palette generator executable and music are not included. See `licenses/Freedoom.txt` for credit and redistribution terms.

## Kontur

The build uses [Kontur](https://github.com/aamorous/kontur-lang/tree/7bdd6da19d1214eeeea2c17271dd0dd914fc2763) and its runtime. See `licenses/Kontur-NOTICE.txt` and `licenses/Apache-2.0.txt`.

## Platform

The Linux build uses the system SDL2 runtime.

The local macOS package contains unmodified SDL2 compatibility and SDL3 libraries apart from Mach-O load paths and ad hoc signatures. The respective license files are in the app's Resources folder.
