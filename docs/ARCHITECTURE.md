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
* `scripts/ui/` — сценарии интерфейса (меню, выбор фракции, карта, выбор армии, HUD);
* `resources/battlefields/` — темы местности (`BattlefieldTheme`);
* `tests/unit/` — автотесты, `tests/tools/` — утилиты (скриншоты);
* `CLAUDE.md` — мастер-документ проекта (инструкции для разработки).

Пустые папки из структуры ТЗ появятся с файлами соответствующих этапов.

## 3. Автозагрузки (autoload)

Только то, что действительно глобально:

| Autoload | Ответственность |
|---|---|
| `ProgressionManager` | постоянный прогресс игрока: фракция, пройденные уровни, захваченные территории, открытые юниты, золото, знаки, язык; читает и пишет сохранение через `SaveManager` |
| `FactionManager` | загрузка каталога фракций, валидация, выбранная фракция |
| `WorldMapManager` | кампания (`campaign.tres`): статусы территорий, порядок уровней, доступность |
| `GameManager` | поток экранов (меню → фракция → карта → армия → бой → карта), язык, input-действия |

Порядок автозагрузок важен: `ProgressionManager` первым, чтобы `GameManager`
восстановил сохранённый язык и фракцию. `WorldMapManager` правил прогресса не
хранит — он спрашивает `ProgressionManager` (в тестах подставляется свой
экземпляр через поле `progression`). `AudioManager` станет autoload на Этапе 7. Боевые менеджеры (`GridManager`, `UnitManager`,
`EnemyManager`, `WaveManager`, `CombatManager`, `ResourceManager`,
`BaseManager`) — **узлы сцены боя**, а не синглтоны: они живут ровно одно
сражение, их легко тестировать изолированно.

## 4. Сцена боя

```
Battle (Node2D, battle.gd, process: ALWAYS)      — координатор
├── Field (Node2D, PAUSABLE, y-sort)             — всё, что останавливает пауза
│   ├── Background (BattlefieldBackground, z -10) — местность из BattlefieldTheme
│   ├── Grid (GridManager, z -5)                 — клетки, занятость, ввод
│   │   └── Overlay (GridOverlay)                — подсветка, предпросмотр
│   ├── Units (UnitManager, y-sort)              — защитники
│   ├── Enemies (EnemyManager, y-sort)           — враги
│   ├── Base (BaseManager, z 4)                  — последняя защита каждой линии (LastDefense ×5)
│   ├── Projectiles (Node2D, z 5)                — пулы снарядов
│   ├── Effects (Node2D, z 6)                    — пул визуальных эффектов (≤ 48 одновременно)
│   └── Pickups (PickupManager, z 10)            — сферы ресурса, сбор нажатием
├── Combat (CombatManager, PAUSABLE)             — реестры линий, урон, снаряды
├── Economy (PAUSABLE)
│   ├── Resources (ResourceManager)              — счёт боевого ресурса
│   ├── Deck (CardDeck)                          — перезарядка карточек
│   ├── Deployment                               — правило покупки юнита
│   └── SkyDrops (ResourceDropSpawner)           — сферы с неба
├── Waves (WaveManager, PAUSABLE)                — волны уровня по LevelData
├── DebugSpawner (только debug-сборки)           — клавиши 1–5: орк на линию
└── HUD (BattleHud, CanvasLayer, process: ALWAYS) — карточки, индикатор волн,
                                                    баннеры, пауза, экран итогов
```

Поток размещения:

```
UnitCard.pressed → BattleHud.card_pressed → Battle: Deployment.get_card_state()
   (перезарядка? хватает ресурса?) → Battle.select_unit()
GridManager.cell_pressed → Battle.try_place_selected() → Deployment.deploy():
   get_card_state → UnitManager.place_unit() (клетка) → только при успехе:
   ResourceManager.try_spend(cost) → CardDeck.start_cooldown()
   ошибки → deployment_failed / placement_failed → HUD.show_message()
```

Поток экономики:

```
ResourceDropSpawner (таймер из EconomyConfig) → PickupManager.spawn_sky_drop
ResourceProducer (компонент юнита, данные из UnitData) → resource_produced
   → UnitManager.resource_produced → Battle → PickupManager.spawn_produced
нажатие → PickupManager._unhandled_input (раньше сетки) → collect()
   → ResourceManager.add (ровно один раз) → сфера летит к счётчику HUD
EnemyManager.enemy_killed → Battle → add(reward × kill_reward_multiplier)
ResourceManager.amount_changed → HUD; HUD._process читает CardDeck/ResourceManager
```

Поток боя:

```
Combatant._ready → CombatManager.register (реестр команды и линии)
AttackBehavior (каждые 0.1 с) → _find_target():
    RangedAttack → CombatManager.find_enemy_target   (ближайший враг впереди, на поле)
    MeleeAttack  → CombatManager.find_blocking_defender (защитник вплотную)
кулдаун готов → _perform_attack():
    RangedAttack → CombatManager.fire_projectile → ObjectPool → Projectile
                   → find_projectile_hit (заметающая проверка) → deal_damage
    MeleeAttack  → CombatManager.deal_damage
deal_damage → mitigate(броня/магзащита) + крит → HealthComponent.take_damage
            → Combatant.notify_damaged (вспышка) → damage_dealt
HealthComponent.died → Combatant: стоп поведений, died → снятие с реестра,
                       освобождение клетки (UnitManager) → анимация → queue_free
Enemy: есть цель у атаки → стоит (ATTACKING), иначе идёт; x ≤ −10 → reached_base
```

Поток волн и итогов боя:

```
GameManager.start_battle(level) → current_level → Battle.level (или явная подмена в тестах)
Battle._ready → WaveManager.start(level) (только из IDLE; повторный старт = false)
WaveManager: PREPARING (delay_before) → big_wave_incoming → SPAWNING (расписание
   из WaveSpawnEntry: start_delay + i·interval, линия из lanes или случайная без повтора)
   → FIGHTING → все враги волны мертвы/удалены → следующая волна … → all_waves_completed
Enemy.reached_base → EnemyManager.enemy_reached_base → Battle → BaseManager.handle_enemy_at_base:
   защита линии READY → activate(): дух идёт вправо, true-урон всем врагам линии позади фронта
   защита ACTIVE и враг перед ней → её дело;  иначе → base_breached
Battle._finish(VICTORY|DEFEAT): один раз; WaveManager.stop(), ввод выключен,
   дерево на паузе, HUD.show_result(); пауза-меню и Esc больше не действуют
WaveManager._exit_tree → stop(): удаление сцены боя не засчитывается ни победой, ни поражением
```

Способности и эффекты (Этап 5):

```
CombatantData.abilities: Array[AbilityData]  — данные способностей
Combatant._ready: StatusEffects (всегда) + ability.create_component() для каждой
   → компоненты CombatantComponent с хуками:
     modify_payload(payload) — OnHitEffectAbility (замедление/оглушение), SplashAbility
     absorb_damage(amount)   — Shield
     PulseComponent (таймер) — HealAura, EffectAura, Summoner
     прочие                  — Regeneration, Enrage, Leap, Lifetime (у призванных)
AttackBehavior.make_payload: урон × множитель эффектов, затем modify_payload компонентов
CombatManager.resolve_hit: deal_damage (броня/магзащита → щит → здоровье → эффекты при
   попадании) + урон по площади; heal(); apply_effect(); find_in_area();
   summon_defender()/summon_enemy(); spawn_effect() (пул VisualEffect)
StatusEffects: множители move_speed / attack_speed / damage, бонус брони, оттенок фигуры;
   эффект с ends_with_source снимается, когда источник мёртв
```

Враги дальнего боя: `RangedAttack` выбирает цель по команде (`find_defender_target`
для врагов), снаряд летит влево и бьёт защитников. Защитники ближнего боя
(духи-волки) используют тот же `MeleeAttack`, что и враги.

Босс: `BossController ← Enemy`, данные `BossData ← EnemyData` + `BossPhaseData`.
Стадии входят по порогам здоровья (`phase_changed`), подкрепления вызываются через
`CombatManager.summon_enemy` и учитываются `WaveManager` (он считает всех врагов,
появившихся во время волны). `LastDefense` вместо убийства вызывает
`take_last_defense_hit()` (урон долей здоровья + отбрасывание, `Enemy.knock_back`).

Принципы:

* **Данные / логика / интерфейс разделены.** `UnitData` — только данные;
  `UnitManager` / `GridManager` — правила; `GridOverlay`, `BattleHud`,
  `UnitCard` — только отображение и сигналы-намерения.
* `Battle` не содержит игровых правил — только связывает менеджеры.
  Правила покупки — в `Deployment`, волн — в `WaveManager`, линии базы — в `BaseManager`.
* HUD читает `WaveManager` только для отображения и ничего в нём не меняет.
* Последняя защита наносит урон типа `true` (игнорирует броню и магзащиту);
  этот тип внутренний и не допускается в данных юнитов.
* Занятость клеток всегда синхронна с живыми юнитами: клетка освобождается
  при смерти, при `remove_unit_at` и (страховка) при любом удалении узла.
* Пауза: `Battle` и `HUD` — ALWAYS, `Field`, `Combat`, `Economy`, `Waves` — PAUSABLE.
* **Обнаружение целей — реестры линий, а не Area2D.** Сетка PvZ гарантирует,
  что юнит взаимодействует только со своей линией: поиск — проход по ≤ 9
  защитникам или нескольким врагам одной линии, раз в 0.1 с. Это дешевле и
  детерминированнее физики, а тесты не зависят от физического движка.
  Area2D понадобятся для эффектов по площади, не привязанных к линии.
* Координаты боя — x вдоль линии в локальной системе сетки (`CombatManager.lane_x`).
* Снаряды берутся из `ObjectPool` (по пулу на сцену снаряда).
* `AttackPayload` фиксирует параметры атаки в момент выстрела; ссылка на
  стрелка слабая (`WeakRef`), поэтому смерть стрелка ничего не ломает.

## 5. Ресурсы данных

| Тип | Файл скрипта | Экземпляры |
|---|---|---|
| `CombatantData` (база) | `scripts/core/combatant_data.gd` | — общие боевые поля |
| `UnitData` ← CombatantData | `scripts/core/unit_data.gd` | `resources/units/<faction>/*.tres` |
| `EnemyData` ← CombatantData | `scripts/core/enemy_data.gd` | `resources/enemies/<faction>/*.tres` |
| `FactionData` | `scripts/core/faction_data.gd` | `resources/factions/*.tres` |
| `FactionCatalog` | `scripts/core/faction_catalog.gd` | `resources/factions/faction_catalog.tres` |
| `BattlefieldTheme` | `scripts/core/battlefield_theme.gd` | `resources/battlefields/*.tres` |
| `EconomyConfig` | `scripts/economy/economy_config.gd` | `resources/factions/<faction>_economy.tres` |
| `WaveSpawnEntry` | `scripts/core/wave_spawn_entry.gd` | группа одинаковых врагов: count, start_delay, spawn_interval, lanes |
| `WaveData` | `scripts/core/wave_data.gd` | delay_before, is_big_wave, entries |
| `LevelData` | `scripts/core/level_data.gd` | `resources/levels/forest_edge/forest_edge_1..5.tres` |
| `StatusEffectData` | `scripts/combat/effects/status_effect_data.gd` | `resources/effects/*.tres` |
| `AbilityData` и наследники | `scripts/combat/abilities/*_data.gd` | вложены в ресурсы юнитов и врагов |
| `BossData` ← EnemyData, `BossPhaseData` | `scripts/bosses/` | `resources/enemies/orcs/bosses/orc_chieftain.tres` |

| `TerritoryData` | `scripts/progression/territory_data.gd` | вложены в `CampaignData` |
| `CampaignData` | `scripts/progression/campaign_data.gd` | `resources/territories/campaign.tres` |

`LevelData` хранит тип уровня (`normal`/`challenge`/`assault`/`boss`), награды
(`reward_gold`, `reward_marks`) и открываемые юниты (`unlock_units`).
`FactionData` — стартовые юниты (`starting_units`) и размер колоды (`deck_size`).
`TerritoryData` — владелец, местность, сложность, уровни, связи, награда за
захват, позиция на карте, флаги `starts_captured` и `coming_soon`. Статус
территории (`Locked`/`Available`/`InProgress`/`Captured`) не хранится, а
вычисляется `WorldMapManager` из прогресса: доступна территория, соседняя с
захваченной (связи двусторонние).

`UpgradeData` пока не создан: тратить золото и знаки не на что, это задача
следующего этапа (улучшения подразделений и базы).
Призванные юниты (дух-волк) лежат в `resources/units/elves/summons/` и не входят
в колоду фракции. Ближние орки используют общую сцену `orc_warrior.tscn`:
отличия — только в данных и способностях.

Общие боевые поля (`CombatantData`): здоровье, урон, скорость атаки, дальность
(в клетках), тип урона (`physical`/`magic`), шанс и множитель крита, броня,
магзащита, способность и список `abilities`, сцена, стиль/цвета/масштаб заглушки. `UnitData` добавляет
стоимость, перезарядку, роль и производство (`production_amount`,
`production_interval`, `first_production_delay`); `EnemyData` — скорость
(клеток/с), тип атаки, награду. `FactionData.enemies` — армия фракции как
противника, `FactionData.economy` — её боевая экономика.

Компоненты юнита наследуют `CombatantComponent` (`configure(stats)`,
`stop()`, хуки `modify_payload`, `absorb_damage`): `AttackBehavior` и его
наследники, `ResourceProducer`, `StatusEffects`, компоненты способностей.

Правила:
* Текстовые поля содержат **ключи локализации**, не текст.
* У каждого типа есть `validate() -> PackedStringArray`; `FactionManager`
  сообщает об ошибках при загрузке, тест `test_game_data.gd` проверяет все ресурсы.
* `UnitData.attack_range` измеряется в клетках, `attack_speed` — атак в секунду.
* `UnitData.placeholder_tint` — цвет временной графики; не используется, когда задан `icon`/спрайты.
* Каталог фракций — явный список (стабильный порядок, работает в экспортированных сборках).

## 5a. Прогрессия и сохранения

* `SaveManager` (`scripts/save/save_manager.gd`, RefCounted) — формат
  ConfigFile (`user://save.cfg`): `[meta]` версия и время, `[progress]`
  фракция, уровни, территории, юниты, золото, знаки, `[settings]` язык.
* Запись атомарная: во временный файл, затем переименование, — сбой посреди
  записи не портит прежнее сохранение.
* Повреждённый файл не роняет игру: он переименовывается в `save.cfg.corrupt`,
  игра начинается с чистого прогресса. Значения неверного типа, отрицательная
  валюта, неизвестные id юнитов отбрасываются при загрузке.
* `ProgressionManager.complete_level(level, campaign) -> RewardResult`:
  первая победа даёт полную награду и юнитов, повтор — 20 % золота
  (`REPLAY_GOLD_SHARE`), последняя победа на территории захватывает её,
  выдаёт награду за захват и открывает соседей.
* Бой записывает победу, только если уровень принадлежит кампании
  (`campaign.find_level(level_id) == level`); тестовые и отладочные бои
  прогресс не меняют.
* Тесты и инструмент скриншотов работают с отдельными файлами сохранения
  (`user://test_progress.cfg`, `user://screenshot_progress.cfg`) — сохранение
  игрока они не трогают.

## 6. Временная графика

Вся графика — оригинальная, рисуется кодом (примитивы CanvasItem), в стиле
Cartoon Dark Fantasy: чиби-пропорции, крупные выразительные глаза, чернильный
контур, градиент «светлый верх — тёмный низ», тень справа (свет сверху слева).

* `scripts/utilities/art/art_kit.gd` (`ArtKit`) — набор инструментов:
  фигуры в локальных координатах, градиенты, светотень через
  `Geometry2D.intersect_polygons`, контуры, свечение, глаза, рот, искры.
  Фигуры, которые нельзя триангулировать, пропускаются без ошибок.
* `elf_art.gd` (`ElfArt`) — 7 эльфов: мантии, головные уборы, посохи по ролям.
* `orc_art.gd` (`OrcArt`) — 8 орков и волчий наездник: броня, оружие, раскраска.
* `beast_art.gd` (`BeastArt`) — Страж Древней Рощи, дух-волк, боевой волк.
* `placeholder_art.gd` (`PlaceholderArt`) — единая точка входа
  (`draw_figure`, `draw_shadow`, `shadow_radius`): её используют юниты на поле
  (`PlaceholderFigure`), портреты карточек (`UnitPortrait` — крупный план
  верхней части фигуры), предпросмотр размещения и карточки фракций.

Окружение и интерфейс:
* `BattlefieldBackground` — лес за полем, трава с текстурой и цветами, роща
  эльфов (древнее дерево, руны линий, живой частокол), тропа орков (колеи,
  кости, знамёна, факелы), живая изгородь внизу.
* `MenuBackground` + `Fireflies` (анимированные светлячки, без состояния) +
  `TitleEmblem` (герб над названием) — меню, выбор фракции, выбор армии.
* `MapBackground` + `TerritoryNode` — рисованная карта кампании: море, берег,
  лес, холмы с тотемами, горы, река, изогнутые дороги, роза ветров; территории —
  гербовые щиты с лентой названия.
* `OrnamentFrame` — золотые уголки (и герб-ромб) поверх рамок панелей;
  добавляется последним дочерним узлом панели и не занимает места.
* Снаряды, сфера ресурса, духи последней защиты, полоса волн и шторка
  перезарядки нарисованы тем же набором `ArtKit`.

Всё рисуется один раз и перерисовывается только при изменении (кроме
светлячков в меню). Анимация юнитов — твины трансформации. При появлении
финальных ассетов `Visual` в сцене юнита заменяется на `AnimatedSprite2D`,
а в `UnitData.icon` назначается иконка — код логики не меняется.

Проверка графики: `tests/tools/art_sheet.gd` рисует всех персонажей крупно
на двух листах (`art_sheet_elves.png`, `art_sheet_orcs.png`).

## 7. Локализация

`localization/en.csv` (`keys,en`) и `localization/ru.csv` (`keys,ru`).
Godot импортирует их в `*.translation` (генерируются, в git не хранятся).
Элементы интерфейса получают ключи и переводятся автоматически; тексты,
формируемые кодом, обновляются по `NOTIFICATION_TRANSLATION_CHANGED`.

## 8. Тестирование

```bash
tests/run_tests.sh            # импорт + все тесты, падает при SCRIPT ERROR и утечках объектов
tests/run_tests.sh grid       # только тесты, содержащие "grid"
```

Визуальная проверка (нужен дисплей; в CI — xvfb):

```bash
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tests/tools/capture_screenshots.gd
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tests/tools/capture_screenshots.gd -- --scenario=content
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tests/tools/capture_screenshots.gd -- --scenario=campaign
```

Скриншоты сохраняются в `tests/output/screenshots/` (не в git).

Долгие бои в тестах ускоряются `TestCase.simulate(секунды, time_scale)`.

## 9. План развития архитектуры по этапам

| Этап | Новые элементы |
|---|---|
| 2. Бой ✅ | `CombatantData`/`EnemyData`, `Combatant`, `Enemy`, `EnemyManager`, `CombatManager`, `AttackBehavior`/`RangedAttack`/`MeleeAttack`, `Projectile` + `ObjectPool`, `HealthBar` |
| 3. Экономика ✅ | `EconomyConfig`, `ResourceManager`, `PickupManager` + `ResourcePickup` (пул), `ResourceDropSpawner`, `ResourceProducer`, `CardDeck`, `Deployment`, панель ресурса и состояния карточек |
| 4. Волны ✅ | `WaveSpawnEntry`/`WaveData`/`LevelData`, `WaveManager`, `BaseManager` + `LastDefense` (последняя защита перенесена сюда: от неё зависит поражение), `WaveProgressBar`, баннеры, экран итогов |
| 5. Контент ✅ | 8 эльфов, 8 орков, `AbilityData` + компоненты способностей, `StatusEffects`, `AreaBlastAttack`, двусторонние снаряды, `VisualEffect` (пул), `BossController` + `BossData` (Орочий вождь), полоса босса, уровни 1–5 |
| 6. Карта ✅ | `TerritoryData`/`CampaignData`, `WorldMapManager`, `ProgressionManager`, `SaveManager`, `RewardResult`, экраны выбора фракции, карты и армии, награды на экране победы |
| 7. Полировка | `AudioManager`, настройки качества, анимации UI, экспорт Android |
