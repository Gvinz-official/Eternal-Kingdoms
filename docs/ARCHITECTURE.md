# ETERNAL KINGDOMS — Архитектура

## 1. Технологии и ключевые решения

| Решение | Выбор | Причина |
|---|---|---|
| Движок | Godot **4.4+** (проверено на 4.8 stable) | требование ТЗ; `ResourceLoader.list_directory` требует 4.4 |
| Язык | GDScript со статической типизацией | требование ТЗ, ловит ошибки при импорте |
| Рендерер | GL Compatibility | 2D-игра, максимальная совместимость с Android и слабым железом |
| Базовое разрешение | 1280×720, stretch `canvas_items`, aspect `expand` | чёткий UI на любых экранах; поле центрируется кодом |
| Ориентация | sensor landscape | мобильные устройства |
| Сетка | собственная система координат (`GridManager`) | точный контроль клеток, заблокированных клеток и ввода без TileMap |
| Данные | Godot Resources (`.tres`) | редактируются в инспекторе, валидируются кодом и тестами |
| Локализация | CSV → TranslationServer | переключение языка на лету |
| Тесты | собственный минимальный раннер | без сторонних плагинов (требование ТЗ) |
| Графика | процедурные оригинальные заглушки (`PlaceholderArt`) | единый стиль и правильные пропорции до появления финальных ассетов |

## 2. Структура проекта

Соответствует разделу 13 мастер-документа. Дополнительно добавлены:

* `scripts/battle/` — контроллер боя и отрисовка поля;
* `scripts/units/` — сценарии юнитов (защитник, визуал);
* `scripts/ui/` — сценарии интерфейса;
* `resources/battlefields/` — темы местности (`BattlefieldTheme`);
* `tests/unit/` — автотесты, `tests/tools/` — утилиты (скриншоты);
* `CLAUDE.md` — мастер-документ проекта (инструкции для разработки).

Пустые папки из структуры ТЗ появятся с файлами соответствующих этапов.

## 3. Автозагрузки (autoload)

Только то, что действительно глобально:

| Autoload | Ответственность |
|---|---|
| `GameManager` | смена сцен (меню ↔ бой), язык, регистрация input-действий |
| `FactionManager` | загрузка каталога фракций, валидация, выбранная фракция |

`SaveManager`, `WorldMapManager`, `ProgressionManager`, `AudioManager` станут
autoload в своих этапах. Боевые менеджеры (`GridManager`, `UnitManager`,
`EnemyManager`, `WaveManager`, `CombatManager`, `ResourceManager`,
`BaseManager`) — **узлы сцены боя**, а не синглтоны: они живут ровно одно
сражение, их легко тестировать изолированно.

## 4. Сцена боя

```
Battle (Node2D, battle.gd, process: ALWAYS)      — координатор
├── Field (Node2D, process: PAUSABLE)            — всё, что останавливает пауза
│   ├── Background (BattlefieldBackground)      — местность из BattlefieldTheme
│   ├── Grid (GridManager)                       — клетки, занятость, ввод
│   │   └── Overlay (GridOverlay)                — подсветка, предпросмотр
│   └── Units (UnitManager, y-sort)              — защитники
└── HUD (BattleHud, CanvasLayer, process: ALWAYS) — карточки, сообщения, пауза
```

Поток размещения:

```
UnitCard.pressed → BattleHud.card_pressed → Battle.select_unit()
GridManager.cell_pressed → Battle.try_place_selected()
   → UnitManager.place_unit() → can_place() → instantiate UnitData.character_scene
   → GridManager.occupy() → unit_placed / placement_failed → HUD.show_message()
```

Принципы:

* **Данные / логика / интерфейс разделены.** `UnitData` — только данные;
  `UnitManager` / `GridManager` — правила; `GridOverlay`, `BattleHud`,
  `UnitCard` — только отображение и сигналы-намерения.
* `Battle` не содержит игровых правил — только связывает менеджеры.
  На Этапе 3 сюда добавится проверка `ResourceManager` перед `place_unit`.
* Занятость клеток всегда синхронна с живыми юнитами: клетка освобождается
  при смерти, при `remove_unit_at` и (страховка) при любом удалении узла.
* Пауза: `Battle` и `HUD` — ALWAYS, `Field` — PAUSABLE.

## 5. Ресурсы данных

| Тип | Файл скрипта | Экземпляры |
|---|---|---|
| `UnitData` | `scripts/core/unit_data.gd` | `resources/units/<faction>/*.tres` |
| `FactionData` | `scripts/core/faction_data.gd` | `resources/factions/*.tres` |
| `FactionCatalog` | `scripts/core/faction_catalog.gd` | `resources/factions/faction_catalog.tres` |
| `BattlefieldTheme` | `scripts/core/battlefield_theme.gd` | `resources/battlefields/*.tres` |

`EnemyData`, `WaveData`, `LevelData`, `TerritoryData`, `UpgradeData`
создаются в этапах, которые их используют (не заранее «пустыми»).

Правила:
* Текстовые поля содержат **ключи локализации**, не текст.
* У каждого типа есть `validate() -> PackedStringArray`; `FactionManager`
  сообщает об ошибках при загрузке, тест `test_game_data.gd` проверяет все ресурсы.
* `UnitData.attack_range` измеряется в клетках, `attack_speed` — атак в секунду.
* `UnitData.placeholder_tint` — цвет временной графики; не используется, когда задан `icon`/спрайты.
* Каталог фракций — явный список (стабильный порядок, работает в экспортированных сборках).

## 6. Временная графика

`PlaceholderArt` (статические функции рисования) используется и юнитами на
поле (`PlaceholderFigure`), и портретами карточек (`UnitPortrait`). Анимация
ожидания — твин трансформации (без перерисовки каждый кадр). При появлении
финальных ассетов `Visual` в сцене юнита заменяется на `AnimatedSprite2D`,
а в `UnitData.icon` назначается иконка — код логики не меняется.

## 7. Локализация

`localization/en.csv` (`keys,en`) и `localization/ru.csv` (`keys,ru`).
Godot импортирует их в `*.translation` (генерируются, в git не хранятся).
Элементы интерфейса получают ключи и переводятся автоматически; тексты,
формируемые кодом, обновляются по `NOTIFICATION_TRANSLATION_CHANGED`.

## 8. Тестирование

```bash
tests/run_tests.sh            # импорт + все тесты, падает при любой SCRIPT ERROR
tests/run_tests.sh grid       # только тесты, содержащие "grid"
```

Визуальная проверка (нужен дисплей; в CI — xvfb):

```bash
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tests/tools/capture_screenshots.gd
```

Скриншоты сохраняются в `tests/output/screenshots/` (не в git).

## 9. План развития архитектуры по этапам

| Этап | Новые элементы |
|---|---|
| 2. Бой | `EnemyData`, сцена врага, `EnemyManager`, `CombatManager` (урон, броня, крит), компоненты поведения (`RangedAttack`, ...), пул снарядов |
| 3. Экономика | `EconomyConfig` в `FactionData`, `ResourceManager` (общий интерфейс + конфигурация фракции), перезарядка карточек, сферы природы |
| 4. Волны | `WaveData`, `LevelData`, `WaveManager`, индикатор волн, победа/поражение |
| 5. Контент | 8 эльфов, 8 орков, способности, `BossController` (Орочий вождь), `BaseManager` (последняя защита) |
| 6. Карта | `TerritoryData`, `WorldMapManager`, `ProgressionManager`, `SaveManager` (ConfigFile, защита от повреждённых сохранений) |
| 7. Полировка | `AudioManager`, настройки качества, анимации UI, экспорт Android |
