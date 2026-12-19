# Чужие OpenSpec-схемы: обзор примеров

Снимок: декабрь 2026. Схемы склонированы и прочитаны локально; ссылки ведут
на конкретные `schema.yaml` или каталог схемы в `main`/`master` репозитория.
Сам OpenSpec в актуальном `main` поставляет только встроенную схему
`spec-driven` ([schema.yaml](https://github.com/Fission-AI/OpenSpec/blob/main/schemas/spec-driven/schema.yaml));
остальное — проектные и пользовательские схемы. Формат описан в
[документации OpenSpec](https://openspec.dev/docs/schemas/schema-yaml).

## Коллекция intent-driven-dev

Репозиторий [intent-driven-dev/openspec-schemas](https://github.com/intent-driven-dev/openspec-schemas) —
5 схем, каждая в `openspec/schemas/<name>/`: `schema.yaml`, `templates/`,
`README.md` и `skills.txt`.

| Схема | Поток артефактов | Что интересного |
| --- | --- | --- |
| [`minimalist`](https://github.com/intent-driven-dev/openspec-schemas/blob/main/openspec/schemas/minimalist/schema.yaml) | `specs → tasks` | 19 строк YAML, без `instruction` — всё держится на шаблонах; спеки как user stories с Given/When/Then |
| [`spec-driven-with-adr`](https://github.com/intent-driven-dev/openspec-schemas/blob/main/openspec/schemas/spec-driven-with-adr/schema.yaml) | `proposal → specs, design → adr → tasks` | 342 строки; формат delta-спеков, ловушки `MODIFIED` и правила ADR вшиты в `instruction` |
| [`behaviour-driven`](https://github.com/intent-driven-dev/openspec-schemas/blob/main/openspec/schemas/behaviour-driven/schema.yaml) | `proposal → specs, design → tasks` | Gherkin-сценарии в OpenSpec-дельтах |
| [`intent-driven`](https://github.com/intent-driven-dev/openspec-schemas/blob/main/openspec/schemas/intent-driven/schema.yaml) | `proposal → specs, design → adr → tasks` | в `instruction` прямая ссылка на скилл: «invoke the `architectural-decision-records` skill» |
| [`event-driven`](https://github.com/intent-driven-dev/openspec-schemas/blob/main/openspec/schemas/event-driven/schema.yaml) | `event-storming → event-modeling → specs → design → asyncapi → tasks` | не-markdown артефакт `template: asyncapi.yaml` с validation gate в комментарии |

Их соглашения:

- `skills.txt` — собственный манифест коллекции (список companion-скиллов для
  установщика), не часть OpenSpec CLI. Устанавливается отдельно по
  [AGENT_INSTALL.md](https://github.com/intent-driven-dev/openspec-schemas/blob/main/AGENT_INSTALL.md).
- `adr` — change-local манифест `adr.md` в `openspec/changes/<change>/`;
  долговечные ADR пишутся в `<repo>/adr/` и не редактируются (новая запись
  замещает старую через `Supersedes`).
- Обязательный `openspec schema validate <name>` перед PR.

## Другие примеры

| Схема | Поток артефактов | Что интересного |
| --- | --- | --- |
| [`tdd`](https://gist.github.com/iobuhov/7ccd8680c73bb7ae8cb302404118a371) (gist) | `proposal → tests → implementation → docs` | `apply.requires: [tests, implementation]`, а `tracks: tests.md` — трекается не `tasks.md` |
| [`anvil`](https://github.com/jikkujoyce/openspec-schemas/blob/main/schemas/anvil/schema.yaml) | `proposal → specs → design → review → test-plan → tasks → verify` | review-артефакт до задач как состязательный гейт; `verify.md` после |
| [`tempa-spec`](https://github.com/hash-id/openspec-schema/blob/master/openspec/schemas/tempa-spec/schema.yaml) | `proposal → specs → design → tasks → align` | `apply.requires: [align]` — отдельный выравнивающий артефакт-гейт перед кодом |
| [`SuperSpec`](https://github.com/danielhanold/superspec/blob/main/openspec/schemas/superspec/schema.yaml) | `brainstorm → proposal → design, specs → tasks → plan → apply.md → verify → finalize` | `apply`/`verify`/`finalize` — сами артефакты после планирования; гейт `apply.requires: [plan]` |
| [`superpowers-bridge`](https://github.com/JiangWay/openspec-schemas/tree/main/superpowers-bridge) | `brainstorm → proposal → design, specs → tasks → plan → verify → retrospective` | ретро как артефакт; в `templates/` ещё `adopters/CLAUDE.md.fragment.md` — файлы вне артефактов |
| [`stdd`](https://github.com/lixwen/stdd-demo/blob/main/openspec/schemas/stdd/schema.yaml) | `brainstorm → proposal → design, specs → tasks → plan` | apply через git worktree; 6 артефактов + apply |
| [`ml-research`](https://github.com/idealo/openspec-schemas/blob/main/openspec/schemas/ml-research/schema.yaml) | `proposal → design → evaluation → tasks → specs` | `specs` *после* `evaluation`; схема версионируется тегами и CHANGELOG |
| [`qrspi`](https://github.com/kmhalvin/openspec-schemas/blob/main/openspec/schemas/qrspi/schema.yaml) / [`subagent-spec-driven`](https://github.com/kmhalvin/openspec-schemas/blob/main/openspec/schemas/subagent-spec-driven/schema.yaml) | цепочки из 9 и 16 артефактов, пары `*-prep` → результат | артефакты генерируют в `.instructions/`, `.research/`, `.alignment/`; `apply.requires: [draft-plan]`, `tracks: plan.md` |
| [`e2e-runbooks`](https://github.com/Lukk17/openspec-schemas/blob/master/openspec/schemas/e2e-runbooks/schema.yaml) | `proposal → test-spec → tasks-template → run` | `tracks: run.md`; в `templates/` — `scaffold/` с README, fixtures и gitignore, не привязанные к артефактам |
| [`gitlab-tracked`](https://github.com/ricoyudog/openspec_gitflow_modified/blob/master/openspec/schemas/gitlab-tracked/schema.yaml) / [`github-tracked`](https://github.com/ricoyudog/openspec_gitflow_modified/blob/master/openspec/schemas/github-tracked/schema.yaml) | `proposal → specs → design → tasks` | `apply.instruction` с issue-dashboard и checkpoint-ами в GitLab/GitHub |
| [`spec-driven` shadow](https://github.com/rlch/dotfiles/blob/main/dot_local/share/openspec/schemas/spec-driven/schema.yaml) | `proposal → specs → design → tasks` | копия встроенной схемы в пользовательском каталоге: порядок поиска project > user > package |

## Что из этого следует для f-stack

1. **`tracks` не обязан быть `tasks.md` в корне.** В четырёх схемах из обзора
   (`tdd`, `qrspi`, `subagent-spec-driven`, `e2e-runbooks`) трекается
   `tests.md`, `plan.md` или `run.md`. `extensions/f-stack.ts` сейчас читает
   `openspec/changes/<id>/tasks.md` напрямую — для чужих схем это ограничение;
   путь стоит брать из состояния OpenSpec (`apply.tracks`).
2. **Артефакты после apply — существующая практика.** `verify.md`,
   `finalize.md`, `retrospective.md`, `align.md` в чужих схемах — то же, что
   `bugfix/evidence.md` у нас: DAG это допускает, потому что `apply.requires`
   указывает только на planning-артефакт.
3. **Шаблоны бывают вложенными и не-markdown.** `minimalist` кладёт
   `templates/specs/spec.md`, `event-driven` — `asyncapi.yaml`, есть
   `scaffold/` и `adopters/`. `install-skills.sh` копирует только плоские
   `templates/*.md`; для чужих схем установка была бы неполной.
4. **Схемой можно управлять процессом очень агрессивно** (16 артефактов,
   prep/draft-пары), но `instruction` в apply остаётся текстовой подсказкой, а
   не принуждением — это отмечают и авторы разборов TDD-схем. Короткие схемы
   плюс гейты в расширении дешевле длинного конвейера артефактов.
5. **Гейт-артефакт перед apply** (`align`, `review`, `test-plan`) — рабочая
   альтернатива нашему `/f-stack apply`, но слабее: файл пишет та же модель, а не
   человек.

Наши схемы (`schemas/`): `task` (`tasks.md`), `lite` (`proposal → specs →
tasks`), `full` (`+ design`), `bugfix` (`specs → tasks → evidence`). Ближе
всего чужие примеры к `minimalist` (короткий план без proposal) и к
`SuperSpec`/`anvil` по пост-apply артефактам.

## Источники

- [OpenSpec: schema.yaml](https://openspec.dev/docs/schemas/schema-yaml),
  [Schemas](https://openspec.dev/docs/customize-schemas),
  [concepts.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/concepts.md),
  [customization.md](https://github.com/Fission-AI/OpenSpec/blob/main/docs/customization.md)
- [intent-driven-dev/openspec-schemas](https://github.com/intent-driven-dev/openspec-schemas)
  и разбор [OpenSpec Custom Schemas](https://intent-driven.dev/blog/2026/02/12/openspec-custom-schemas/)
- [iobuhov/tdd gist](https://gist.github.com/iobuhov/7ccd8680c73bb7ae8cb302404118a371)
- [jikkujoyce/openspec-schemas](https://github.com/jikkujoyce/openspec-schemas),
  [hash-id/openspec-schema](https://github.com/hash-id/openspec-schema),
  [danielhanold/superspec](https://github.com/danielhanold/superspec),
  [JiangWay/openspec-schemas](https://github.com/JiangWay/openspec-schemas),
  [lixwen/stdd-demo](https://github.com/lixwen/stdd-demo),
  [idealo/openspec-schemas](https://github.com/idealo/openspec-schemas),
  [kmhalvin/openspec-schemas](https://github.com/kmhalvin/openspec-schemas),
  [Lukk17/openspec-schemas](https://github.com/Lukk17/openspec-schemas),
  [ricoyudog/openspec_gitflow_modified](https://github.com/ricoyudog/openspec_gitflow_modified),
  [rlch/dotfiles](https://github.com/rlch/dotfiles)
- [Advanced OpenSpec: Expanded Workflows, Verify Loops, and Custom Schemas](https://luismori.dev/article/advanced-openspec-expanded-workflows-custom-schemas)
