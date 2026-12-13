#!/usr/bin/env python3
"""Manual of the GX4000 / CPC Plus port of Rally-X and New Rally-X.
Builds manual_es.pdf and manual_en.pdf from the texts below and the
illustrations in img/.
Usage: python3 make_manual.py [version]   (needs reportlab)"""
import os, sys
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_CENTER
from reportlab.platypus import (BaseDocTemplate, Frame, PageTemplate, Paragraph, Spacer,
                                Image, Table, TableStyle, PageBreak, KeepTogether)
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfbase.pdfmetrics import registerFontFamily

HERE = os.path.dirname(os.path.abspath(__file__))
IMG = os.path.join(HERE, 'img')
VERSION = sys.argv[1] if len(sys.argv) > 1 else 'v76'


def setup_fonts():
    candidates = [
        # Linux (DejaVu)
        ('/usr/share/fonts/truetype/dejavu/', 'DejaVuSans.ttf', 'DejaVuSans-Bold.ttf', 'DejaVuSans-Oblique.ttf', 'DejaVuSansMono.ttf'),
        # Windows (Arial + Consolas)
        (os.path.join(os.environ.get('WINDIR', r'C:\Windows'), 'Fonts'), 'arial.ttf', 'arialbd.ttf', 'ariali.ttf', 'consola.ttf'),
        # Windows (Calibri + Consolas)
        (os.path.join(os.environ.get('WINDIR', r'C:\Windows'), 'Fonts'), 'calibri.ttf', 'calibrib.ttf', 'calibrii.ttf', 'consola.ttf'),
        # macOS
        ('/Library/Fonts/', 'Arial.ttf', 'Arial Bold.ttf', 'Arial Italic.ttf', 'Courier New.ttf'),
    ]
    for folder, reg, bold, ital, mono in candidates:
        p_reg = os.path.join(folder, reg)
        p_bold = os.path.join(folder, bold)
        p_ital = os.path.join(folder, ital)
        p_mono = os.path.join(folder, mono)
        if os.path.isfile(p_reg) and os.path.isfile(p_bold) and os.path.isfile(p_ital):
            pdfmetrics.registerFont(TTFont('Sans', p_reg))
            pdfmetrics.registerFont(TTFont('Sans-Bold', p_bold))
            pdfmetrics.registerFont(TTFont('Sans-Oblique', p_ital))
            if os.path.isfile(p_mono):
                pdfmetrics.registerFont(TTFont('Mono', p_mono))
            registerFontFamily('Sans', normal='Sans', bold='Sans-Bold', italic='Sans-Oblique', boldItalic='Sans-Bold')
            return 'Sans', 'Sans-Bold', 'Sans-Oblique'

    # Fallback universal incluido en ReportLab
    return 'Helvetica', 'Helvetica-Bold', 'Helvetica-Oblique'


FONT_REG, FONT_BOLD, FONT_ITAL = setup_fonts()

INK = colors.HexColor('#1d2433')
ACCENT = colors.HexColor('#c8102e')      # arcade red
SOFT = colors.HexColor('#5a6478')
RULE = colors.HexColor('#d9dde5')
BAND = colors.HexColor('#f3f4f7')

S = {
    'title': ParagraphStyle('title', fontName=FONT_BOLD, fontSize=30, leading=36, textColor=INK, alignment=TA_CENTER),
    'subtitle': ParagraphStyle('subtitle', fontName=FONT_REG, fontSize=13, leading=18, textColor=SOFT, alignment=TA_CENTER),
    'h1': ParagraphStyle('h1', fontName=FONT_BOLD, fontSize=17, leading=22, textColor=ACCENT, spaceBefore=4, spaceAfter=8),
    'h2': ParagraphStyle('h2', fontName=FONT_BOLD, fontSize=12, leading=16, textColor=INK, spaceBefore=10, spaceAfter=4),
    'body': ParagraphStyle('body', fontName=FONT_REG, fontSize=9.6, leading=14, textColor=INK, spaceAfter=5),
    'bullet': ParagraphStyle('bullet', fontName=FONT_REG, fontSize=9.6, leading=14, textColor=INK, leftIndent=12,
                             bulletIndent=2, spaceAfter=2),
    'cap': ParagraphStyle('cap', fontName=FONT_ITAL, fontSize=8, leading=10, textColor=SOFT, alignment=TA_CENTER),
    'cell': ParagraphStyle('cell', fontName=FONT_REG, fontSize=8.6, leading=11.5, textColor=INK),
    'cellb': ParagraphStyle('cellb', fontName=FONT_BOLD, fontSize=8.6, leading=11.5, textColor=INK),
    'note': ParagraphStyle('note', fontName=FONT_REG, fontSize=8.6, leading=12, textColor=SOFT, spaceAfter=4),
    'missing': ParagraphStyle('missing', fontName=FONT_REG, fontSize=8.5, leading=11, textColor=SOFT, alignment=TA_CENTER),
}

# ---------------------------------------------------------------------------
# texts: T[key] = (spanish, english)
# ---------------------------------------------------------------------------
T = {
'doc_title': ('Rally-X y New Rally-X', 'Rally-X and New Rally-X'),
'doc_sub': ('para Amstrad GX4000 y CPC 464+/6128+<br/>Manual del cartucho',
            'for Amstrad GX4000 and CPC 464+/6128+<br/>Cartridge manual'),
'cover_note': ('Versión del cartucho: %s. Conversión para uso personal de las recreativas de Namco '
               '(Rally-X, 1980; New Rally-X, 1981). Las ilustraciones muestran las pantallas y opciones '
               'de esta versión.',
               'Cartridge version: %s. A personal-use conversion of the Namco arcade games '
               '(Rally-X, 1980; New Rally-X, 1981). The illustrations show the screens and options '
               'of this version.'),
'cap_rx': ('Rally-X', 'Rally-X'),
'cap_nrx': ('New Rally-X', 'New Rally-X'),

# --- start
'h_start': ('1. Puesta en marcha', '1. Getting started'),
'start_p1': ('Hay un cartucho para cada juego: <b>rallyx_gx4000.cpr</b> y <b>nrallyx_gx4000.cpr</b>. '
             'Funcionan en la GX4000 y en los CPC 464+ y 6128+ (con PicoGX o en un emulador con soporte '
             'de cartuchos Plus). Al encender sale una pantalla de arranque con pruebas del hardware y, '
             'después, la demostración de la recreativa.',
             'There is one cartridge per game: <b>rallyx_gx4000.cpr</b> and <b>nrallyx_gx4000.cpr</b>. '
             'They run on the GX4000 and on the CPC 464+ and 6128+ (with a PicoGX or in an emulator that '
             'supports Plus cartridges). At power-on a start-up screen with hardware tests appears, and '
             'then the arcade attract mode.'),
'start_p2': ('Con una <b>PicoGX</b> el cartucho guarda solo la configuración del menú y el récord. '
             'No hace falta hacer nada: se graba al salir del menú si has cambiado algo, y el récord '
             'al volver a la demostración después de una partida.',
             'With a <b>PicoGX</b> the cartridge saves the menu settings and the high score by itself. '
             'Nothing has to be done: the settings are written when you leave the menu after changing '
             'something, and the high score when the game returns to the attract mode after a game.'),

# --- controls
'h_ctrl': ('2. Controles', '2. Controls'),
'ctrl_head': (['', 'Mando 1', 'Mando 2', 'Teclado (464+/6128+)'],
              ['', 'Pad 1', 'Pad 2', 'Keyboard (464+/6128+)']),
'ctrl_rows': ([
    ['Conducir', 'Cruceta', 'Cruceta (2 jugadores)', 'Cursores'],
    ['Cortina de humo', 'Botón 1 o 2', 'Botón 1 o 2', 'ESPACIO o COPY'],
    ['Pausa y menú', 'Botón de pausa de la consola', '', 'P'],
    ['Moneda / empezar', 'Según la opción MONEDA (abajo)', '', 'ESPACIO = botón 1, COPY = botón 2'],
], [
    ['Drive', 'D-pad', 'D-pad (2 players)', 'Cursor keys'],
    ['Smoke screen', 'Button 1 or 2', 'Button 1 or 2', 'SPACE or COPY'],
    ['Pause and menu', 'Console pause button', '', 'P'],
    ['Coin / start', 'Depends on the COIN option (below)', '', 'SPACE = button 1, COPY = button 2'],
]),
'ctrl_kb2': ('En los CPC Plus el mando 2 comparte teclas: 6 arriba, 5 abajo, R izquierda, T derecha, '
             'F botón 1 y G botón 2. Pulsar esas teclas es como usar el mando 2.',
             'On the CPC Plus, pad 2 shares keys: 6 up, 5 down, R left, T right, F button 1 and G button 2. '
             'Pressing those keys is the same as using pad 2.'),
'h_coin': ('Meter moneda y empezar (opción MONEDA)', 'Inserting a coin and starting (COIN option)'),
'coin_head': (['Modo', '1 jugador', '2 jugadores'], ['Mode', '1 player', '2 players']),
'coin_rows': ([
    ['NORMAL (de serie)', 'Botón del mando 1: moneda. Se suelta y otro pulso: empezar.',
     'Botón del mando 2: mete dos monedas y empieza a dos jugadores.'],
    ['RAPIDO', 'Un solo pulso del mando 1 mete moneda y empieza.', 'Como en NORMAL.'],
    ['BOTONES', 'Botón 2 de cualquier mando: moneda. Botón 1 del mando 1: empezar.',
     'Dos monedas con el botón 2 y botón 1 del mando 2: empezar a dos.'],
], [
    ['NORMAL (default)', 'Pad 1 button: coin. Release it and press again: start.',
     'Pad 2 button: inserts two coins and starts a 2 player game.'],
    ['FAST', 'A single press on pad 1 inserts a coin and starts.', 'As in NORMAL.'],
    ['BUTTONS', 'Button 2 of either pad: coin. Pad 1 button 1: start.',
     'Two coins with button 2, then pad 2 button 1: start a 2 player game.'],
]),
'coin_note': ('Si ya hay crédito, el botón del mando 1 empieza directamente.',
              'If there is already a credit, the pad 1 button starts at once.'),

# --- gameplay
'h_play': ('3. Cómo se juega', '3. How to play'),
'play_p1': ('Conduces el coche azul por un laberinto mucho más grande que la pantalla. En cada ronda '
            'hay <b>diez banderas</b> amarillas: recógelas todas para pasar a la siguiente. Los coches '
            'rojos te persiguen y, si te tocan o chocas con una roca, pierdes un coche.',
            'You drive the blue car through a maze much larger than the screen. Each round has '
            '<b>ten yellow flags</b>: collect all of them to go to the next round. The red cars chase you, '
            'and if one touches you or you hit a rock, you lose a car.'),
'play_items': ([
    '<b>Puntos por bandera:</b> 100 la primera, 200 la segunda... hasta 1.000 la décima. Si pierdes un coche, la cuenta vuelve a 100.',
    '<b>Bandera especial (S):</b> desde que la coges, cada bandera siguiente vale el doble en esa ronda.',
    '<b>Gasolina:</b> la barra del marcador baja mientras conduces. Sin gasolina el coche va más lento y no echa humo. La que sobra al acabar la ronda se suma a la puntuación.',
    '<b>Cortina de humo:</b> el botón suelta humo detrás del coche. Los coches rojos que lo atraviesan se quedan girando un momento. Gasta mucha gasolina.',
    '<b>Rocas:</b> chocar con una cuesta un coche. A los coches rojos solo los aturden. No salen en el radar.',
    '<b>Radar</b> (columna de la derecha): banderas en amarillo, coches rojos en rojo y tu propio coche.',
    '<b>Ronda de desafío</b> (CHALLENGING STAGE): en la ronda 3 y luego cada cuatro rondas, los coches rojos no se mueven y puedes recoger banderas hasta que se acabe la gasolina. Las rocas y los coches parados siguen siendo peligrosos.',
    '<b>Coche extra:</b> según la opción VIDA EXT. del menú (20.000 puntos de serie).',
], [
    '<b>Flag points:</b> 100 for the first, 200 for the second... up to 1,000 for the tenth. If you lose a car, the count goes back to 100.',
    '<b>Special flag (S):</b> once you take it, each later flag in that round is worth double.',
    '<b>Fuel:</b> the gauge on the panel goes down as you drive. Out of fuel the car is slower and cannot lay smoke. The fuel left at the end of the round is added to your score.',
    '<b>Smoke screen:</b> the button leaves smoke behind the car. Red cars that drive into it spin for a moment. It uses a lot of fuel.',
    '<b>Rocks:</b> hitting one costs a car. Red cars are only stunned. Rocks are not shown on the radar.',
    '<b>Radar</b> (right column): flags in yellow, red cars in red and your own car.',
    '<b>Challenging stage:</b> in round 3 and then every fourth round, the red cars do not move and you can collect flags until the fuel runs out. Rocks and parked cars are still dangerous.',
    '<b>Extra car:</b> set by the BONUS CAR option of the menu (20,000 points by default).',
]),
'cap_play': ('Rally-X: banderas, coches rojos y radar', 'Rally-X: flags, red cars and radar'),
'cap_smoke': ('La cortina de humo detiene a los coches rojos', 'The smoke screen stops the red cars'),
'cap_instr': ('Rally-X: instrucciones de la demostración', 'Rally-X: attract mode instructions'),
'cap_credit': ('Pantalla de crédito (PUSH START BUTTON)', 'Credit screen (PUSH START BUTTON)'),

'h_nrx': ('4. Novedades de New Rally-X', '4. What is new in New Rally-X'),
'nrx_items': ([
    '<b>Bandera de la suerte (L):</b> da sus puntos más una bonificación según la gasolina que te queda, y la gasolina sigue donde estaba. En el radar parece una bandera normal.',
    '<b>Menos coches rojos</b> en las primeras rondas, laberintos con menos callejones sin salida y colores nuevos.',
    '<b>Segundo coche extra</b> (de serie a los 20.000 y a los 80.000 puntos) y música nueva.',
    'La pantalla <b>CAST</b> de la demostración presenta todos los elementos del juego.',
], [
    '<b>Lucky flag (L):</b> gives its points plus a bonus based on the fuel you have left, and the fuel stays where it was. On the radar it looks like a normal flag.',
    '<b>Fewer red cars</b> in the first rounds, mazes with fewer dead ends and new colours.',
    '<b>A second extra car</b> (by default at 20,000 and 80,000 points) and new music.',
    'The <b>CAST</b> screen of the attract mode presents every element of the game.',
]),
'cap_cast': ('New Rally-X: pantalla CAST', 'New Rally-X: CAST screen'),
'cap_nplay': ('New Rally-X en juego', 'New Rally-X in play'),

'h_two': ('5. Dos jugadores', '5. Two players'),
'two_p': ('Los jugadores se turnan, como en la recreativa: cuando uno pierde un coche juega el otro. '
          'Cada uno puede conducir con su mando (o los dos con el mismo, por turnos).',
          'Players take turns, as in the arcade: when one loses a car, the other plays. Each one can '
          'drive with his own pad (or both with the same pad, in turns).'),

# --- menu
'h_menu': ('6. Menú de pausa', '6. Pause menu'),
'menu_p1': ('Pulsa <b>pausa</b> (tecla P en los CPC Plus) en cualquier momento. El juego se detiene y sale '
            'el menú. Arriba y abajo eligen la opción; izquierda y derecha cambian el valor; el botón '
            'pasa al siguiente valor (en RONDA suma 10) o ejecuta la acción. CONTINUAR o volver a pulsar '
            'pausa vuelve al juego.',
            'Press <b>pause</b> (key P on the CPC Plus) at any time. The game stops and the menu appears. '
            'Up and down choose an option; left and right change its value; the button moves to the next '
            'value (in ROUND it adds 10) or runs the action. CONTINUE or pressing pause again returns to '
            'the game.'),
'cap_menu_es': ('Menú en español', 'Menu in Spanish'),
'cap_menu_en': ('Menú en inglés', 'Menu in English'),
'menu_head': (['Opción', 'Valores', 'Qué hace'], ['Option', 'Values', 'What it does']),
'menu_rows': ([
    ['COCHES*', 'según el nivel', 'Coches por partida.'],
    ['NIVEL*', 'FACIL / NORMAL / DIFICIL', 'Dificultad de la recreativa.'],
    ['VIDA EXT.*', 'según el nivel', 'Puntos para el coche extra (en New Rally-X, los dos).'],
    ['SONIDO', 'CPU / DMA / APAGADO', 'CPU: sonido normal. DMA: el chip del Plus reproduce el sonido. APAGADO: sin sonido.'],
    ['IA COCHES', 'MEJORADA / NORMAL', 'MEJORADA: los coches rojos piensan tan a menudo como en la recreativa. NORMAL: sin esa corrección.'],
    ['ARRANQUE', 'RAPIDO / ORIGINAL', 'ORIGINAL muestra también las pantallas de prueba de la ROM al encender.'],
    ['IDIOMA', 'ESPANOL / ENGLISH', 'Idioma del menú.'],
    ['MONEDA', 'NORMAL / RAPIDO / BOTONES', 'Cómo se mete moneda y se empieza (ver sección 2).'],
    ['INVENCIBLE', 'NO / SI', 'Truco: los coches rojos y las rocas no te hacen nada.'],
    ['GAS INF.', 'NO / SI', 'Truco: la gasolina no se acaba.'],
    ['RONDA', '1 a 254', 'Truco: ronda en la que empieza la partida.'],
    ['VUELTA', 'NO / SI', 'Después de la ronda 254 se sigue en la ronda 1 con otros colores (ver sección 7).'],
    ['VALORES DE FABRICA', 'acción', 'Interruptores de la recreativa, sonido, IA y arranque como vienen de serie.'],
    ['BORRAR RECORD', 'acción', 'Vuelve a poner el récord de serie.'],
    ['REINICIAR', 'acción', 'Reinicia la máquina conservando la configuración.'],
    ['CONTINUAR', 'acción', 'Vuelve al juego.'],
], [
    ['CARS*', 'depends on level', 'Cars per game.'],
    ['LEVEL*', 'EASY / NORMAL / HARD', 'Arcade difficulty.'],
    ['BONUS CAR*', 'depends on level', 'Points for the extra car (in New Rally-X, both of them).'],
    ['SOUND', 'CPU / DMA / OFF', 'CPU: normal sound. DMA: the Plus chip plays the sound. OFF: no sound.'],
    ['CAR AI', 'IMPROVED / NORMAL', 'IMPROVED: the red cars think as often as in the arcade. NORMAL: without that fix.'],
    ['BOOT', 'FAST / ORIGINAL', 'ORIGINAL also shows the ROM test screens at power-on.'],
    ['LANGUAGE', 'ESPANOL / ENGLISH', 'Language of the menu.'],
    ['COIN', 'NORMAL / FAST / BUTTONS', 'How coins are inserted and games started (see section 2).'],
    ['INVINCIBLE', 'NO / YES', 'Cheat: red cars and rocks do nothing to you.'],
    ['INF. FUEL', 'NO / YES', 'Cheat: the fuel never runs out.'],
    ['ROUND', '1 to 254', 'Cheat: round in which the game starts.'],
    ['LOOP', 'NO / YES', 'After round 254 the game goes on in round 1 with other colours (see section 7).'],
    ['FACTORY SETTINGS', 'action', 'Arcade switches, sound, AI and boot back to their defaults.'],
    ['CLEAR HIGH SCORE', 'action', 'Puts the default high score back.'],
    ['RESTART', 'action', 'Restarts the machine keeping the settings.'],
    ['CONTINUE', 'action', 'Back to the game.'],
]),
'menu_star': ('* Son los interruptores de la recreativa: se aplican al acabar la partida (la máquina se '
              'reinicia sola). Todas las opciones, salvo los trucos, se guardan en la PicoGX.',
              '* These are the arcade switches: they take effect when the game is over (the machine '
              'restarts by itself). Every option except the cheats is saved in the PicoGX.'),

# --- records
'h_rec': ('7. Récord, trucos y final', '7. High score, cheats and the end'),
'rec_items': ([
    '<b>Récord:</b> si superas el récord, al acabar la partida sale la pantalla del récord y queda guardado en la PicoGX.',
    '<b>Con trucos no hay récord:</b> si INVENCIBLE o GAS INF. estuvieron activados en algún momento de la partida, o empezaste en una ronda distinta de la 1, esa partida no graba récord. Quitar el truco antes de acabar no sirve.',
    '<b>Ronda 255:</b> el contador de rondas de la recreativa no llega más allá. Con VUELTA en NO, al acabar la ronda 254 la partida termina con su pantalla de fin y del récord, y la máquina sigue como siempre.',
    '<b>VUELTA en SI:</b> después de la ronda 254 se vuelve a la ronda 1 con los colores cambiados (seis juegos de colores que se van alternando en cada vuelta). Puntos, coches y gasolina se conservan. Una partida nueva vuelve a los colores originales.',
    '<b>Puntuación máxima:</b> el marcador tiene 8 cifras. Si llegas a 99.999.990 la puntuación se queda ahí y, sin trucos, se guarda como récord.',
], [
    '<b>High score:</b> if you beat the record, the high score screen appears when the game is over and the score is saved in the PicoGX.',
    '<b>No high score with cheats:</b> if INVINCIBLE or INF. FUEL were on at any moment of the game, or you started in a round other than 1, that game does not save a high score. Turning the cheat off before the end does not help.',
    '<b>Round 255:</b> the arcade round counter cannot go any further. With LOOP set to NO, the game ends after round 254 with its game over and high score screens, and the machine carries on as usual.',
    '<b>LOOP set to YES:</b> after round 254 the game goes back to round 1 with other colours (six colour sets that change on each lap). Score, cars and fuel are kept. A new game starts again with the original colours.',
    '<b>Maximum score:</b> the panel has 8 digits. If you reach 99,999,990 the score stays there and, without cheats, it is saved as the high score.',
]),
'cap_lap': ('Rally-X en la segunda vuelta (colores cambiados)', 'Rally-X on the second lap (colours changed)'),
'cap_nlap': ('New Rally-X en la segunda vuelta', 'New Rally-X on the second lap'),
'footer': ('Rally-X / New Rally-X para GX4000 · manual', 'Rally-X / New Rally-X for GX4000 · manual'),
}


def L(key, lang):
    v = T[key]
    return v[0] if lang == 'es' else v[1]


def img(name, width):
    from PIL import Image as PI
    p = os.path.join(IMG, name + '.png')
    if os.path.isfile(p):
        w, h = PI.open(p).size
        return Image(p, width=width, height=width * h / w)

    # Si falta la imagen en manual/img/, crea un recuadro de marcador limpio sin abortar
    box = Table([[Paragraph(f'[ {name}.png ]', S['missing'])]], colWidths=[width], rowHeights=[width * 0.78])
    box.setStyle(TableStyle([
        ('BOX', (0, 0), (-1, -1), 0.6, RULE),
        ('BACKGROUND', (0, 0), (-1, -1), BAND),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
    ]))
    return box


def figure(name, width, caption):
    return [img(name, width), Spacer(1, 2), Paragraph(caption, S['cap'])]


def pair(a, b, lang, width=82 * mm):
    """two screenshots side by side with captions"""
    cells = [[figure(a[0], width, L(a[1], lang)), figure(b[0], width, L(b[1], lang))]]
    t = Table(cells, colWidths=[width + 4 * mm, width + 4 * mm])
    t.setStyle(TableStyle([('VALIGN', (0, 0), (-1, -1), 'TOP'),
                           ('LEFTPADDING', (0, 0), (-1, -1), 2), ('RIGHTPADDING', (0, 0), (-1, -1), 2)]))
    return t


def table(head, rows, widths, first_bold=True):
    data = [[Paragraph(h, S['cellb']) for h in head]]
    for r in rows:
        data.append([Paragraph(c, S['cellb'] if (i == 0 and first_bold) else S['cell']) for i, c in enumerate(r)])
    t = Table(data, colWidths=widths, repeatRows=1)
    st = [('LINEBELOW', (0, 0), (-1, 0), 0.8, INK),
          ('LINEBELOW', (0, 1), (-1, -1), 0.3, RULE),
          ('VALIGN', (0, 0), (-1, -1), 'TOP'),
          ('TOPPADDING', (0, 0), (-1, -1), 3), ('BOTTOMPADDING', (0, 0), (-1, -1), 3)]
    for i in range(1, len(data)):
        if i % 2 == 0:
            st.append(('BACKGROUND', (0, i), (-1, i), BAND))
    t.setStyle(TableStyle(st))
    return t


def bullets(items):
    return [Paragraph(t, S['bullet'], bulletText='•') for t in items]


def build(lang):
    out = os.path.join(HERE, 'manual_%s.pdf' % lang)
    W, H = A4
    M = 18 * mm

    def deco(c, doc):
        c.saveState()
        if doc.page > 1:
            c.setStrokeColor(RULE)
            c.line(M, 14 * mm, W - M, 14 * mm)
            c.setFont(FONT_REG, 7.5)
            c.setFillColor(SOFT)
            c.drawString(M, 10 * mm, L('footer', lang) + ' · ' + VERSION)
            c.drawRightString(W - M, 10 * mm, str(doc.page))
        c.setFillColor(ACCENT)
        c.rect(0, H - 6 * mm, W, 6 * mm, stroke=0, fill=1)
        c.restoreState()

    doc = BaseDocTemplate(out, pagesize=A4, leftMargin=M, rightMargin=M, topMargin=16 * mm, bottomMargin=20 * mm,
                          title=L('doc_title', lang), author='')
    frame = Frame(M, 20 * mm, W - 2 * M, H - 36 * mm, id='f')
    doc.addPageTemplates([PageTemplate(id='p', frames=[frame], onPage=deco)])
    s = []
    # cover
    s += [Spacer(1, 22 * mm), Paragraph(L('doc_title', lang), S['title']), Spacer(1, 4 * mm),
          Paragraph(L('doc_sub', lang), S['subtitle']), Spacer(1, 12 * mm),
          pair(('rx_play', 'cap_rx'), ('nrx_play', 'cap_nrx'), lang), Spacer(1, 12 * mm),
          Paragraph(L('cover_note', lang) % VERSION, S['note']), PageBreak()]
    # 1 start
    s += [Paragraph(L('h_start', lang), S['h1']), Paragraph(L('start_p1', lang), S['body']),
          Paragraph(L('start_p2', lang), S['body'])]
    # 2 controls
    s += [Paragraph(L('h_ctrl', lang), S['h1']),
          table(L('ctrl_head', lang), L('ctrl_rows', lang), [32 * mm, 42 * mm, 36 * mm, 64 * mm]),
          Spacer(1, 4), Paragraph(L('ctrl_kb2', lang), S['note']),
          Paragraph(L('h_coin', lang), S['h2']),
          table(L('coin_head', lang), L('coin_rows', lang), [30 * mm, 72 * mm, 72 * mm]),
          Spacer(1, 4), Paragraph(L('coin_note', lang), S['note']),
          PageBreak()]
    # 3 gameplay
    s += [Paragraph(L('h_play', lang), S['h1']), Paragraph(L('play_p1', lang), S['body'])]
    s += bullets(L('play_items', lang))
    s += [Spacer(1, 6), pair(('rx_play', 'cap_play'), ('rx_smoke', 'cap_smoke'), lang, 74 * mm),
          Spacer(1, 4), pair(('rx_instr', 'cap_instr'), ('rx_credit', 'cap_credit'), lang, 58 * mm), PageBreak()]
    # 4 NRX + 5 two players
    s += [Paragraph(L('h_nrx', lang), S['h1'])]
    s += bullets(L('nrx_items', lang))
    s += [Spacer(1, 6), pair(('nrx_cast', 'cap_cast'), ('nrx_smoke', 'cap_nplay'), lang, 74 * mm)]
    s += [KeepTogether([Paragraph(L('h_two', lang), S['h1']), Paragraph(L('two_p', lang), S['body'])]),
          PageBreak()]
    # 6 menu
    s += [Paragraph(L('h_menu', lang), S['h1']), Paragraph(L('menu_p1', lang), S['body']),
          pair(('menu_es', 'cap_menu_es'), ('menu_en', 'cap_menu_en'), lang, 62 * mm), Spacer(1, 6),
          table(L('menu_head', lang), L('menu_rows', lang), [36 * mm, 46 * mm, 92 * mm]),
          Spacer(1, 4), Paragraph(L('menu_star', lang), S['note']), PageBreak()]
    # 7 records
    s += [Paragraph(L('h_rec', lang), S['h1'])]
    s += bullets(L('rec_items', lang))
    s += [Spacer(1, 8), pair(('rx_lap', 'cap_lap'), ('nrx_lap', 'cap_nlap'), lang)]
    doc.build(s)
    print('wrote', out)


if __name__ == '__main__':
    for lang in ('es', 'en'):
        build(lang)
