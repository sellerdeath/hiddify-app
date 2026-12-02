# Hiddify App — Personal Fork (`sellerdeath/hiddify-app`)

> **Атрибуция и лицензия / Attribution & License**
> Данный репозиторий является некоммерческим open-source форком официального проекта **[hiddify/hiddify-app](https://github.com/hiddify/hiddify-app)** и распространяется на условиях оригинальной лицензии **[Hiddify Extended GNU General Public License v3 (LICENSE.md)](./LICENSE.md)** с соблюдением всех дополнительных условий (исходный код открыт в виде форка на GitHub, все сборки выполняются через GitHub Actions, не публикуется в официальных магазинах приложений, не используется в коммерческих целях).
>
> This repository is a non-commercial open-source fork of **[hiddify/hiddify-app](https://github.com/hiddify/hiddify-app)** distributed under the original **[Hiddify Extended GNU General Public License v3](./LICENSE.md)**. All releases are built automatically via GitHub Actions and distributed exclusively via GitHub (never published to app stores).

---

## Что изменено в форке (Documented Changes)

В соответствии с п. 3 [LICENSE.md](./LICENSE.md) ниже перечислены все отличия от оригинального `hiddify/hiddify-app`:

### 1. Заголовки подписок (эмуляция клиента Happ + постоянный HWID)
* Добавлен изолированный модуль `lib/core/http_client/subscription_headers.dart` и поддержка per-request заголовков в `lib/core/http_client/dio_http_client.dart`.
* При загрузке и обновлении подписок в `lib/features/profile/data/profile_parser.dart` отправляются заголовки `User-Agent` (`Happ/3.0.0/android` по умолчанию), постоянный `x-hwid` (генерируется один раз и сохраняется в `SharedPreferences`), `x-device-os`, реальная версия `x-ver-os` (на Android читается через встроенный канал `os_version`) и `x-device-model`.
* Подмена изолирована исключительно в запросах подписок и не затрагивает проверку обновлений и остальные запросы приложения.
* В **Настройки → Общие** добавлены:
  * переключатель **«Имитировать клиент Happ»**;
  * просмотр, копирование, ручной ввод с валидацией (`10–64` символа `[a-zA-Z0-9=-]`) и сброс **HWID устройства**;
  * ручное переопределение **User-Agent для подписок**.

### 2. Совместимость Xray JSON и протокола XHTTP
* В `lib/features/profile/data/profile_parser.dart` добавлен перенос поля `remarks` из Xray JSON-подписок в `tag` основного прокси-аутбаунда, чтобы вместо технических тегов (`proxy`) отображались реальные названия серверов.
* Добавлена нормализация Xray v26+ XHTTP-параметров (`sessionIDPlacement` / `sessionIDKey` → `sessionPlacement` / `sessionKey`, выравнивание `sessionPlacement` при не-`path` значениях `seqPlacement`), устраняющая ошибку валидации `SeqPlacement must be path when SessionPlacement is path`.

### 3. Выбор сервера до подключения
* Добавлен изолированный модуль `lib/features/proxy/preselect/preselect_proxy_provider.dart`: читает список узлов активного профиля (и кэширует реальные теги из ядра), позволяет выбрать целевой сервер до старта VPN и автоматически переключается на него сразу после подключения.

### 4. Адаптивный интерфейс (Foldable / Desktop) и два стиля дизайна
* Добавлен переключатель **«Стиль интерфейса»** в **Настройки → Общие** (`lib/core/theme/ui_style_provider.dart`, `lib/core/theme/one_ui_theme.dart`, `lib/core/widget/one_ui_components.dart`):
  * **Liquid Glass (iOS / macOS)** — фиксированные светлая (`#F2F2F7`) и OLED-чёрная (`#000000`) темы без динамического цвета, стеклянные плавающие элементы навигации с кастомным GLSL-шейдером преломления (`assets/shaders/liquid_glass.frag`) на Android (Impeller) и матовым fallback на Windows (Skia), интерактивный `LiquidGlassSwitch`, круглая кнопка `+` рядом с нижней капсулой.
  * **One UI 9 (Samsung)** — сгруппированные карточки со скруглением 24–28 dp, поддержка системного динамического цвета Android, OLED-чёрная тёмная тема.
* Отдельная «Чёрная» тема объединена с «Тёмной» (чистый OLED `#000000` для обоих стилей).
* Адаптивная вёрстка для складных смартфонов и ПК (`>= 600 dp`): Two-Pane на Главной (подключение слева, быстрый список серверов справа), Master-Detail в Настройках, сетка в 2–3 колонки на экране Прокси, кастомная боковая панель навигации и исправленные отступы блока «Трафик».

### 5. Канал обновлений и «О программе»
* В `lib/core/model/constants.dart` ссылки репозитория и API релизов переведены на `sellerdeath/hiddify-app`.
* В `lib/features/about/widget/about_page.dart` добавлена индикация версии форка (`Constants.forkVersion`), убран переключатель бета-обновлений и ссылка на официальный Telegram-канал.
* В `lib/features/app_update/data/app_update_repository.dart` исправлена обработка пустого списка релизов.

---

## Сборка через GitHub Actions (Automated Builds)

В соответствии с условием лицензии все релизные сборки выполняются через GitHub Actions:

* **Android APK (`arm64` / `all`):** вкладка **Actions → Build Android APK (Fork) → Run workflow** (`.github/workflows/build-android-fork.yml`).
* **Windows (`Portable ZIP` / `Setup EXE`):** вкладка **Actions → Build Windows (Fork) → Run workflow** (`.github/workflows/build-windows-fork.yml`).

Готовые файлы доступны в разделе **Artifacts** завершённого запуска или во вкладке **Releases**.

---

## Благодарности и оригинальный проект

Основная кодовая база, ядро `hiddify-core` (на базе `sing-box`) и кроссплатформенная архитектура созданы командой **[Hiddify](https://github.com/hiddify/hiddify-app)**. Подробная документация по базовым возможностям клиента доступна в оригинальном репозитории: [https://github.com/hiddify/hiddify-app](https://github.com/hiddify/hiddify-app).
