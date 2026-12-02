# Contributing to `sellerdeath/hiddify-app`

Этот репозиторий является некоммерческим форком [hiddify/hiddify-app](https://github.com/hiddify/hiddify-app) и распространяется под лицензией [Hiddify Extended GNU General Public License v3](./LICENSE.md).

Перед началом взаимодействия ознакомьтесь с [Code of Conduct](./CODE_OF_CONDUCT.md).

## Куда отправлять баги и предложения

* **Изменения форка** (эмуляция заголовков Happ/HWID, XHTTP-нормализация, выбор сервера до подключения, стили Liquid Glass / One UI 9, сборки Android/Windows в форке): открывайте [Issue](https://github.com/sellerdeath/hiddify-app/issues) или Pull Request в этом репозитории.
* **Базовые функции Hiddify и ядро `hiddify-core` (`sing-box`)**: сообщайте напрямую в основной репозиторий [hiddify/hiddify-app](https://github.com/hiddify/hiddify-app/issues).

## Принципы разработки в форке

1. **Изолированность правок:** новую логику выносите в отдельные файлы, минимизируя изменения в штатных модулях `hiddify/hiddify-app`, чтобы упростить синхронизацию с upstream (`Sync fork` / `git rebase`).
2. **Проверка анализатором:** перед отправкой PR убедитесь, что проходит `flutter analyze --no-fatal-infos --no-fatal-warnings`.
3. **Соблюдение лицензии (`LICENSE.md`):**
   * Не изменяйте и не удаляйте [LICENSE.md](./LICENSE.md) и атрибуцию оригинального проекта.
   * Документируйте заметные изменения в [README.md](./README.md).
   * Все релизные сборки выполняются исключительно через GitHub Actions (`.github/workflows/build-android-fork.yml` и `.github/workflows/build-windows-fork.yml`).
   * Запрещено добавление вредоносного кода, коммерциализация или публикация сборок форка в магазинах приложений под именем/брендом Hiddify.

## Локальная сборка (при необходимости)

Требуемая версия Flutter указана в `pubspec.yaml` (`environment.flutter`).

```bash
# Подготовка зависимостей, кодогенерации и нативного ядра для Android
make android-prepare

# Быстрая сборка APK под arm64
flutter build apk --release \
  --target lib/main_prod.dart \
  --target-platform android-arm64 \
  --split-per-abi \
  --dart-define=sentry_dsn=
```
