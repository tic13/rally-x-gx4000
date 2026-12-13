# Lista de cambios del port Rally-X / New Rally-X (GX4000)

Resumen por versión (el detalle técnico de v35-v65 está en claude/glitch_filas_mapa_v35_v38.md).

## v78 (25/11/2026)
- Pantalla de prueba del arranque: línea "VERSION 78" debajo del título (s_bs_ver en main.asm: cambiarla en cada versión).
- La pantalla de prueba sale ahora por defecto (ARRANQUE = ORIGINAL). El bit 2 de P_DMA ahora significa "SIN pantalla de prueba", así que con una PicoGX ya grabada también sale, hasta que se ponga RAPIDO en el menú. VALORES DE FABRICA la deja activada.
- Probado en MAME en los dos juegos: arranque con la prueba y la versión, menú con ARRANQUE ORIGINAL y partida normal.

## v77 (12/11/2026)
- Puntuación máxima bien hecha: la rutina de la ROM que suma 10 puntos (RX #1DF5, NRX #210F) empieza ahora con jp ch_add (página 1): si la puntuación ya es 99.999.990 no suma nada. Antes (v73-v76) pg_score la corregía después, una vez por cuadro del motor, y en una partida real (SNA del usuario, cartucho de prueba) se vio un instante "00000001", el récord con basura (#8060 = 02 07 00 01...) y la puntuación final en 99.999.670. pg_score ya solo marca TAINT.
- La recreativa copia la puntuación al récord en cada suma una vez superado (#82D0 = 1), así que el récord queda también en 99.999.990 y se graba al volver a la demo (sin trucos).
- Probado en MAME en los dos juegos con el cartucho de prueba (puntuación puesta a 99.999.950 y una bandera): queda en 99.999.990, el récord igual y se graba en PERSIST. Cartuchos de prueba (SCORETEST) regenerados.
- Pendiente: el usuario vio el coche atravesar una pared al coger una bandera en diagonal (cartucho de prueba, ronda 254, INVENCIBLE); el SNA era de después y no lo reproduce.

## v76 (11/11/2026)
- Teclado del CPC 464+/6128+: ESPACIO pasa a ser el botón 1 (bit 5) y COPY el botón 2 (bit 4); antes estaban al revés que en el mando (el comentario ya decía ESPACIO = botón 1). Solo cambia algo en el modo MONEDA = BOTONES (COPY = moneda, ESPACIO = START1); en el juego los dos botones hacen humo. Probado en MAME con cpc6128p en los dos juegos.
- Recordatorio: el mando 2 comparte teclas en el CPC (fila 6: 6 arriba, 5 abajo, R izquierda, T derecha, F botón 1, G botón 2).

## v75 (11/11/2026)
- Opción nueva del menú MONEDA / COIN (fila 13; se guarda en la PicoGX, P_DMA bits 5-6; COINM #BBBE):
  - NORMAL (por defecto): botón del mando 1 sin crédito = moneda; hay que soltarlo y pulsar otra vez para START1 (COIN_HOLD #BBBF: la línea de moneda se mantiene 6 cuadros). Ahora mira los créditos (#8024) y no el estado, así que también va en la demo de New Rally-X (estado 1).
  - RAPIDO: un pulso = moneda + START1 (lo de la v74).
  - BOTONES: botón 2 (bit 4) de cualquier mando = moneda; botón 1 (bit 5) del mando 1 = START1, del mando 2 = START2.
  - En NORMAL y RAPIDO el botón del mando 2 sigue haciendo 2 monedas + START2.
- Menú: 16 opciones (grupos: filas 6-13, 15-18, 19-22); una sola nota abajo "*: AL ACABAR LA PARTIDA" y asterisco en COCHES*, NIVEL*, VIDA EXT.* (BONUS CAR* en inglés); GASOLINA pasa a "GAS INF." (INF. FUEL) con NO/SI, para que quepa la opción nueva (overlay #97F2 RX / #97E5 NRX, límite #9800).
- Probado en MAME los tres modos en los dos juegos con el mando 1 (moneda y START). Sin probar: START2 en modo BOTONES y en consola.

## v74 (11/11/2026)
- Un solo pulso del botón del mando 1 mete moneda y empieza la partida de 1 jugador (antes: un pulso para la moneda y otro para START). Si ya hay crédito (#8024 distinto de 0, común a los dos juegos) el pulso solo hace START1, como antes. En New Rally-X la demo usa el estado 1, así que ya no se mira el estado sino los créditos. Secuencia en seq2p con el bit 7 = 1 jugador: cuadros 1-5 moneda, 13-30 START1. El botón del mando 2 sigue haciendo 2 monedas + START2.
- Probado en MAME en los dos juegos: un pulso en la demo -> partida. Sin probar en consola.

## v73 (11/11/2026)
- Récord con trucos: si hay INVENCIBLE o GASOLINA infinita activados en cualquier momento de la partida, o se empezó en una ronda > 1, esa partida no graba récord (TAINT #BBBD: pg_score lo marca cada cuadro; ch_round lo recalcula al empezar la partida). En attract, save_work devuelve el récord anterior a la RAM de la recreativa en vez de grabarlo (salvo que aún no haya ninguno guardado: #FF). warm_reboot tampoco lo copia.
- Puntuación máxima: pg_score (página 1) vigila la casilla fija de las unidades (#30): si un acarreo del dígito de más peso llega a ella (desbordamiento de 99.999.990) deja la puntuación en 99.999.990 y, si no hay trucos, pone también ese valor como récord (se graba solo al volver a la demo).
- El overlay del menú pasa de la página 1 a la 31 (pause_menu la selecciona para copiarlo y vuelve a la página 1): ~2 KB libres en la página 1.
- Probado en MAME (END_AT=1) con y sin truco: sin truco se graba el récord forzado, con truco se queda el anterior; y con la suma de la ROM simulada en lua el desbordamiento deja el récord en 99.999.990. Menú y partida normal sin cambios. Sin probar en consola.

## v72 (11/11/2026)
- Quitada la escena final de la v71 (al volver a la demo se corrompían los sprites por hardware; con la renovación de créditos salía el texto sin sprites; en New Rally-X la demo corría un rato antes). El código (src/end.asm, página 31) queda en las fuentes sin enlazar.
- Ronda 255 por defecto: game over propio de la ROM (pantalla del récord si procede, se guarda en la PicoGX) y la recreativa sigue como siempre.
- Opción nueva del menú de pausa, VUELTA / LOOP (NO por defecto; se guarda en la PicoGX, P_DMA bit 4): al acabar la ronda 254 el juego sigue en la ronda 1 con otros colores (los componentes R,G,B de toda la paleta se permutan: 6 juegos de colores por vuelta; pal_lap en la página 1; LAP #BBB8 cuenta vueltas, LOOP #BBB9, PL_BUF #BBBA). Una partida nueva vuelve a los colores originales. Puntos, vidas y gasolina siguen.
- Panel de puntos: son 8 dígitos (máximo 99.999.990). Simulando la rutina de la ROM ($210F) sobre la RAM real: al pasar de 99.999.990 el dígito de más peso hace acarreo sobre la casilla fija de las unidades (se ve un 1 suelto) y la puntuación vuelve casi a 0; no se corrompe nada. No se ha visto llegar de verdad (haría falta una partida enorme).
- Menú: 15 opciones (VUELTA en la fila 17); el overlay queda en #97FE (RX) / #97F1 (NRX), límite #9800.
- Probado en MAME (END_AT=1) con LOOP=1: la ronda 255 pasa a ronda 1 con colores rotados y se sigue jugando, en los dos juegos; menú con la opción nueva. Sin probar en consola.

## v71 (7/11/2026)
- Ronda 255: el contador de ronda (un byte) daba la vuelta a 0 y el juego cargaba el "nivel 0" y se corrompía; el récord no se guardaba. Ahora, al empezar la ronda 255 (END_AT, por defecto 255) el parche ch_round llama a ch_end: pone END_FLAG=1, deja 1 vida y salta al "game over" propio de la ROM (RX #19B9, NRX #1BCD). Sale la pantalla del récord si procede (se guarda en la PicoGX como siempre) y la recreativa vuelve a su demo.
- Escena final (nueva, ORIGINAL, libre de derechos): al volver la recreativa a la demo (END_FLAG=1 y #8020=0), frame_work llama a end_run: copia el overlay de la página 31 del cartucho a #9000 (como el menú de pausa), lo ejecuta y restaura la pantalla. Un coche rojo propio (sprites ASIC 8-9) llega a un edificio con bandera (sprites 10-13), texto "FELICIDADES / 254 RONDAS COMPLETADAS / ULTIMA BANDERA: TUYA" (en inglés con IDIOMA=ENGLISH), melodía propia de 3 voces AY (Am-F-C-G, bucle) y "PULSA FUEGO" parpadeando. Pulsar fuego (tras >=100 cuadros, soltándolo antes) termina la escena; la recreativa sigue en la demo y la siguiente partida empieza en la ronda 1.
- Se oculta el radar (sprites 0-7, guardando sus MAG) y se cambian los colores de los sprites mientras dura la escena; al salir se restauran la paleta de sprites, el MAG del radar, se pone a cero el arte en los sprites 8-13 (si no, un bloque suelto asomaba en la demo) y se invalida spr_cache.
- Arte: tools/endart.py (genera build/endart.bin, 6 sprites 16x16 empaquetados 4 bits). Código: src/end.asm (página 31, overlay a #9000, 914 bytes de código + 768 de arte; límite #9800).
- Motor: termina en #B7B7 (límite #B7E0). pause_menu se parte en pause_menu + ov_restore (compartido con end_run). END_FLAG (#BBB8) se pone a 0 en el arranque.
- Probado (MAME, END_AT=1) en los dos juegos: game over -> (pantalla azul del récord con #82D0=1) -> escena -> fuego -> demo -> nueva partida; español e inglés. Sin probar en consola real; la melodía sólo se ha revisado en el código (no oída).
- Sin probar de extremo a extremo: completar de verdad la ronda 254 (END_AT=255 por defecto); el camino de código es el mismo que con END_AT=1.

## v70 (7/11/2026)
- Temblor del borde marcador/mapa en las pantallas de texto (récord de New Rally-X, pantallas entre rondas de Rally-X): la cola de irq_entry desactivaba interrupciones (DI) ~45 us (pops + comprobaciones de chain_arcade) antes de lanzar la IRQ de la recreativa; en esas pantallas el trabajo del cuadro acaba cerca de la línea 22 y retrasaba EV_A (v69: ~1,5 % de escrituras de SSCR en la línea 24; v68 ~0 por suerte de alineación).
- Arreglo: camino rápido sin DI: tras frame_work, si arc_di = 0 y #A181 = 1: pop af, ld sp,(save_sp) (vbl_busy aún puesto: un EV_VBL entra por .busy), push af, #A181 = 0 (lo primero que hace el manejador; EV_EXTRA ya no encadena una segunda), vbl_busy = 0, pop af, ei, jp #01F0. El camino lento (con DI + chain_arcade) queda para arc_di <> 0 o IRQ desactivada.
- Medido en ACE-DL (bot, pantalla del récord, ~2000 muestras): v70 todas en la línea 23 (caracteres 38-43); v69 ~1,5 % tarde (línea 24).
- LECCIÓN: con EI antes de limpiar vbl_busy, un EV_VBL que llega con la pila del motor aún en uso pisa save_sp (corrupción de #8020 en New Rally-X). Hay que pasar a la pila del juego ANTES de limpiar vbl_busy. arc_di NO sirve de guardia (el final de la IRQ del juego es un EI real, no RST #30).
- Motor: termina en #B790 (límite #B7E0).

## v69 (6/11/2026)
- Radar: bandera doble al empezar la partida (SNA del usuario, New Rally-X). Causa: al cambiar la lista de banderas (#8994) la nueva cae en la misma casilla 4x4 del radar que la de antes; el tile de la casilla (bandera) no cambia, la recreativa no la reescribe y el píxel viejo se queda. Arreglo: pg_flagsum (página 1, cada 8 cuadros) suma la lista; si cambia, se confirma en dos revisiones y #8250 = 0 (bandera cogida => no), se invalida la sombra del radar (128 casillas) y se redibuja todo. Reproducido en MAME moviendo una bandera de la lista (test/flagmove.lua): v68 deja un píxel de sobra, v69 no.
- Radar: update_dots ahora continúa donde se quedó (DOTS_RES #BBB5) si el radar entra en pantalla a mitad de pasada. Antes, con DOTS_ARM puesto, cada pasada volvía a empezar por el primer punto y nunca llegaba a pintar las banderas (se vio en Rally-X al forzar el repintado).
- Motor: read_joy2 (145 bytes) movida a la página 1 del cartucho; el motor termina en #B771 (límite #B7E0: quedan ~111 bytes). Comprobada la secuencia de 2 jugadores (moneda, moneda, START2) idéntica a la v68.
- Variables nuevas: FL_SUM #BBB6/#BBB7, DOTS_RES #BBB5.
- LECCIÓN: las variables nuevas del motor no están a cero al arrancar (RAM sin limpiar): validar su contenido (DOTS_RES basura -> cuelgue al empezar partida).

## v68 (6/11/2026)
- Radar: los coches rojos ya no desaparecen tras pararlos con humo y coger una bandera. Causa: un coche parado no cambia sus valores y su punto sólo se repintaba cuando cambiaba; al redibujar la recreativa una celda del radar (coger la bandera) se borraba el punto y no volvía. Ahora, si se redibuja una celda del radar (DOTS_ARM #BBF7), se repintan todos los puntos.
- Ceros: el 0 de las pantallas de texto (pantalla negra "PUSH START BUTTON / BONUS CAR FOR 20000 PTS" y las de bonus) era cuadrado; ahora es ovalado como en la recreativa (font4.py).
- Bandera doble en el radar: NO reproducida. Comprobado en MAME con un comprobador automático (flagchk.lua: ~7500 muestras en los dos juegos, píxeles de bandera = lista de banderas de la recreativa) sin ninguna diferencia. Pendiente de un SNA/vídeo del caso.
- Motor termina en #B7DF (límite #B7E0: queda 1 byte).
- ERROR MÍO CORREGIDO: en una primera v68 quité rf_restore creyendo que no se usaba; draw_row cae dentro de ella (fall-through) y deshace los RET que rf_setup parchea en copy_n/x/y/xy. Sin ella los dibujos de filas se corrompían: cuelgues, sprites raros y reinicios a los ~30 cuadros de empezar a jugar. Restaurada (con comentario en el código).
- CORRECCIÓN de la v67: dejar las interrupciones activadas hasta chain_arcade permitía que un evento del raster lanzara la interrupción del juego dentro de otra (cuelgue en la demo / sprites raros en WinAPE, AMSpiriT...). Ahora el DI vuelve, pero sólo en las últimas instrucciones (~15 us en vez de ~60 us). Medido en ACE-DL: SSCR cae en la línea 23 en el 99 % de los cuadros (antes de la v67: ~87 % en la pantalla de crédito); queda un ~1 % de retrasos. Mejora definitiva pendiente: sincronizar EV_A con HALT.

## v67 (5/11/2026)
- Temblor del borde marcador/mapa: el motor ya no hace DI al final del trabajo del cuadro (retrasaba la interrupción de la línea 22). Medido en ACE-DL: el cambio de scroll cae siempre en la línea 23.

## v66 (4/11/2026)
- Opción IDIOMA (ESPANOL / ENGLISH) en el menú de pausa, guardada en la PicoGX. El sonido apagado ya existía (SONIDO: CPU / DMA / APAGADO).

## v65 (3-4/11/2026)
- Pantalla de crédito de New Rally-X (columnas negras parpadeantes y lentitud al empezar): el motor sólo rellena/oscurece bordes cuando el centro de la pantalla es mapa de juego (pg_live).

## v64-v63
- "1ST/2ND/PTS" parpadeando en la pantalla de PUSH START; franja en la pantalla CAST de New Rally-X.

## v62-v61
- Fichas de pared sueltas al empezar la ronda 2 y fila superior errónea en la pausa de coche perdido.

## v60-v57
- Sin sonido tras la intro; flicker del rugido; dragón verde en New Rally-X; radar con sprites en el arranque; pantalla de arranque propia con pruebas reales (Asic, AY, Z80, RAM, 512K, PicoGX) y "POWERED BY DRAGON" con rugido.

## v56-v54
- REINICIAR en el menú; ARRANQUE RAPIDO/ORIGINAL; trucos (invencible, gasolina infinita, ronda inicial) y código de Namco.

## v53-v50
- Rellenado de filas y columnas de borde con la propia rutina de la ROM (adiós a los tiles sueltos), bloques negros del radar, rotación rápida fuera de juego.

## Antes de v50
- Ver claude/estado_port_gx4000.md (v4-v34) y claude/glitch_filas_mapa_v35_v38.md.
