# Titan Crashers en Godot (v242)

Proyecto Godot 4.7 (renderer Mobile). Escena principal: `partido.tscn` (partido jugable en el Campo). `vista_campo.tscn` = solo la vista con cuadros/s.

## Qué hay
- `scripts/sim/sim.gd`: la lógica del partido de la web (assets/sim/ball.js + data.js + match.js) pasada a GDScript tal cual: balón, pases, centros, tiros, giro antes de patear, remates de primera y en el aire, barridas, robos, IA por rol, porteros (colocación, estiradas, rebotes, salida, manotazo, saques), arco del súper tiro, tiempo extra. `scripts/sim/obj.gd`: objeto con propiedades libres como JS (las que valen null deben estar declaradas).
- `scripts/match_view.gd` + `partido.tscn`: titanes sobre la simulación, balón, anillo del controlado, cámara de la web, joystick y botones Tiro/Pase/Centro (también teclado: WASD + J/K/L), marcador y textos.
- `data/cards.json`: cartas (estadísticas) y plantillas sacadas de la web.
- `models/`: los 32 titanes (copiados de assets/models). `anims/`: animaciones por grupo (peq, med, gra, atl, extra, portero).
- `scripts/titan.gd`: titán = modelo + animaciones de su grupo; la cadera se reescala como en la web (k = reposo.y/100). Material igual al de la web y uniforme del equipo.
- `shaders/titan.gdshader`: material de titán (luz cielo/suelo + sol + volumen/brillo/contorno de luz.js + uniforme proyectado en la pose de reposo, guardada en CUSTOM0).
- `kits/`: máscaras de uniforme por titán (`tools/claude/godot/kitinfo.py`) y texturas de los 30 uniformes, local y visita (sacadas de la web).
- `arenas/campo.glb/.json`: el Campo sacado de la web ya armado (`tools/claude/godot/dump_arena.js` + `arena2glb.py`), con luces, cámara y titanes de ese instante.
- `scripts/arena.gd`: arena + luz igual a three.js (Lambert, cielo/suelo como emisión, sol con sombras, faroles por vértice) + capa de cine (`shaders/grade.gdshader`).
- `test_titan.tscn`, `test_match.tscn`: pruebas (sacan captura y se cierran).

## Cómo sacar otra arena de la web
1. Servir el repo (`python3 -m http.server 8765`) y abrir index.html en Chrome sin cabeza (playwright).
2. `save.testArena=N; save.settings.qauto=false; startMatch(makeOpponent())`, esperar ~40 s a que cargue el módulo de la arena.
3. Cargar `tools/claude/godot/dump_arena.js` y guardar `__dumpArena()` en un .json.
4. `python3 tools/claude/godot/arena2glb.py arena.json godot/arenas/<nombre>.glb godot/arenas/<nombre>.json`

## Pendiente
- Pasto del Campo un poco más verde/saturado que en la web (medir el valor de luz por pixel en la web y ajustar).
- Brillos de los faroles (sprites) no se ven; reja de vidrio y 2 objetos con shader propio saltados; rombos blancos sobre las gradas.
- Números en la espalda (las texturas de uniforme están sin número).
- Poderes/cartas (bomba, rayo, tornado...): falta (la lógica está en match.js updatePowers/castSpell; casi todo es visual).
- Animaciones: versión simple (correr/patear/barrida/portero). Falta portar libLoco/libEvents y gk2.js (secuencias del portero), festejos, zurdas en espejo.
- Efectos: chispas, polvo, estela, sonidos, música, público animado, red de la portería.
- Menús, en línea.
