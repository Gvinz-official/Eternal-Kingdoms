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
| `AudioManager` | музыка и звуки: шины Music/SFX, пул плееров, громкость из настроек, щелчок всех кнопок |
| `UiMotion` | анимации интерфейса: проявление экрана после смены сцены, отклик кнопок, `pop_in` для панелей |
| `GameManager` | поток экранов (меню → фракция → карта → армия/улучшения → бой → карта), язык, полноэкранный режим, input-действия |

Порядок автозагрузок важен: `ProgressionManager` первым, чтобы `GameManager`
восстановил сохранённый язык и фракцию. `WorldMapManager` правил прогресса не
хранит — он спрашивает `ProgressionManager` (в тестах подставляется свой
экземпляр через поле `progression`). `AudioManager` и `UiMotion` стоят перед
`GameManager`: он запускает музыку меню и проявление экрана. Боевые менеджеры (`GridManager`, `UnitManager`,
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
| `LevelData` | `scripts/core/level_data.gd` | `resources/levels/forest_edge/`, `blood_hills/`, `ashen_wastes/` (по 5 уровней; холмы и пустоши собирает `tests/tools/generate_levels.py`) |
| `StatusEffectData` | `scripts/combat/effects/status_effect_data.gd` | `resources/effects/*.tres` |
| `AbilityData` и наследники | `scripts/combat/abilities/*_data.gd` | вложены в ресурсы юнитов и врагов |
| `BossData` ← EnemyData, `BossPhaseData` | `scripts/bosses/` | `resources/enemies/orcs/bosses/` (вождь, чернокнижник, владыка кузни) |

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

**Каменистые клетки.** `LevelData.blocked_cells` — клетки, где нельзя
ставить юнитов (проверка: внутри поля, без повторов, столбец не закрыт
целиком). `Battle` при старте отмечает их в `GridManager.set_blocked()` —
размещение уже умело отказывать на таких клетках; фон рисует на них валуны
(они входят в кэш фона). Враги камни не замечают. `BattlefieldTheme.terrain_style`
(`forest` / `hills`) выбирает окружение: хвойный лес или красные холмы.

**Сигнатурные атаки боссов.** `BossController` умеет две атаки, обе
описаны данными `BossData` и включаются флагами стадии `BossPhaseData`:
удар по земле (`enables_slam`, вблизи) и кровавый дождь (`enables_rain`):
выбор столбца с наибольшим числом защитников впереди босса → руны на всех
задетых линиях (`VisualEffect.BLOOD_MARK` длиной ровно `rain_warning`) →
удар (`BLOOD_RAIN`), урон, эффект на попавших и вампиризм. Таймер удара
идёт и при оглушении босса: отмеченный удар всегда падает. Сигналы
`rain_marked` / `rained` нужны тестам и звукам.
Третья атака — огненное дыхание (`enables_breath`): урон и эффект всем
защитникам своей линии в пределах `breath_reach_cells` впереди.

**Лавовые трещины.** `LevelData.fissure_cells` и настройки трещин
(интервал, предупреждение, урон, эффект). Узел `Field/Fissures`
(`scripts/battle/lava_fissures.gd`, `LavaFissures`) получает уровень в
`setup()`, раздаёт трещинам сдвинутые таймеры, рисует трещины (анимация —
поэтому не в кэше фона) и при извержении бьёт через `CombatManager` всех на
клетке, обе стороны. Сигналы `warned` / `erupted`. Узел внутри `Field`, так
что пауза его останавливает.

**Урон со временем.** `StatusEffectData.damage_per_second` и
`dot_damage_type`; `StatusEffects` раз в секунду наносит урон через
`CombatManager.deal_damage` (броня и смерть обрабатываются как обычно, а
источник эффекта — автор урона).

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
  фракция, уровни, территории, юниты, золото, знаки, уровни улучшений,
  `[settings]` язык, громкость музыки и звуков, качество графики, полный экран.
* Версии: 1 — прогресс и язык; 2 — улучшения и настройки; 3 (текущая) —
  прогресс каждой фракции отдельно: `[progress]` — фракция, которой играют,
  `[progress_<id>]` — отложенные остальные (`SaveManager.PROGRESS_KEYS`).
  `ProgressionManager.set_faction()` откладывает прогресс текущей фракции и
  возвращает прогресс выбранной (новая начинает с нуля). Старое сохранение
  читается, недостающее получает значения по умолчанию, при следующей записи
  файл становится версии 3. Сохранение из более новой версии
  игры читается, насколько понятно (с предупреждением).
* Запись атомарная: во временный файл, затем переименование, — сбой посреди
  записи не портит прежнее сохранение.
* Повреждённый файл не роняет игру: он переименовывается в `save.cfg.corrupt`,
  игра начинается с чистого прогресса. Значения неверного типа, отрицательная
  валюта, неизвестные id юнитов отбрасываются при загрузке; уровни улучшений
  ограничиваются максимумом, громкость — диапазоном 0–1, неизвестное качество
  графики заменяется на «высокое».
* Сброс прогресса (`reset_progress`) сохраняет настройки.
* `ProgressionManager.complete_level(level, campaign, faction) -> RewardResult`
  (без фракции — выбранная): уровень перечисляет юнитов для всех фракций,
  открываются только юниты играющей.
  первая победа даёт полную награду и юнитов, повтор — 20 % золота
  (`REPLAY_GOLD_SHARE`), последняя победа на территории захватывает её,
  выдаёт награду за захват и открывает соседей.
* Бой записывает победу, только если уровень принадлежит кампании
  (`campaign.find_level(level_id) == level`); тестовые и отладочные бои
  прогресс не меняют.
* **Улучшения.** `UpgradeData` (`scripts/progression/upgrade_data.gd`):
  юнит (или вся фракция), характеристика (`HEALTH`, `DAMAGE`, `ATTACK_SPEED`,
  `CARD_COOLDOWN`, `PRODUCTION_SPEED` и характеристики базы из
  `UpgradeData.BASE_STATS`: `STARTING_RESOURCE`, `SKY_DROP_AMOUNT`,
  `SKY_DROP_RATE`, `DECK_SLOTS`, `LAST_DEFENSE_POWER`), бонус за уровень,
  цены уровней в золоте и знаках. Список — `FactionData.upgrades`.
  `ProgressionManager.buy_upgrade()` списывает цену только при успешной
  покупке (`get_upgrade_state()` объясняет отказ). Сохранённые ресурсы юнитов
  не меняются: бой (`Battle.apply_upgrades`) получает **копии** юнитов и
  экономики с применёнными улучшениями
  (`get_upgraded_units()`/`get_upgraded_economy()`), поэтому боевой код об
  улучшениях не знает. Слоты колоды и силу последней защиты собирает
  `BaseBonuses` (`get_base_bonuses()`, `get_deck_size()`): выбор юнитов берёт
  размер колоды оттуда, `BaseManager.setup(faction, bonuses)` передаёт бонус
  каждой `LastDefense`. Экран — `scenes/menus/upgrades.tscn` (разделы «База» и
  «Подразделения», значки базы рисует `BaseUpgradeIcon`), вход с карты.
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
светлячков в меню).

**Кэш графики (Этап 7, производительность).** Процедурная графика состоит из
тысяч полигонов; без кэша заполненное поле давало ~13 000 вызовов отрисовки
и 340 000 примитивов за кадр — слишком много для телефонов. Поэтому статичные
картинки рисуются один раз в текстуру (`DrawingCache`,
`scripts/utilities/drawing_cache.gd`): рисующий узел (экземпляр того же
скрипта с выключенным кэшем) отрисовывается в короткоживущий `SubViewport`,
результат копируется в `ImageTexture`, вьюпорт удаляется.
* `BattlefieldBackground`, `MenuBackground`, `MapBackground` — фон целиком.
* `FigureCache` — каждый облик фигуры (стиль, цвета, масштаб, сломанное
  снаряжение) вместе с тенью; его используют `PlaceholderFigure` и
  `UnitPortrait`. Фигуры анимируются трансформацией, картинка не меняется.
* Текстуры рисуются с запасом резкости (`screen_scale()`, до 2.5×), чтобы на
  больших экранах графика оставалась чёткой; не больше 4096 px по стороне.
* Прозрачный вьюпорт хранит цвета, умноженные на альфу; шейдер
  `assets/shaders/unpremultiply.gdshader` выводит их правильно, так что
  вспышка попадания, полупрозрачный предпросмотр и затухание при смерти
  работают как раньше.
* В headless-режиме (тесты, инструменты) и в редакторе кэш выключен —
  графика рисуется напрямую, как раньше.

Итог на стресс-тесте (`tests/tools/perf_benchmark.gd`, поле 5×9 занято,
поток орков): 1 073 вызова отрисовки вместо 13 152, 32 тыс. примитивов
вместо 339 тыс.; логика боя — в среднем 0.8 мс на шаг физики, максимум
3.9 мс (бюджет кадра 16.6 мс).

**Качество графики.** Настройка «низкое» (для слабых устройств): не больше
14 одновременных визуальных эффектов вместо 48
(`CombatManager.get_effect_limit()`), светлячки в меню выключены. Анимация юнитов — твины трансформации. При появлении
финальных ассетов `Visual` в сцене юнита заменяется на `AnimatedSprite2D`,
а в `UnitData.icon` назначается иконка — код логики не меняется.

Проверка графики: `tests/tools/art_sheet.gd` рисует всех персонажей крупно
на двух листах (`art_sheet_elves.png`, `art_sheet_orcs.png`).

## 6c. Вторая фракция — Люди

Новая фракция — это только данные и рисунки; боевой код общий.
* `resources/factions/humans.tres`, `humans_economy.tres` (золото,
  `pickup_style = coin`, `kill_reward_multiplier = 0.2`), юниты
  `resources/units/humans/`, улучшения `resources/upgrades/humans/`.
* `FactionData.last_defense_style` (`spirit` / `royal_guard`) — рисунок
  `LastDefense`; `FactionData.base_style` (`grove` / `castle`) — база в
  `BattlefieldBackground` (входит в ключ кэша фона).
* `ResourceArt` (`scripts/utilities/art/resource_art.gd`) рисует ресурс
  одинаково везде: кристалл эльфов или монету людей (подбор, панель,
  карточки, значки улучшений базы).
* `HumanArt` (`scripts/utilities/art/human_art.gd`) — восемь воинов
  (стили `human_*`).
* Новые общие механики, доступные любой фракции:
  * растущее производство: `UnitData.production_growth` / `production_max`,
    `ResourceProducer` прибавляет после каждого сбора;
  * пробивание: `Projectile.pierce` и `pierce_damage_ratio`,
    `CombatManager.find_projectile_hit(..., exclude)`,
    `AttackPayload.make_pierce_copy()`; новые виды снарядов `ARROW`, `BOLT`;
  * шипы: `ThornsData` / `Thorns` — по сигналу `Combatant.damaged` возвращает
    долю урона атакующему вплотную (`DamageInfo.source` — автор удара);
  * таранный удар: `LaneStrikeData` / `LaneStrike` (на базе `PulseComponent`),
    ждёт врага в пределах досягаемости, бьёт всех, оглушает и отбрасывает
    (`Enemy.knock_back`, боссов — на четверть), эффект `CHARGE`.
* Бот баланса (`AutoPlayer`) ставит бойцов ближнего боя на передовую вместе
  с танками (`FRONT`); `balance_report.gd -- --faction=humans`.

## 6d. Родные земли фракций, пшеничные поля, рывок босса

* `TerritoryData.home_faction` — чей это дом (`starts_captured`, пусто —
  дом для фракций без своего). `CampaignData.get_home(faction_id)` — дом
  фракции или первый стартовый; проверка кампании запрещает два дома одной
  фракции. `WorldMapManager.get_home()` / `is_foreign_home()`: захваченным
  считается только дом играющей фракции, чужой дом всегда `LOCKED`; экран
  карты показывает «Чужие земли» и подсказку с названием фракции.
* Пшеничные поля: `LevelData.fertile_cells` и `fertile_bonus` (с
  проверкой: не на камне и не на трещине, бонус > 1). `Battle` передаёт их в
  `GridManager.set_fertile()` и фону; `UnitManager.place_unit()` ставит
  `ResourceProducer.multiplier = grid.get_production_multiplier(cell)`;
  `ResourceProducer.get_current_yield()` — сбор с учётом поля. Фон рисует
  поле (`_draw_wheat_field`), бот ставит экономику сначала на поля.
* `BattlefieldTheme.terrain_style = "plains"`: `_draw_plains_backdrop`
  (мельницы, стога, горящие фермы) и свои украшения; тема
  `resources/battlefields/border_marches.tres`.
* Рывок босса: `BossPhaseData.enables_rush`, `BossData.rush_*`;
  `BossController._rush_target()` (ближайший защитник между `rush_min_cells`
  и `rush_reach_cells`), `_rush()` — твин позиции на время рывка с
  `movement_locked`, приземление на дистанции удара, удар `_rush_payload`
  со своим эффектом; сигнал `rushed`, эффект `VisualEffect.Kind.RUSH`.
* Карта кампании: `MapBackground._draw_farmland()` (лоскутные поля,
  деревни, мельница, замок), значки местности `plains` и `kingdom`.
* `balance_report.gd` обходит территории от дома фракции (поиск в ширину по
  связям), поэтому колода бота растёт так же, как у игрока этой фракции.

## 6e. Второй ресурс и гномы

* `EconomyConfig.secondary_*` — необязательный второй ресурс фракции
  (`has_secondary()`). Один и тот же `ResourceManager` хранит оба счётчика:
  `can_afford(cost, secondary_cost)` / `try_spend(...)` списывают оба
  сразу или ничего.
* `UnitData.secondary_cost` и `produces_secondary`. `ResourceProducer`
  выдаёт сигнал `secondary_produced`, `UnitManager` пересылает его,
  `PickupManager.spawn_produced(..., secondary=true)` делает слиток, а сбор
  зачисляет его через `add_secondary`.
* Интерфейс: `BattleHud.show_secondary()` добавляет вторую строку счётчика,
  `UnitCard.set_secondary_resource()` — вторую цену на карточке.
* Новое: способность `StoneSkin` (через крючок `absorb_damage`),
  режим `flame_jet` у `AreaBlastAttack`, ядро (`Projectile.Look.BALL`),
  стиль последней защиты `iron_gates`, стиль базы `fortress`,
  рисунки `DwarfArt`.
* Фракция без второго ресурса работает как раньше — тесты эльфов и людей
  не менялись.

## 6f. Ловушки (гоблины)

* `TrapData` / `Trap` — способность, превращающая юнита в ловушку: время
  взвода, срабатывание от врага рядом или само (бочка), одиночный удар или
  область, эффект, одноразовая или с перезарядкой.
* `Combatant.concealed` (ставит `Trap`) — `CombatManager` пропускает
  скрытых защитников в `find_blocking_defender`, `find_defender_target` и
  `find_projectile_hit`: враги проходят по ловушке и не целятся в неё.
  Удары по области (босс) её всё ещё задевают.
* Урон ловушки умножается на `damage` юнита (у ловушек 1.0) и на эффекты —
  поэтому улучшения урона и проклятия работают и на ловушки.
* Роль юнита `trap`; бот баланса ставит капканы на пути врага с запасом на
  взвод, бочку — под толпу или босса.

## 6g. Нежить: призыв павших, вампиризм, «второе дыхание»

* `RaiseDeadData` / `RaiseDead` слушает `CombatManager.combatant_died`:
  павший рядом враг (не босс) встаёт защитником на свободной клетке, где
  упал. Призыв отложен (`call_deferred`) — смерти приходят посреди циклов
  урона.
* `LifestealData` / `Lifesteal` слушает `damage_dealt` и лечит владельца.
* `UndyingData` / `Undying` — крючок `absorb_damage`: смертельный удар
  оставляет 1 HP, затем лечение до доли здоровья.
* `EconomyConfig.death_refund_ratio` — доля стоимости павшего защитника,
  возвращаемая ресурсом (`Battle._on_combatant_died`).
* Компоненты, подписанные на сигналы боя, отписываются в `stop()`.

## 6h. Фронты новых рас и новые атаки боссов
* `BattlefieldTheme.terrain_style` получил `mountains`, `caves`, `swamp`;
  `BattlefieldBackground` рисует для них свой задник, декорации, валуны
  (на болоте — упавший склеп) и вид «плодородных» клеток: рудная жила в
  горах, могилы на болоте, пшеница в остальных местах. Механика та же —
  `LevelData.fertile_cells`.
* `LevelData.fissure_color` — цвет трещин (лава / серный газ);
  `LavaFissures` берёт его из уровня.
* `BossData` + `BossPhaseData`: три новые атаки, включаются стадией —
  бросок валуна в задний ряд (`throw_*`, `enables_throw`), подкоп под
  блокирующего защитника (`burrow_*`, `enables_burrow`), подъём павших
  орков (`raise_*`, `enables_raise`; через `CombatManager.combatant_died`
  и `summon_enemy`, поэтому поднятые орки учитываются в волне).
* Звук: у юнита в данных `hit_sound` и `place_sound` (`CombatantData`);
  `BattleAudio` играет их вместо общих. Неизвестный id звука не проходит
  проверку данных.
* Уровни фронтов генерирует `tests/tools/generate_levels.py`.

## 6i. Атмосфера боя и дальние земли

* `AmbientParticles` (`scripts/battle/ambient_particles.gd`) — узел в `Field`
  над юнитами (z 6). Слои частиц (`layers_for(theme)`) выбираются по
  `BattlefieldTheme.terrain_style`; положение каждой частицы — функция времени
  и её зерна, без состояния и без аллокаций за кадр. Качество «низкое» — каждая
  вторая частица и без тумана.
* `assets/shaders/atmosphere.gdshader` — на `ColorRect` между полем и HUD
  (`Battle._setup_atmosphere`): виньетка, цветокоррекция по цветам темы, свет
  базы и орков. `mouse_filter = IGNORE`, клики проходят к полю.
* Тряска: `Battle.shake(strength)` сдвигает `Field` и затухает в `_process`
  (выключен, пока трясти нечего). Источники: `CombatManager.effect_spawned`
  (SLAM, RUSH, ERUPTION) и `BaseManager.last_defense_activated`.
* Походка: `PlaceholderFigure.walking` (ставит `Enemy` в `_physics_process`)
  включает покачивание только трансформом, без перерисовки.
* Смерть орка: опрокидывание и пыль (`VisualEffect.Kind.BURST`), защитника —
  прежнее «сплющивание».
* Новые стили поля `frost` и `citadel`, местности карты `glacier` и `fortress`.
  Боссы `orc_frost_chieftain` (дыхание с `frost_slow` + удар) и `orc_overlord`
  (три стадии: удар, рывок, бросок) собраны из существующих атак
  `BossController` без нового кода; их облик — `OrcArt._draw_warlord_gear`
  поверх каркаса вождя.

## 6j. Оформление интерфейса

* `OrnateStyleBox` (`scripts/ui/ornate_style_box.gd`) — свой `StyleBox` с
  `_draw`: выпуклые многоугольники через `RenderingServer` (градиент тела и
  кромки, блик, тень, свечение, камни). Им заданы `Button` (все состояния) и
  `Panel`/`PanelContainer` в `main_theme.tres`; вариация темы `PrimaryButton`
  (золото) — для главных действий.
* `ResultBanner` (`scripts/ui/result_banner.gd`) — шапка экрана итогов
  (лучи и звёзды или сломанный меч); анимация идёт в режиме паузы.
  `BattleHud._build_result_extras` создаёт баннер, плашки наград и карточки
  юнитов кодом, сцена остаётся простым списком. Звёзды считает
  `Battle.get_victory_stars()` по оставшимся последним защитам.
* Выбор армии: `unit_select.gd` строит строку «юнит + орки боя»
  (`get_level_enemies()` — враги уровня в порядке появления).
  `UnitPortrait` принимает любой `CombatantData`; `zoom` и `feet_drop`
  настраивают крупность.

## 6l. Локализация без импорта

`GameManager.ensure_translations()` при старте проверяет переводы
TranslationServer; если импортированного `.translation` нет (свежий клон,
сбой импорта), он загружает `localization/<locale>.csv` напрямую
(`load_csv_translation`).

## 6k. Звёзды уровней

* Сохранение версии 4: ключ `level_stars` (id уровня → 1..3) входит в
  `SaveManager.PROGRESS_KEYS`, поэтому у каждой фракции свой набор. Чтение
  отбрасывает пустые ключи, не-целые и значения < 1, обрезает до 3.
* `ProgressionManager.complete_level(level, campaign, faction, stars)` хранит
  лучший результат; `RewardResult.stars` и `new_best_stars`. Звёзды считает
  `Battle.get_victory_stars()`. Карта читает `get_level_stars` и
  `get_territory_stars`.
* Награда за все звёзды: `TerritoryData.star_reward_gold/marks`, ключ
  сохранения `star_territories` (в `PROGRESS_KEYS`), `RewardResult.star_reward_territory`.
* Свет поля — данные `BattlefieldTheme` (группа Light: `cloud_shadow`,
  `sun_rays`, `light_wash`, `light_color`). Тени облаков рисует
  `atmosphere.gdshader`, лучи — отдельный аддитивный `field_light.gdshader`
  (`Battle.light`), оба под HUD и без обработки мыши.
* Объём фигур: `ArtKit.volume` (градиент, тень по форме справа, отражённый
  свет, контровой свет слева), `ArtKit.metal` (небо в верхней половине,
  резкий горизонт, блик) и `ArtKit.occlusion` (тени в стыках). Люди
  выбирают металл или ткань по цвету через `ArtKit.part` (сталь, железо,
  золото, бронза — металл), так же рисуются гномы, гоблины, нежить, орки,
  боссы и звери; эльфы —
  через `volume`. Дальняя нога в тени и чуть выше — поза в три четверти.

## 6a. Звук, настройки, анимации интерфейса

* **Звук.** `Synth` (`scripts/audio/synth.gd`) — маленький офлайн-синтезатор:
  «голоса» (осциллятор со свипом частоты, огибающая, шум, вибрато, фильтр)
  смешиваются в 16-битный `AudioStreamWAV`. `SoundLibrary` — рецепты
  16 звуков (щелчок, размещение, сбор энергии, попадания магией и оружием,
  гибель врага и защитника, последняя защита, рог большой волны, победа,
  поражение, рык босса, улучшение, ошибка, лечение, призыв) и двух музыкальных
  петель (меню и бой, Am–F–C–G). Всё оригинальное и заменяется настоящими
  файлами без правки кода, который их проигрывает.
* `AudioManager` рендерит звуки и музыку в фоновом потоке при запуске
  (`WorkerThreadPool`), так что первый звук не вызывает заминку; звук,
  запрошенный до окончания рендера, пропускается. Один и тот же звук не
  перезапускается чаще раза в 60 мс. Шины Music и SFX создаются при запуске,
  громкость 0 отключает шину.
* Звуки боя проигрывает `BattleAudio` (узел сцены боя) по сигналам систем:
  ни одна игровая система не вызывает звук напрямую. Для этого добавлены
  сигналы `Battle.finished` и `CombatManager.effect_spawned`.
* В headless-режиме звук не выводится (фиктивный драйвер не микширует, и
  воспроизведения не освобождались бы); инструменты с дисплеем ставят
  `AudioManager.silent`. Перед выходом `AudioManager.shutdown()` останавливает
  звук.
* **Настройки** — `SettingsPanel` (`scenes/ui/settings_panel.tscn`): язык,
  громкость музыки и звуков, качество графики, полный экран (только на
  компьютере). Открывается поверх главного меню и меню паузы (работает на
  паузе), каждое изменение сразу сохраняется (`ProgressionManager.set_setting`,
  сигнал `settings_changed`).
* **Анимации интерфейса** — `UiMotion`: после смены сцены экран проявляется
  из темноты (сама смена мгновенная, логика не ждёт анимацию); кнопки
  увеличиваются при наведении и фокусе и «проседают» при нажатии; панели
  паузы, итогов боя, настроек и территории появляются с коротким
  увеличением. Все твины работают и на паузе.

## 6b. Сборки

`export_presets.cfg` — пресеты Windows (x86_64, один .exe со встроенным pck),
Linux (x86_64, один файл) и Android (arm64-v8a + armeabi-v7a, полноэкранный
режим, без разрешений, пакет `org.eternalkingdoms.game`). Тесты и документация
в сборку не входят. Подробности — `docs/BUILD.md`.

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

Баланс и производительность:

```bash
godot --headless --path . -s res://tests/tools/balance_report.gd -- --runs=2      # автоигрок, уровни 1–5
godot --headless --path . -s res://tests/tools/balance_report.gd -- --level=5 --verbose
godot --headless --path . -s res://tests/tools/perf_benchmark.gd -- --seconds=30   # логика боя
xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver opengl3 -s res://tests/tools/perf_benchmark.gd   # с отрисовкой
```

Долгие бои в тестах ускоряются `TestCase.simulate(секунды, time_scale)`.

## 9. План развития архитектуры по этапам

| Этап | Новые элементы |
|---|---|
| 2. Бой ✅ | `CombatantData`/`EnemyData`, `Combatant`, `Enemy`, `EnemyManager`, `CombatManager`, `AttackBehavior`/`RangedAttack`/`MeleeAttack`, `Projectile` + `ObjectPool`, `HealthBar` |
| 3. Экономика ✅ | `EconomyConfig`, `ResourceManager`, `PickupManager` + `ResourcePickup` (пул), `ResourceDropSpawner`, `ResourceProducer`, `CardDeck`, `Deployment`, панель ресурса и состояния карточек |
| 4. Волны ✅ | `WaveSpawnEntry`/`WaveData`/`LevelData`, `WaveManager`, `BaseManager` + `LastDefense` (последняя защита перенесена сюда: от неё зависит поражение), `WaveProgressBar`, баннеры, экран итогов |
| 5. Контент ✅ | 8 эльфов, 8 орков, `AbilityData` + компоненты способностей, `StatusEffects`, `AreaBlastAttack`, двусторонние снаряды, `VisualEffect` (пул), `BossController` + `BossData` (Орочий вождь), полоса босса, уровни 1–5 |
| 6. Карта ✅ | `TerritoryData`/`CampaignData`, `WorldMapManager`, `ProgressionManager`, `SaveManager`, `RewardResult`, экраны выбора фракции, карты и армии, награды на экране победы |
| 7. Полировка ✅ | автоигрок и отчёт баланса, `UpgradeData` + экран улучшений, `Synth`/`SoundLibrary`/`AudioManager`/`BattleAudio`, `SettingsPanel`, `UiMotion`, `DrawingCache`/`FigureCache`, сохранения v2, пресеты экспорта |
