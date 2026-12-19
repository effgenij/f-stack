# История версий

## 0.6.0

- Добавлен опциональный Orca Ensemble backend планирования: скилл
  `f-stack-plan` (по явному запросу для `lite`/`full`, отдельный meta-worktree
  через `orca-cli`, роли `explorer`/`writer`/`doubt`, остановка до Apply) и
  шаблон `.agents/teams/f-stack-plan.team.json` (ADR-0004).
- Схема `deep` удалена из поставки, роутинга, установки, `f-doctor` и тестов;
  в поставке остаются `task`, `lite`, `full`, `bugfix`. Краткое историческое
  описание схемы сохранено в [руководстве](docs/guide.md).
- Проект и репозиторий переименованы в `f-stack`: GitHub `effgenij/f-stack`,
  установщик и ссылки используют `f-stack`, резервные копии — `~/.local/state/f-stack/`.
- Расширение Pi: команда `/f-stack` вместо `/eff`; инструменты `f_route`,
  `f_status`, `f_done`; файлы `extensions/f-stack.ts`, `lib/f-stack-core.ts`,
  `f-stack-route.json`; состояние сессии — `f-stack-state`.
- Шаблон команды Orca Ensemble — `.agents/teams/f-stack-apply.team.json`;
  файлы `docs/f-stack-improvement-*.md`.
- Обратная совместимость не поддерживается: `/eff`, `eff_*`,
  `effstack-state` и установленные файлы `effstack*` нужно удалить вручную
  (см. [Переход с effstack 0.5.x](https://github.com/effgenij/f-stack/blob/v0.6.0/docs/installation.md#переход-с-effstack-05x)).
- Версия 0.6.0 (переименование) поверх переработанного в 0.5.0 стека из
  21 скилла `f-*`, пяти схем OpenSpec, шести ролей Pi и расширения Pi.

## 0.5.0

- Переработанный стек: 21 скилл с префиксом `f-` вместо 13 `eff-*`.
  Вход — `f-stack`; планирование — `f-proposal`, `f-diagnose`, `f-spec`,
  `f-design`, `f-tasks`; исполнение — `f-apply`, `f-implement`, `f-tdd`,
  `f-refactor`, `f-verify`, `f-review`; вне схем — `f-pr`, `f-qa`, `f-retro`,
  `f-doctor`; сквозные — `f-glossary`, `f-adr`, `f-doubt`; поиск — `f-search`.
- Пять схем OpenSpec: `task`, `lite`, `full`, `deep`, `bugfix`. Артефакты
  `explore`, `finalize`, `retrospective`, `evidence`, `brainstorm`, `adr`
  убраны; `proposal.md` расширен фактами, вариантами, решениями и допущениями;
  `design.md` содержит Gherkin-сценарии проверки.
- `f-apply`: одна рабочая копия на change, задача — в своём субагенте со
  свежим контекстом, после задачи `f-verify` и `f-review`; по умолчанию
  последовательно, параллельно — по просьбе. Координация встроена в `f-apply`.
- `f-retro`: сбор трения и метрик в `docs/retro/ledger.md` из `f-pr` и перед
  архивом; анализ накопленного — по запросу.
- `f-pr` и `f-qa` — отдельные скиллы вне OpenSpec-схем; `f-finish`
  переименован в `f-pr`.
- `contract/route.json` — единственный источник соответствия артефактов
  и скиллов для расширения; проверяется `test/contract.test.sh`.
- `f-doctor` дополнительно проверяет `docs/retro/ledger.md`, `GLOSSARY.md`,
  `docs/adr/`.
- Удалён отчёт пилота `docs/bugfix-pilot.md`.
- [Установка и обновление](https://github.com/effgenij/f-stack/blob/v0.5.0/docs/installation.md) · [Руководство](https://github.com/effgenij/f-stack/blob/v0.5.0/docs/guide.md)

## 0.4.0

- Установка и обновление из корня проекта через `curl | sh` без постоянного клона.
  Скрипт скачивает архив своего тега и проверяет версию до записи в проект.
- 13 скиллов для Pi. Добавлены `eff-debug`, `eff-implement`, `eff-refactor`,
  `eff-orchestrate`, `eff-finish` и `eff-doctor`. Обновлены обе схемы OpenSpec.
- Шесть профилей Pi устанавливаются по флагу `--with-roles`. Для сохранения
  собственных моделей при обновлении пропустите этот флаг.
- Три скрипта на Python 3.9+ для диагностики, обзора репозиториев и компактных
  результатов проверок. Проверка обновлений Graphify и FFF включается по запросу.
- [Установка и обновление](https://github.com/effgenij/f-stack/blob/v0.4.0/docs/installation.md) · [Руководство](https://github.com/effgenij/f-stack/blob/v0.4.0/docs/guide.md)

## 0.3.0

- Семь скиллов для Pi. Новый `eff-plan` помогает согласовать решения, а
  `eff-tasks` разбивает их на проверяемые задачи с зависимостями.
- Две схемы OpenSpec 2.x. `eff-lite` подходит для одной задачи, `eff` добавляет
  design для зависимых задач и изменений контракта.
- `sh install-skills.sh /path/to/project --with-schemas` устанавливает весь набор
  без смены схемы по умолчанию. Для обновления добавьте `--update`. Прежние
  версии заменяемых файлов сохраняются в резервной копии.
- [Установка, обновление и восстановление](https://github.com/effgenij/f-stack/blob/v0.3.0/docs/installation.md).

## 0.2.0

- Expec переименован в effstack. Новый адрес: [effgenij/effstack](https://github.com/effgenij/f-stack).
- Локальный Bugfix для Pi: пять англоязычных скиллов `effstack`, `eff-explore`,
  `eff-tdd`, `eff-verify` и `eff-review`. Установка из клона:
  `sh install-skills.sh /path/to/project`. Коллекции Matt и OpenSpec не требуются.
- Сохранён установщик схем `matt` и `matt-lite`. Переменные `EFFSTACK_HOME`,
  `EFFSTACK_REPO` и `EFFSTACK_REF` имеют приоритет над прежними `EXpec_*`.
- Исправлено создание каталога схем при `install.sh --dry-run`.

## 0.1.2

- `docs/usage.md` — инструкция «как это работает после установки»: выбор
  маршрута, прямой маршрут, `matt-lite` и `matt` пошагово, имплементация,
  PR/мерж/архив, эскалация, состояние, продолжение в другой сессии,
  метарепозиторий, разбор частых сбоев.

## 0.1.1

- Установщик проверяет скиллы Matt во всех возможных местах: проектные
  `.agents/skills`, `.claude/skills`, `.codex/skills`, `.cursor/skills`,
  `.pi/skills` и глобальные те же плюс `~/.pi/agent/skills`. Симлинки
  учитываются. Нет обязательного скилла — ошибка и готовая команда установки.
- Новые флаги: `--check` (только проверка, без записи) и `--no-skills`.
- `EXpec_HOME` подменяет домашний каталог для проверки глобальных скиллов.
- Тест покрывает проверку скиллов, `--check` и симлинки.

## 0.1.0

Первая версия: установщик и две схемы.

- `schemas/matt` — полный маршрут: `proposal` → дельты → `design` → `tasks` →
  apply. `design` требует дельты, чтобы решения опирались на согласованное
  поведение.
- `schemas/matt-lite` — короткий маршрут: `proposal` → дельты → `tasks` (одна
  задача). Эскалация в `matt` правкой `schema:` в `.openspec.yaml`.
- `install.sh` — копирует схемы, ставит `schema: matt`, валидирует; `--dry-run`,
  `--force`, работает из клона и по сети.
- `test/install.test.sh` — смоук-тест: установка, идемпотентность, `--force`,
  `--dry-run`, отказ вне openspec-проекта.
- Документы: `docs/workflow-design.md` (процесс), `docs/storage-map.md` (что где
  хранить), `docs/research.md` (исследование), `docs/skills-audit.md` (аудит 100
  скиллов и автоматизации).
