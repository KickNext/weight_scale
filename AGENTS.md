# Weight Scale

Flutter-плагин Android для весов по RS232 (AUTO COMMUNICATE PROTOCOL). Используется кассой Slimrate. Архитектура и соглашения — [.github/copilot-instructions.md](.github/copilot-instructions.md).

## Общие правила Slimrate

Перед началом любой задачи прочитай [общие правила Slimrate](https://github.com/SlimRate/slimrate-documentation/blob/main/workspace/AGENTS.md) и указанные там инструкции по разработке и проверкам. В потоках проекта Claude «Slimrate» читай их из клона `../slimrate-documentation/workspace/`. Локальные правила ниже их дополняют; прямые указания пользователя имеют приоритет.

## PR

- Любое изменение — через PR в `main` с объяснением на русском (что, как, почему, риски, проверка). Ветка — по общим правилам: в потоке проекта Claude назначенная средой `claude/...`, иначе `<тип>/<task>-<slice>`.
- Только **@KickNext** утверждает и сливает PR. Агент не делает approve, merge, auto-merge и не пушит в `main`.

## Проверка

- Как в CI (`.github/workflows/ci.yml`): `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`, `dart pub publish --dry-run`.
- Работа с весами проверяется только на реальном устройстве; если его нет, отметь проверку как NOT RUN.
- Публикацию пакета и релизные скрипты (`scripts/publish.sh`, `auto-release.*`) агент не запускает без слова владельца.
