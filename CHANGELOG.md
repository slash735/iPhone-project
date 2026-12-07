# Changelog - BurgerCorp

Registro incremental de versiones del proyecto. Cada versión documenta qué se implementó, qué cambió y qué queda pendiente para la siguiente iteración.

---

## Versión 1.9 — Interfaz Arcade Clásica 2000s a Pantalla Completa y Dilemas Desactivados

### Implementado (Nuevo)
- **Layout clásico rojo/dorado a pantalla completa (`scenes/main/main.tscn` y `scenes/main/main.gd`):**
  - Escenario 2D ilustrado ocupando ~80% de la pantalla vertical del iPhone, con controles flotantes respetando el Safe Area.
  - **Pastilla superior flotante:** Barra compacta izquierda de Reputación/Riesgo + pastilla roja derecha con `Día X/30`, botón azul de Pausa/Play y botón verde de velocidad `1x/2x` (todos `>= 44×44 px`).
  - **Barra inferior estilo arcade:** Botón azul `MENU`, **4 botones circulares grandes** con anillos dorados/rojos y badges `!` de alerta crítica (**Granja**, **Planta**, **Local**, **Corp**), franja de aviso contextual y barra carmesí con moneda `$`, dinero + tendencia y contadores vivos propios de cada estación.
- **Interacción directa en pantalla completa para las 4 estaciones:**
  - **Restaurante (`restaurant_world_2d.gd` + `restaurant_station.gd`):** Escena 2D a pantalla completa con empleados caminando en 4 direcciones y Y-sort real; toca directamente un empleado, un puesto libre `+ CONTRATAR`, el mostrador `PIDE AQUI` (precio) o `LIMPIAR`.
  - **Granja (`farm_station.gd`):** 6 parcelas ilustradas a pantalla completa + camión ganadero, toggle `Acelerado` y compra rápida de alimento en el patio.
  - **Planta (`plant_station.gd`):** Operario táctil sobre la cinta animada, caja empacada, 4 lotes grandes de carne fresca/contaminada y pastillas rápidas `Turbo` y `Limpieza QC`.
  - **Corp HQ (`corporate_station.gd`):** Oficina ejecutiva a pantalla completa con 4 departamentos táctiles translúcidos y medidor de presión de inspección.
- **Dilemas emergentes tipo *Tropico* desactivados (`SimConfig.ENABLE_DILEMMAS = false`):**
  - Se deshabilitó la aparición de ventanas emergentes de decisiones de asesores durante la partida sin eliminar `DilemmaData`/`DilemmaManager` ni `mission_01.json`, dejándolo listo para reactivarlo fácilmente en futuras versiones.

### Aún pendiente
- Reactivar dilemas/decisiones tipo *Tropico* cuando se decida retomarlos (`ENABLE_DILEMMAS = true`).
- Fase 2 del sistema de personajes: extracción aditiva de poses extra (`walk`, `work`, `interact`, `carry`, `clean`, `alert`, `disabled`) desde las hojas fuente.

---

## Versión 1.8 — Fase 1: Sistema de Personajes 2D, Animación, Movimiento 4D y Y-Sort

### Implementado (Nuevo)
- **Máquina de estados y animación reutilizable (`core/characters/`):**
  - `core/characters/character_state_machine.gd`: 7 estados (`idle`, `walk`, `work`, `interact`, `carry`, `alert`, `disabled`), direcciones cardinales en 4 sentidos (`down`, `up`, `left`, `right`), reglas de prioridad y bloqueo automático de movimiento durante interacciones críticas (`INTERACT` / `WORK` bloqueante) y `DISABLED`.
  - `core/characters/character_sprite_library.gd`: Generador cacheado de `SpriteFrames` conectado a los assets existentes en `ArtAssets` sin renombrar, reemplazar ni eliminar ningún asset.
  - `core/characters/character_animator.gd`: Controlador de `AnimatedSprite2D` con pivote alineado a los pies (`y = 0`), escala normalizada por altura objetivo, fallback de nombres por dirección, preservación de `(frame, frame_progress)` al cambiar de dirección sin reinicios innecesarios, sombra de piso y animación secundaria caricaturesca estilo años 2000 (squash & stretch, paso rítmico, emotes `!`/`Zzz` y bandeja en `CARRY`).
- **Movimiento 4D, colisiones, profundidad Y y puntos de interacción (`scenes/characters/` y `scenes/world/`):**
  - `scenes/characters/character_controller_2d.gd`: `CharacterBody2D` con movimiento en 4 direcciones (soporta teclado WASD/flechas y navegación por toque/waypoints), colisiones contra props y bordes, ejecución de interacciones bloqueantes y sincronización con `SimulationEngine` (pausa `0x`, velocidad `2x` y dilemas).
  - `scenes/world/interaction_point.gd`: `Area2D` reutilizable con reserva de ocupación, estado objetivo, dirección de mirada, duración y bloqueo de movimiento.
  - `scenes/world/depth_prop_2d.gd`: `StaticBody2D` con origen en su base `Y` (mostrador y barandal) para ordenamiento por profundidad (`y_sort_enabled`).
- **Escenario piloto integrado (`scenes/stations/restaurant_world_2d.gd`):**
  - Mundo 2D `Node2D` con `y_sort_enabled = true` embebido en el Restaurante: mostrador central, barandal de fila, puntos `grill`, `register`, `pickup`, `clean` y `queue_0..2`, 3 empleados y clientes moviéndose en 4 direcciones (rodeando el mostrador para pasar delante y detrás con Y-sort real), más control táctil tocando el piso o puestos.

### Modificado respecto a v1.7
- `scenes/stations/restaurant_station.gd`: Sustituido el diorama estático por `RestaurantWorld2D` manteniendo intactos los puestos de empleados, Bottom Sheets y lógica de Misión 1.
- `core/sim_config.gd` y `project.godot`: Versión `1.8`, constantes de velocidad/altura normalizada de personajes y acciones de entrada (`move_up`, `move_down`, `move_left`, `move_right`, `interact`).

### Aún pendiente (Fases 2 y 3)
- **Fase 2:** Extracción aditiva de las poses extra en hojas fuente (`walk`, `work`, `interact`, `carry`, `clean`, `alert`, `disabled`) para ciclos multi-frame dedicados.
- **Fase 3:** Extensión de `CharacterController2D`, `InteractionPoint` y `DepthProp2D` a Granja, Planta y Corporativo.

---

## Versión 1.7 — Integración de Arte 2D Ilustrado Completo + Cache-Busting Safari iOS

### Implementado (Nuevo)
- **Procesamiento e integración del paquete visual (`res://assets/` — 4 fondos + 28 sprites PNG con transparencia optimizados en ~2.0 MB totales):**
  - `assets/ui/logo_burgercorp.png`: Pantalla inicial de bienvenida con el logo oficial **BURGERCORP - SABOR CORPORATIVO** antes de iniciar el reloj.
  - `assets/farm/`: Fondo ilustrado (`farm_bg.jpg`), 4 estados de parcela (`plot_empty`, `plot_crop`, `plot_crop_boosted`, `plot_dead`), vacas sanas y enfermas (`cow_healthy_1/2`, `cow_sick_1/2` con croma verde limpio) y botón rápido de camión ganadero (`truck_empty` / `truck_loaded`).
  - `assets/plant/`: Fondo ilustrado (`plant_bg.jpg`), carne fresca (`meat_fresh`), lote contaminado (`meat_contaminated`), caja *"CARNE AL 100%?"* (`box_packed`) y operario reactivo (`operator_normal` / `operator_alert`).
  - `assets/restaurant/`: Fondo ilustrado (`restaurant_bg.jpg`), empleados en 3 estados (`worker_happy`, `worker_star` Empleado del Mes, `worker_tired`) y clientes expresivos en fila (`customer_happy`, `customer_waiting`, `customer_angry`).
  - `assets/corporate/`: Fondo ilustrado de la oficina ejecutiva (`corporate_bg.jpg`).
  - `assets/advisors/`: Retratos ilustrados de **Lic. Rómulo (Finanzas)**, **Jefa de Planta** y **Toby (PR / Marketing)** en las tarjetas de dilemas.
- **Gestor central de texturas (`core/art_assets.gd`):** Carga perezosa con caché en memoria y helpers `draw_tex_fit` / `draw_tex_cover`.
- **Cache-busting automático en GitHub Pages (`.github/workflows/deploy-web.yml`):** Versiona `index.js?v=<commit>` y `mainPack: "index.pck?v=<commit>"` en cada build para que Safari en iPhone siempre cargue la nueva versión al instante.

### Modificado respecto a v1.6
- `scenes/stations/*.gd`, `scenes/main/main.gd` y `data/missions/mission_01.json`: Reemplazados dibujos geométricos provisionales por los sprites y fondos ilustrados reales manteniendo intactas la simulación de Misión 1, los Bottom Sheets y las alertas críticas.

---

## Versión 1.6 — Rediseño UI/UX Móvil: Bottom Sheets, HUD Dinámico, Iconografía Vectorial y Alertas Críticas

### Implementado (Nuevo)
- **Kit de Iconos Vectoriales Web/iOS (`ui/components/icon_badge.gd`):**
  - Iconografía 2D nítida dibujada en tiempo real para HUD, pestañas, acciones y asesores, evitando cuadros vacíos (`□`) por falta de fuentes emoji en WebAssembly / Safari iOS.
- **Menús tipo Bottom Sheet (`ui/components/bottom_sheet.gd`):**
  - Tarjetas desplegables animadas desde abajo estilo iOS con filas táctiles (`>= 62px`) que muestran **Ícono + Nombre + Efecto exacto + Costo**, cerrables tocando el fondo o el botón `X` (`44×44px`).
- **HUD Superior Fijo modernizado (`scenes/main/main.gd`):**
  - Dinero + tendencia por ciclo (`+$` verde / `-$` rojo), barra de **Reputación** con color dinámico (verde/amarillo/rojo), barra de **Riesgo Sanitario** con color dinámico, botones táctiles (`>= 44×44px`) de Pausa/Play, Velocidad `1x/2x` y **Misión actual** (abre Bottom Sheet con objetivo y progreso).
- **Barra de Navegación Inferior con alertas (`NavTabButton`):**
  - 4 pestañas grandes (`68px` altura) con íconos (**Granja**, **Planta**, **Local**, **Corp**) y **badge circular rojo (`!`)** cuando un recurso baja del `20%` o hay una crisis activa.
- **Acciones completas en Bottom Sheet por estación (`core/simulation_engine.gd` + `scenes/stations/*.gd`):**
  - **Granja:** Sembrar alimento, Alimento acelerado, Comprar ganado, **Enviar a planta**, Descansar tierra (+ talar bosque / comprar alimento).
  - **Planta:** Acelerar línea, **Limpieza / Control de calidad**, Descartar lote malo (+ procesar sano al toque / mezclar lote).
  - **Local:** Contratar personal, Ajustar precio (`-$0.50` / `+$0.50`), **Motivar equipo**, **Limpiar local**.
  - **Corp / HQ:** Campaña de Marketing, Relaciones Públicas / Control de daños, Lobbying / Acuerdo bajo la mesa (+ Auditoría global).
- **Tarjetas de Asesores estilo *Tropico* (`data/missions/mission_01.json` + `scenes/main/main.gd`):**
  - Textos cortos (máximo 2 líneas), retrato vectorial por rol y botones claros **Aceptar** / **Rechazar** con impacto exacto.

### Modificado respecto a v1.5
- Mantenida intacta la lógica de victoria/derrota de la **Misión 1**, el sistema de logros y la exportación Web single-threaded (`Godot 4.3-stable`).

---

## Versión 1.5 — Estaciones 2D Interactivas y Jugabilidad Táctil Directa

### Implementado (Nuevo)
- **Separación modular en 4 escenas 2D interactivas (`scenes/stations/`):**
  - `scenes/stations/farm_station.gd`: Tablero 3×2 de **6 parcelas dibujadas en 2D** (Bosque, Tierra libre, Cereal animado, Corral con vacas y Tierra árida). Tocar una parcela permite talar bosque, sembrar cereal, instalar corrales, dejar descansar el suelo o rehabilitar tierra árida, más toggle de **Aditivos Químicos** con efecto visual.
  - `scenes/stations/plant_station.gd`: **Banda transportadora 2D animada** con 4 lotes interactivos. Tocar lotes **SANOS** los procesa al instante (+16 combos); los lotes **ENFERMOS** parpadean en rojo y presentan decisión directa de 1 toque (**Descartar** vs **Mezclar igual**).
  - `scenes/stations/restaurant_station.gd`: **Diorama 2D del restaurante** con hamburguesas visibles en la parrilla, **fila animada de clientes** que cambian de expresión según satisfacción y **3 puestos táctiles de empleados** (contratar, regañar gratis o dar bono cuando se distraen con `Zzz!`), más control rápido de precio.
  - `scenes/stations/corporate_station.gd`: **Sala de juntas 2×2** con íconos vectoriales y 4 acciones ejecutivas directas (**TV/Redes ON-OFF**, **Limpieza Sanitaria**, **Lobby Político** y **Campaña Eco**) + termómetro de inspección.

### Modificado respecto a v1.4
- **Jugabilidad simplificada y más directa:** Eliminados menús/niveles abstractos tipo hoja de cálculo en favor de acciones táctiles con causa-efecto inmediato sobre el tablero 2D.
- `scenes/main/main.tscn` y `scenes/main/main.gd`: Eliminado `ScrollContainer` para que cada estación encaje completa en la pantalla del iPhone sin scroll; pestañas inferiores resaltan en rojo cuando hay lotes enfermos o empleados distraídos.
- `core/game_state.gd`, `core/simulation_engine.gd`, `core/sim_config.gd` y `core/achievement_manager.gd`: Modelo actualizado para parcelas, banda de lotes, energía/distracción de empleados y nuevo logro *"Nadie se Dará Cuenta"* al mezclar un lote enfermo.

### Aún pendiente (No incluido en v1.5)
- Arte 2D ilustrado/sprites reemplazando el dibujo vectorial procedural (sin tocar el motor).
- Pantalla de selección de capítulos (Misión 2, Misión 3...) y modo libre infinito.
- Persistencia local de progreso/logros y efectos de sonido + feedback háptico.

---

## Versión 1.4 — Hotfix de Compilación Godot 4.3 Headless y Exportación Web

### Corregido
- `core/sim_config.gd` y `scenes/main/main.gd`: Reemplazados constructores `PackedStringArray(...)` / `PackedFloat32Array(...)` en constantes por literales `const ...: Array = [...]` compatibles con el parser de constantes de Godot `4.3-stable`.
- `project.godot`: Habilitada compresión de texturas VRAM `textures/vram_compression/import_etc2_astc=true` y `import_s3tc_bptc=true` (requerida por Godot 4.3 al exportar Web con soporte móvil + escritorio).
- `.github/workflows/deploy-web.yml`: Añadida verificación automática en `pull_request` (compilación sin despliegue) y detección explícita de `SCRIPT ERROR:` en CI para validar antes de cada merge.

---

## Versión 1.3 — Exportación Web Single-Threaded (Safari iOS) + CI/CD a GitHub Pages

### Implementado (Nuevo)
- **Preset de exportación Web (`export_presets.cfg`):**
  - Configurado para **Godot 4.3+ single-threaded** (`variant/thread_support=false`, `variant/extensions_support=false`), evitando el requisito de `SharedArrayBuffer` / headers COOP-COEP para funcionar directo en Safari de iOS y GitHub Pages.
  - Incluye `include_filter="*.json"` para empaquetar `data/missions/mission_01.json` dentro de `index.pck`.
  - Canvas adaptativo (`html/canvas_resize_policy=2`), meta tags de iOS y prevención de zoom accidental por doble toque (`touch-action: manipulation`).
- **Despliegue automático en GitHub Pages (`.github/workflows/deploy-web.yml`):**
  - Workflow en GitHub Actions activado en cada push a `main` (y ejecución manual `workflow_dispatch`).
  - Descarga y cachea Godot `4.3-stable` headless + templates Web (`web_*.zip`), importa el proyecto, exporta la build Web en `build/web/` y la publica en `github-pages` con `actions/deploy-pages@v4`.

### Modificado respecto a v1.2
- `project.godot`: Añadido `renderer/rendering_method.web="gl_compatibility"` (WebGL 2.0 obligatorio para Web, manteniendo `"mobile"` para iOS nativo) y versión actualizada a `1.3`.
- `core/sim_config.gd`: `APP_VERSION` actualizado a `"1.3"`.
- `ui/components/safe_area_container.gd`: Ajuste de márgenes compactos cuando corre en navegador (`OS.has_feature("web")`) para evitar doble margen con las barras de Safari en iPhone.
- `.gitignore`: Añadido `build/` para no versionar artefactos de compilación local.

### Aún pendiente (No incluido en v1.3)
- Pantalla de selección de capítulos / campaña (Misión 2, Misión 3...).
- Extracción de las 4 estaciones a escenas independientes (`scenes/stations/*.tscn`) preparadas para arte 2D.
- Persistencia local de progreso de campaña y logros (`user://save.json`).
- Arte 2D, animaciones, feedback háptico de iOS y sonido.

---

## Versión 1.2 — Modo Historia por Misiones, Dilemas de Asesores y Logros

### Implementado (Nuevo)
- **Estructura de Campaña por Misiones tipo *Tropico*:**
  - `core/mission_config.gd`: `Resource` (`MissionConfig`) con cargador desde JSON que define estado inicial, modificadores de dificultad (`opex_multiplier`, `demand_multiplier`, `risk_multiplier`, `soil_degradation_multiplier`), modo de victoria (`reach_money_before_deadline` / `survive_days`), metas y pool de dilemas propios de la misión.
  - `data/missions/mission_01.json`: **Misión 1: El Primer Bocado** (alcanzar `$5,500` y `>= 55%` reputación antes del Día 30, con 4 dilemas propios).
- **Sistema de Asesores / Dilemas Emergentes:**
  - `core/dilemma_data.gd` y `core/dilemma_manager.gd`: Motor de eventos por día fijo o condición dinámica (salud del suelo, presión de inspección) con pausa automática de la simulación, aplicación de efectos y reanudación.
  - Modal `DilemmaOverlay` en `scenes/main/main.tscn` y `scenes/main/main.gd` con nombre/rol del asesor, descripción y botones de decisión con vista previa del impacto.
- **Sistema de Logros estilo consola (`AchievementManager`):**
  - `core/achievement_manager.gd`: Autoload desacoplado basado en señales de `SimulationEngine`, con 6 logros base para la Misión 1 y punto de integración listo para **Apple Game Center** (`game_center_id` y `_sync_to_game_center()`).
  - Indicador ligero de contador de logros en el HUD (`Logros X/6`) y notificación en el ticker + consola de Godot.

### Modificado respecto a v1.1
- **Nombre provisional actualizado a `BurgerCorp`** en `project.godot`, `core/sim_config.gd` y HUD.
- `core/game_state.gd`: Añadido contexto de misión (`mission_id`, `mission_title`, `mission_goal_text`, `max_days`) y método `apply_mission()`.
- `core/simulation_engine.gd`: Ahora carga misiones mediante `load_mission()` / `restart_current_mission()`, aplica los modificadores de dificultad del escenario, evalúa `DilemmaManager` y emite señales `player_action`, `dilemma_triggered` y `dilemma_resolved`.
- `scenes/main/main.gd`: Muestra banner de misión/meta activa en TopHUD y reinicia la misión actual al terminar.

### Aún pendiente (No incluido en v1.2)
- Pantalla de selección de capítulos / campaña (Misión 2, Misión 3...).
- Extracción de las 4 estaciones a escenas independientes (`scenes/stations/*.tscn`) preparadas para arte 2D.
- Persistencia local de progreso de campaña y logros (`user://save.json`).
- Arte 2D, animaciones, feedback háptico de iOS y sonido.

---

## Versión 1.1 — Vertical Slice: Motor de Simulación + Shell UI Portrait

### Implementado (Nuevo)
- **Configuración de proyecto Godot 4 (`project.godot`):**
  - Viewport vertical para iPhone (`540x960`), modo `canvas_items`, aspecto `expand`, orientación `portrait` y emulación táctil desde mouse.
  - Registro del Autoload `SimulationEngine`.
- **Arquitectura desacoplada (`core/`):**
  - `core/sim_config.gd`, `core/game_state.gd`, `core/simulation_engine.gd`: Motor económico diario de 4 estaciones interconectadas (`Granja -> Planta -> Restaurante -> Corporativo`), degradación de suelo, mermas por cuello de botella, riesgo sanitario y condiciones de Quiebra / Victoria.
- **UI Prototipo adaptable a iOS (`ui/` y `scenes/main/`):**
  - `ui/components/safe_area_container.gd` y `scenes/main/main.tscn/.gd`: Safe Area dinámico, TopHUD, 4 pestañas en zona de pulgar, alertas `!`, ticker de eventos y pantalla de fin de partida.
