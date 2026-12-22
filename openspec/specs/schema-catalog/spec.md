# schema-catalog Specification

## Purpose

Состав поставляемых схем OpenSpec и его согласованное отражение в роутинге,
установке, диагностике, тестах и документации.

## Requirements

### Requirement: Four Schemas Are Delivered

Поставка SHALL содержать четыре схемы: `task`, `lite`, `full`, `bugfix`.
Схема `deep` MUST быть удалена из `schemas/` и `openspec/schemas/`, а её
маршрут MUST отсутствовать в `contract/route.json`. Установщик, `f-doctor`,
скиллы `f-stack`, `f-proposal`, `f-spec`, `f-design`, активные таблицы
документации и тесты MUST NOT требовать или перечислять `deep`.

#### Scenario: Schema list matches routes

- **WHEN** `test/contract.test.sh` сверяет ключи `contract/route.json` со
  схемами в `schemas/`
- **THEN** оба списка равны `task`, `lite`, `full`, `bugfix`

#### Scenario: Installer and doctor reflect four schemas

- **WHEN** `test/skills.test.sh` и `test/tools.test.sh` запускаются после
  удаления `deep`
- **THEN** установка и отчёт `f-doctor` не содержат `deep`, а оставшиеся
  схемы валидны

#### Scenario: Existing deep usage removed from tests

- **WHEN** `test/feature.test.sh` и `test/extension.test.sh` запускаются
- **THEN** они проверяют только оставшиеся маршруты и не создают `demo-deep`

### Requirement: Deep Description Is Kept in Docs Only

Документация SHALL кратко сохранять историческое описание схемы `deep`
(`full` + независимое ревью плана до задач) с пометкой, что она удалена и
может вернуться позже; описание MUST NOT предлагать `deep` как доступный
маршрут. `CHANGELOG.md` SHALL фиксировать удаление как намеренное изменение,
а старые исследовательские и исторические документы MAY сохранять прежние
упоминания.

#### Scenario: Guide shows four active routes and deep history

- **WHEN** пользователь открывает `docs/guide.md`
- **THEN** активная таблица содержит `task`, `lite`, `full`, `bugfix`, а
  `deep` упоминается только в исторической заметке как удалённая

#### Scenario: Release notes record removal

- **WHEN** пользователь читает `CHANGELOG.md`
- **THEN** в записи версии отмечено удаление схемы `deep` и сохранение
  описания в документации
