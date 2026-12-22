# f-stack

Личный набор инженерных скиллов и процессов разработки с AI-агентами поверх
[OpenSpec](https://github.com/Fission-AI/OpenSpec).

Автор: [effgenij](https://github.com/effgenij).

[Руководство пользователя](docs/guide.md) · [Установка и обновление](docs/installation.md)

## Установка в проект

В поставке 22 скилла `f-*`, шесть ролей Pi, расширение Pi и четыре схемы OpenSpec.
Выполните в корне проекта. Для локальной правки или багфикса не нужны
OpenSpec и постоянный клон f-stack.

```sh
curl -fsSL https://raw.githubusercontent.com/effgenij/f-stack/v0.6.0/install-skills.sh | sh -s -- .
pi
```

Разрешите Pi загрузить инструкции доверенного проекта. В уже открытой сессии
выполните `/reload`. Примеры запросов:

```text
/skill:f-stack Разберись, почему падает экспорт пустого списка. Без правок.
/skill:f-stack Исправь экспорт пустого списка: нужен файл только с заголовками.
```

Для независимого ревью откройте **новую сессию** в том же проекте без истории
автора и передайте требование и базу сравнения:

```text
/skill:f-review Проверь весь diff относительно HEAD. Пустой список должен дать файл только с заголовками.
```

Можно отдельно вызвать `/skill:f-explore`, `/skill:f-tdd` и `/skill:f-verify`.
Скиллы задают инструкции агенту. Установка копирует `SKILL.md` и скрипты
в `.agents/skills/<имя>/`. Одинаковые файлы пропускаются. При конфликте
или симлинке установка останавливается до копирования. Сравните отличающиеся
файлы вручную. Для удаления уберите только добавленные каталоги после проверки
локальных изменений.

## Планирование фич с OpenSpec

Для обсуждения достаточно обычной установки. Чтобы оформлять изменения, используйте OpenSpec 2.x. В уже
инициализированном проекте повторять `openspec init` не нужно.

```sh
curl -fsSL https://raw.githubusercontent.com/effgenij/f-stack/v0.6.0/install-skills.sh | sh -s -- . --with-schemas
openspec schema validate task
openspec schema validate lite && openspec schema validate full && openspec schema validate bugfix
```

Флаг добавляет схемы в `openspec/schemas/` без смены схемы по умолчанию.
Для обновления добавьте `--update`. Установщик сохранит прежние версии
заменяемых файлов и выведет путь к резервной копии. Локальные правки автоматически
не объединяются. [Пошаговая инструкция](docs/installation.md#обновление).

```text
/skill:f-proposal Предложи варианты фильтра по статусу. Пока без файлов.
/skill:f-tasks Разбей согласованное решение на задачи. Покажи черновик.
```

После согласования попросите оформить change. `f-stack` предложит схемы
и создаст change с выбранной: `task` — правка без смены поведения; `lite` —
одно локальное поведение (proposal → specs → tasks); `full` — смена контракта
или зависимые задачи (добавляется design); `bugfix` — подтверждённый дефект
(proposal с диагнозом → specs → tasks). Реализация требует отдельного Apply.

Для явного запроса планирования `lite`/`full` через Orca Ensemble есть
[f-stack-plan](skills/f-stack-plan/SKILL.md): он создаёт отдельный worktree
метарепозитория и запускает команду `f-stack-plan` (lead, explorer, writer,
doubt), которая доводит артефакты до согласованного плана и останавливается
до Apply. Подробности — в [процессах](docs/workflows.md) и
[ADR-0004](docs/adr/0004-orca-ensemble-plan.md).

## Как это работает

Для запроса «экспорт падает на пустом списке» агент проверяет ожидаемое
поведение, воспроизводит ошибку и после разрешения исправляет её с регрессионным
тестом. Заводить change для восстановления известного поведения не требуется.

Если запрос меняется на «запрети экспорт пустого списка», нужно согласовать
новое поведение. Агент предлагает решение, а не начинает обязательное интервью.
После согласования OpenSpec хранит требования, задачи и прогресс. Разрешение на
реализацию (Apply) даёт человек.

Точка входа — `f-stack`. Скиллы имеют префикс `f-`. Механическую работу поручаем
готовым инструментам и небольшим скриптам, координацию — скиллу без своего движка
стадий.

## Маршруты

| Входная задача | Процесс | OpenSpec |
| --- | --- | --- |
| Очевидная правка | TODO агента → правка → проверка diff и результата | Нет / `task` |
| Баг | При необходимости диагностика → RED → GREEN → Refactor → проверка и ревью | `bugfix` или без change |
| Небольшая фича | proposal → specs → tasks → Apply | `lite` |
| Большая фича или изменение контракта | proposal → specs → design → tasks → Apply | `full` |

`f-proposal` согласует решение и пишет `proposal.md`; `f-diagnose` выясняет
причину дефекта и тоже пишет `proposal.md`; `f-spec` пишет дельту поведения;
`f-design` — техническое решение с Gherkin-сценариями; `f-tasks` — задачи.
`f-apply` ведёт Apply: одна рабочая копия на change, каждая задача — в своём
субагенте, после задачи `f-verify` и `f-review`; последовательно по умолчанию,
параллельно — по просьбе. `f-glossary`, `f-adr`, `f-doubt` — сквозные.
Вне схем: `f-pr` (коммит, push, PR), `f-qa` (проверка на реальном бэкенде),
`f-retro` (ledger `docs/retro/ledger.md`), `f-doctor` (диагностика окружения).

## Маршруты и контракт

Пути схем, соответствие артефактов скиллам и условия гейтов сведены в
[`contract/route.json`](contract/route.json). Это единственный источник
для расширения: имена схем и артефактов в `extensions/` не зашиты.
Согласованность проверяет `bash test/contract.test.sh`.

Legacy-схемы `matt`, `matt-lite` и прежний `install.sh` перенесены в ветку
`archive/expec-legacy`. Почему отказались от отдельного движка — в
[ADR-0001](docs/adr/0001-openspec-state.md).

## Документы

- [ROADMAP.md](ROADMAP.md) — направления и порядок развития.
- [docs/roadmap-details.md](docs/roadmap-details.md) — подробные варианты,
  результаты ранних пилотов и источники для будущих changes.
- [docs/redesign-decisions.md](docs/redesign-decisions.md) — согласованные
  решения по переработке стадий и скиллов, источники идей.
- [docs/methodology.md](docs/methodology.md) — границы и принципы методологии.
- [docs/workflows.md](docs/workflows.md) — целевые процессы и точки решений.
- [docs/skills-planning-and-orchestration.md](docs/skills-planning-and-orchestration.md)
  — сравнение lplan, grilling, propose, orchestration и deterministic scripts.
- [docs/skills-audit.md](docs/skills-audit.md) — аудит внешних референсов.
- [docs/research.md](docs/research.md) — исследование OpenSpec, Pi и окружения.
- [docs/storage-map.md](docs/storage-map.md) — правила хранения артефактов.

## Разработка

Рабочая ветка — `develop`, стабильные точки помечаются тегами. Версия переходной
ветки указана в [VERSION](VERSION), история релизов — в [CHANGELOG.md](CHANGELOG.md).

Проверки без сети. Для скриптов нужен Python 3.9+, для двух последних команд — OpenSpec 2.x.

```sh
bash test/skills.test.sh
bash test/tools.test.sh
bash test/contract.test.sh
bash test/extension.test.sh
bash test/feature.test.sh
```

## Лицензия

MIT, см. [LICENSE](LICENSE) и [CREDITS.md](CREDITS.md).
