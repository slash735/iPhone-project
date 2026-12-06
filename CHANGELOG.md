# Changelog - BurgerCorp

Registro incremental de versiones del proyecto. Cada versión documenta qué se implementó, qué cambió y qué queda pendiente para la siguiente iteración.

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
