# ETERNAL KINGDOMS — страница на itch.io

Готовые файлы для страницы лежат в `build/itch/` (не в git, собираются
заново по `docs/BUILD.md`):

| Файл | Куда на itch.io |
|---|---|
| `cover_630x500.png` (и `cover_1260x1000.png` для чётких экранов; `_ru` — с русским подзаголовком) | Cover image |
| `page/banner_en.png` / `page/banner_ru.png` (прозрачный фон) | Edit theme → Banner |
| `page/page_background.png` | Edit theme → Background image |
| `page/faction_*.png` | картинки внутри описания |
| `page/description_en.html` / `_ru.html` | описание (режим HTML редактора) |
| `page/THEME.txt` | цвета и шрифты темы |
| `page/page_mockup.png` | как будет выглядеть страница |
| `screenshots/01…10_*.png` (1920×1080) | Screenshots, по порядку номеров |
| `uploads/EternalKingdoms-0.7.0-windows.zip` | Uploads, отметить **Windows** |
| `uploads/EternalKingdoms-0.7.0-linux.zip` | Uploads, отметить **Linux** |
| `uploads/EternalKingdoms-0.7.0-android.apk` | Uploads, отметить **Android** |

## Оформление страницы (Edit theme)

- **Фон:** `#120C1C`, картинка `page_background.png` без повтора, сверху по центру.
- **Колонка:** `#1E1530`, рамки `#3A2C52`.
- **Текст** `#E8E0F0`, **ссылки** `#4FE0C0` (бирюза эльфов), **кнопки** `#E8B24A`
  (золото короны) с текстом `#1E1530`.
- **Шрифты:** основной Open Sans, заголовки Lato.
- В описании картинки фракций идут перед текстом о каждой расе. Сначала загрузите
  их кнопкой «Upload image», затем вставьте HTML.

Как пересоздать арт (обложку, шапку, фон, полосы отрядов):

```bash
xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 1260x1000 -s res://tests/tools/render_cover.gd -- --locale=en
xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 1920x1080 -s res://tests/tools/render_page_art.gd
```

## Поля страницы

- **Title:** Eternal Kingdoms
- **Project URL:** eternal-kingdoms
- **Short description / tagline:**
  - RU: Защищайте королевство от орочьих орд: пять рас, сорок отрядов и кампания из 45 сражений.
  - EN: Hold the lanes against the orc hordes: five kingdoms, forty units and a 45-battle campaign.
- **Classification:** Games
- **Kind of project:** Downloadable
- **Release status:** In development (версия 0.7.0)
- **Pricing:** на ваш выбор — Free / No payments или Pay what you want
- **Genre:** Strategy
- **Tags:** tower-defense, strategy, fantasy, dark-fantasy, cartoon, 2d, lane-defense, singleplayer, godot, orcs
- **AI generation disclosure:** да, код и временная графика созданы с помощью ИИ
  (itch.io требует указать это в поле «AI generation»).
- **Languages:** English, Russian
- **Inputs:** Mouse, Touchscreen
- **Accessibility:** Configurable (громкость, качество графики)
- **Average session:** A few minutes
- **Community:** Comments

## Описание (RU)

**Eternal Kingdoms** — мультяшная тёмная фэнтези-стратегия в духе классической
защиты линий. Выберите одно из королевств, соберите армию и расставляйте
отряды на поле 5×9, пока орочьи орды волна за волной идут на вашу крепость.

**Пять королевств — пять стилей боя**
- **Эльфы** — магия природы, лечение, замедление и дальний бой.
- **Люди** — рыцари, лучники и паладины; пшеничные поля приносят больше золота.
- **Гномы** — тяжёлая броня, пушки и громобои; два ресурса: золото и металл.
- **Гоблины** — капканы, пороховые бочки и алхимия.
- **Нежить** — некроманты поднимают павших врагов, души копятся с каждой смертью.

**Кампания**
- Карта из 14 земель, 45 сражений, у каждой расы свой дом и своя линия фронта.
- 8 типов орков и 9 боссов, у каждого свои стадии и атаки: прыжки, рывки,
  кровавый дождь, подкопы, ледяное дыхание.
- Особые поля: камни, гейзеры, огненные ямы, рудные жилы, могилы.
- Звёзды за каждый бой, награда за все звёзды территории, улучшения отрядов и базы.
- Последний рубеж на каждой линии спасает один раз за бой.

**Ещё**
- Русский и английский, переключение прямо в игре.
- Настройки громкости и качества графики, полноэкранный режим.
- Сохранение прогресса отдельно для каждой расы.

**Управление:** мышь или сенсорный экран. Выберите карточку отряда и нажмите
на клетку поля. Собирайте кристаллы ресурса нажатием. Esc / «Назад» — пауза.

## Description (EN)

**Eternal Kingdoms** is a cartoon dark-fantasy lane-defense strategy game.
Pick a kingdom, draft your army and place your units on a 5×9 field while
orc hordes march on your keep wave after wave.

**Five kingdoms, five ways to fight**
- **Elves** — nature magic, healing, slows and long range.
- **Humans** — knights, archers and paladins; wheat fields yield extra gold.
- **Dwarves** — heavy armour, cannons and thunder guns; two resources, gold and metal.
- **Goblins** — snap traps, powder kegs and alchemy.
- **Undead** — necromancers raise fallen foes; souls gather with every death.

**Campaign**
- A map of 14 lands and 45 battles; every kingdom has its own home and front.
- 8 orc types and 9 bosses with phases and signature attacks: leaps, rushes,
  blood rain, tunnelling, frost breath.
- Special fields: boulders, geysers, fire pits, ore veins, graves.
- Stars for every battle, a bonus for all stars of a land, unit and base upgrades.
- A last line of defence on every lane saves you once per battle.

**Also**
- English and Russian, switchable in game.
- Volume and graphics quality settings, fullscreen.
- Progress saved separately for each kingdom.

**Controls:** mouse or touch. Pick a unit card, then tap a cell. Tap resource
crystals to collect them. Esc / Back pauses.

## Системные требования / System requirements

- **Windows:** Windows 10/11 64-bit, видеокарта с OpenGL 3.3.
- **Linux:** x86_64, OpenGL 3.3.
- **Android:** Android 7.0 или новее, OpenGL ES 3.0, arm64 или armv7.

## Примечания к установке (вставить под загрузками)

- **Windows:** распакуйте архив и запустите `EternalKingdoms.exe`. Файл не
  подписан, поэтому SmartScreen может показать предупреждение: «Подробнее →
  Выполнить в любом случае».
- **Linux:** распакуйте и запустите `./EternalKingdoms.x86_64` (если нужно,
  `chmod +x EternalKingdoms.x86_64`).
- **Android:** скачайте APK на телефон и разрешите установку из неизвестных
  источников.

## Загрузка через butler (по желанию)

```bash
butler push build/itch/uploads/EternalKingdoms-0.7.0-windows.zip ВАШ_ЛОГИН/eternal-kingdoms:windows --userversion 0.7.0
butler push build/itch/uploads/EternalKingdoms-0.7.0-linux.zip ВАШ_ЛОГИН/eternal-kingdoms:linux --userversion 0.7.0
butler push build/itch/uploads/EternalKingdoms-0.7.0-android.apk ВАШ_ЛОГИН/eternal-kingdoms:android --userversion 0.7.0
```

## Перед публикацией

- Ключ подписи Android создан при сборке (`build/android/keystore/`, пароль в
  `KEYSTORE_INFO.txt`). Сохраните оба файла в надёжном месте: обновления
  приложения должны подписываться тем же ключом. В git они не попадают.
- У `EternalKingdoms.exe` пока стандартная иконка Godot; своя иконка требует
  `rcedit` при экспорте.
- Графика и звуки временные (нарисованы и синтезированы кодом) — стоит
  упомянуть это в описании, пока игра в разработке.
