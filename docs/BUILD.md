# ETERNAL KINGDOMS — Сборка

Движок: **Godot 4.8 stable**, рендерер **Compatibility** (OpenGL 3 / GLES 3)
на всех платформах. Пресеты лежат в `export_presets.cfg`; готовые сборки
складываются в `build/` (не в git).

## Шаблоны экспорта

Нужны шаблоны той же версии, что и редактор (4.8.stable):
Редактор → «Редактор» → «Управление шаблонами экспорта» → «Скачать».
Или вручную: файл `Godot_v4.8-stable_export_templates.tpz` со страницы
релизов Godot распаковать в
`~/.local/share/godot/export_templates/4.8.stable/` (Linux),
`%APPDATA%\Godot\export_templates\4.8.stable\` (Windows).

## Windows и Linux

```bash
mkdir -p build/windows build/linux
godot --headless --path . --export-release "Windows" build/windows/EternalKingdoms.exe
godot --headless --path . --export-release "Linux" build/linux/EternalKingdoms.x86_64
```

Получается один исполняемый файл (pck встроен), около 100 МБ для Windows и
75 МБ для Linux. Сохранения игрока: `%APPDATA%\Godot\app_userdata\Eternal Kingdoms\save.cfg`
(Windows), `~/.local/share/godot/app_userdata/Eternal Kingdoms/save.cfg` (Linux).

Проверено на Этапе 7: обе сборки собираются; сборка Linux запускается и
работает без ошибок (под xvfb, программный OpenGL). Сборку Windows нужно
запустить на реальной Windows — в контейнере разработки её запустить негде.

## Android

Пресет «Android»: архитектуры arm64-v8a и armeabi-v7a, ландшафтная
ориентация с поворотом по датчику (из настроек проекта), полноэкранный
режим, без разрешений, пакет `org.eternalkingdoms.game`, версия 0.7.0 (код 7).

Дополнительно к шаблонам нужны:
1. **JDK 17** и **Android SDK** (platform-tools, build-tools, платформа
   API 34 или новее). Пути указываются в «Редактор → Настройки редактора →
   Экспорт → Android» (`java_sdk_path`, `android_sdk_path`).
2. **Ключ подписи.** Для отладки Godot создаёт debug.keystore сам; для
   публикации создайте свой ключ (`keytool -genkeypair ...`) и укажите его в
   пресете (`keystore/release`, пароль и псевдоним). Ключ и пароли не
   храните в репозитории.
3. Сборка:

```bash
mkdir -p build/android
godot --headless --path . --export-debug "Android" build/android/EternalKingdoms.apk
```

Проверено: подписанный release-APK (~53 МБ, arm64 + armv7) собран в
контейнере разработки. Что для этого понадобилось:
- в настройках проекта включено `rendering/textures/vram_compression/import_etc2_astc`
  (без него Godot отказывается экспортировать под Android);
- шаблоны `android_release.apk` / `android_debug.apk` в папке шаблонов 4.8.stable;
- Godot 4.8 проверяет в SDK наличие `platform-tools/adb`,
  `build-tools/36.1.0/` (apksigner, zipalign) и `platforms/android-36/`;
- ключ публикации передаётся через переменные окружения, а не через пресет:

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/путь/к/eternal_kingdoms_release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=eternal_kingdoms
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=...   # из KEYSTORE_INFO.txt
godot --headless --path . --export-release "Android" build/android/EternalKingdoms.apk
```

Материалы для страницы itch.io — см. `docs/ITCH_PAGE.md`.

Для Google Play нужен формат AAB: включите в пресете
`gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` и
установите шаблон сборки Android («Проект → Установить шаблон сборки Android»).

Перед публикацией стоит заменить временную иконку (`icon.svg`) и задать
иконки лаунчера в пресете.

### Производительность на телефонах

* Рендерер Compatibility работает на устройствах с OpenGL ES 3.0.
* Статичная графика кэшируется в текстуры (см. `ARCHITECTURE.md`, «Кэш
  графики»): заполненное поле — около тысячи вызовов отрисовки.
* В настройках есть «Графика: низкое» — меньше одновременных эффектов, без
  светлячков в меню.
* Интерфейс растягивается под любые соотношения сторон (`canvas_items`,
  `expand`); минимальная высота экрана — 720 логических пикселей.
