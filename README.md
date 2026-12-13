# Rally-X / New Rally-X for Amstrad GX4000 and CPC 464+/6128+

*(Español más abajo)*

A conversion of the Namco arcade games **Rally-X** (1980) and **New Rally-X**
(1981) to the Amstrad GX4000 and the CPC 464+/6128+, as a 512K cartridge.
The original Z80 program of the arcade runs on the console with a few patches;
a new engine copies its video RAM to the Plus screen (hardware scrolling, split
screen, hardware sprites, radar), converts the Namco sound to the AY chip and
adds a pause menu, PicoGX saving and more.

**This repository does not contain any ROM or cartridge image.** You need the
original arcade ROMs, which you must obtain legally yourself. The build script
reads them and produces the cartridge.

> Unofficial fan project, not affiliated with or endorsed by Bandai Namco.
> "Rally-X" and "New Rally-X" are trademarks of Bandai Namco Entertainment.
> Do not distribute ROMs or built cartridges (`.cpr`): they contain the
> original arcade program.

## Building

Requirements: Python 3 with Pillow (`pip install pillow`) and the
[sjasmplus](https://github.com/z00m128/sjasmplus) assembler (in the `PATH`, or
set the `SJASMPLUS` environment variable to its full path).

Unzip the MAME ROM set into a folder (one folder per game) and run:

    python3 tools/build.py <folder with the rallyx set>  rallyx
    python3 tools/build.py <folder with the nrallyx set> nrallyx

The result is `build/rallyx_gx4000.cpr` or `build/nrallyx_gx4000.cpr`.

Files used (MAME set names):

- `rallyx`: `1b`, `rallyxn.1e`, `rallyxn.1h`, `rallyxn.1k`, `8e`, `rx1-1.11n`,
  `rx1-6.8m`, `rx1-7.8p`
- `nrallyx`: `nrx_prg1.1d`, `nrx_prg2.1e`, `nrx_prg3.1k`, `nrx_prg4.1l`,
  `nrx_chg1.8e`, `nrx_chg2.8d`, `nrx1-1.11n`, `nrx1-7.8p`, `rx1-6.8m`

Build options (environment variable `EXTRA_DEFS`), for testing only:
`-DSCORETEST` (every game starts at 99,999,000 points), `-DEND_AT=n` (the end
of the game comes at the start of round n), `-DBOT` (test build for the ACE-DL
emulator API).

## Contents

- `src/` – the engine (sjasmplus Z80 assembly): `main.asm` (engine, page 1 code,
  start-up test), `menu.asm` (pause menu), `defs.asm`, `mapfast.asm` and
  `collfast.asm` (faster replacements of arcade routines), `end.asm` (an unused
  end scene, kept for reference).
- `tools/` – `build.py` (patches the arcade program, converts the graphics,
  assembles everything and writes the cartridge) and the graphics/sound helpers.
- `test/` – MAME Lua scripts and helpers used during development (paths are
  those of the development machine).
- `manual/make_manual.py` – generates the PDF manual (Spanish and English). The
  screenshots it uses (`manual/img/`) are not included: take them yourself in an
  emulator with the cartridges.
- `docs/` – change log and technical notes (in Spanish).

## Controls (short)

D-pad: drive · button 1 or 2: smoke screen · pause (P on the CPC Plus
keyboard): menu. Coins and start depend on the COIN option of the menu. The
full manual explains the game and every option.

## Acknowledgements

- **JOTD** ([jotd666/rally-x](https://github.com/jotd666/rally-x), the Amiga
  port of Rally-X): his commented Z80 disassembly of the arcade game helped us
  understand the original code and find the variables and routines patched by
  `build.py`. Nothing of it is copied in this repository.
- **MAME**, for the arcade and Amstrad Plus drivers and its debugger.
- **CPCWiki**, for the Amstrad Plus ASIC documentation.
- **Namco**, for the original games.

## Licence

The engine, tools and documentation in this repository are released under the
MIT licence (see `LICENSE`). This licence does not cover the Namco games, their
ROMs or their graphics.

---

# Rally-X / New Rally-X para Amstrad GX4000 y CPC 464+/6128+

Conversión de las recreativas de Namco **Rally-X** (1980) y **New Rally-X**
(1981) a la GX4000 y los CPC 464+/6128+, en un cartucho de 512K. El programa
Z80 original de la recreativa corre en la consola con unos pocos parches; un
motor nuevo copia su RAM de vídeo a la pantalla del Plus (scroll por hardware,
pantalla partida, sprites por hardware, radar), pasa el sonido de Namco al chip
AY y añade un menú de pausa, guardado en la PicoGX y más.

**Este repositorio no contiene ninguna ROM ni cartucho.** Hacen falta las ROMs
originales de la recreativa, que cada uno debe conseguir legalmente. El script
de compilación las lee y genera el cartucho.

> Proyecto no oficial de aficionados, sin relación con Bandai Namco ni
> aprobado por ella. "Rally-X" y "New Rally-X" son marcas de Bandai Namco
> Entertainment. No distribuyas ROMs ni cartuchos ya compilados (`.cpr`):
> llevan dentro el programa original de la recreativa.

## Compilar

Hace falta Python 3 con Pillow (`pip install pillow`) y el ensamblador
[sjasmplus](https://github.com/z00m128/sjasmplus) (en el `PATH`, o la variable
de entorno `SJASMPLUS` con su ruta completa).

Descomprime el conjunto de ROMs de MAME en una carpeta (una por juego) y ejecuta:

    python3 tools/build.py <carpeta con rallyx>  rallyx
    python3 tools/build.py <carpeta con nrallyx> nrallyx

Sale `build/rallyx_gx4000.cpr` o `build/nrallyx_gx4000.cpr`. Los ficheros que
usa de cada conjunto están en la lista de la parte en inglés.

Opciones de prueba (variable `EXTRA_DEFS`): `-DSCORETEST` (cada partida empieza
con 99.999.000 puntos), `-DEND_AT=n` (el final del juego llega al empezar la
ronda n), `-DBOT` (compilación de prueba para la API del emulador ACE-DL).

## Contenido

- `src/`: el motor en ensamblador Z80 (sjasmplus).
- `tools/`: `build.py` (parchea el programa de la recreativa, convierte los
  gráficos, ensambla y escribe el cartucho) y utilidades de gráficos y sonido.
- `test/`: scripts Lua de MAME y utilidades usadas durante el desarrollo.
- `manual/make_manual.py`: genera el manual en PDF (español e inglés). No
  incluye las capturas (`manual/img/`): hay que sacarlas con un emulador.
- `docs/`: lista de cambios y notas técnicas.

## Agradecimientos

- **JOTD** ([jotd666/rally-x](https://github.com/jotd666/rally-x), la conversión
  de Rally-X para Amiga): su desensamblado Z80 comentado de la recreativa nos
  ayudó a entender el código original y a localizar las variables y rutinas que
  parchea `build.py`. No se ha copiado nada de él en este repositorio.
- **MAME**, por los drivers de la recreativa y del Amstrad Plus y su depurador.
- **CPCWiki**, por la documentación del ASIC del Plus.
- **Namco**, por los juegos originales.

## Licencia

El motor, las herramientas y la documentación de este repositorio se publican
con licencia MIT (ver `LICENSE`). La licencia no cubre los juegos de Namco, sus
ROMs ni sus gráficos.
