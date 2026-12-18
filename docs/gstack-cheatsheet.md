# GStack: шпаргалка

Краткая карта команд gstack для личных проектов. GStack не является обязательной частью Expec: вызывай его отдельно, когда нужен продуктовый, архитектурный, UX-, QA- или release-review.

## Быстрый выбор

| Ситуация | Команда | Результат |
|---|---|---|
| Есть идея, непонятно, что строить | `/office-hours` | Product/design doc, проблема, scope, альтернативы |
| Нужно проверить амбицию и scope | `/plan-ceo-review` | CEO/founder review: expand, select, hold или reduce scope |
| Нужно проверить архитектуру плана | `/plan-eng-review` | Архитектура, data flow, edge cases, тесты, performance |
| План затрагивает UI/UX | `/plan-design-review` | UX/design review плана до реализации |
| Нужен полный прогон плановых review | `/autoplan` | CEO + design + engineering + DX reviews |
| Код уже написан, нужен review diff/PR | `/review` | Pre-landing code review и findings |
| Нужно проверить приложение | `/qa` | QA, воспроизведение, фиксы и повторная проверка |
| Нужно только найти и описать баги | `/qa-only` | QA report без исправлений |
| Нужна работа с браузером | `/browse` | Открыть, исследовать и проверить страницу |
| Нужно выпустить PR/изменения | `/ship` | Проверки, review, commit, push, PR |
| Нужно merge + deploy + проверка | `/land-and-deploy` | Полный release flow |
| После deploy нужно наблюдение | `/canary` | Post-deploy/canary checks |
| Сломалось и причина неясна | `/investigate` | Систематическая диагностика и исправление |
| Нужен second opinion другой модели | `/codex` | Независимый cross-model review |
| Нужен performance review | `/benchmark` | Web performance benchmark |
| Нужен security review | `/cso` | Security audit |
| Нужно обновить документацию после релиза | `/document-release` | Docs для shipped изменения |
| Нужны docs с нуля | `/document-generate` | Генерация документации |
| Нужно подвести итоги | `/retro` | Ретроспектива работы |

> Имена могут иметь префикс `/gstack-`, если включён `SKILL_PREFIX`.

---

## Основные команды

### `/office-hours`

**Когда:** новая продуктовая идея, side project, open-source задумка, вопрос «стоит ли это строить?».  
**Не когда:** уже есть согласованный OpenSpec change, понятный bugfix или механический refactor.

Что делает:

- выясняет реальную проблему и текущий способ её решения;
- проверяет пользователя, боль и узкий wedge;
- предлагает несколько подходов;
- фиксирует design doc;
- не пишет код.

Результат переносится в `openspec/changes/<id>/proposal.md` или `design.md`. GStack design doc не должен становиться вторым backlog.

### `/plan-ceo-review`

**Когда:** нужно проверить, достаточно ли амбициозен продуктовый план или, наоборот, scope раздут.

Режимы:

- **SCOPE EXPANSION** — искать 10x-версию;
- **SELECTIVE EXPANSION** — сохранить план и выбрать полезные расширения;
- **HOLD SCOPE** — не добавлять новое, но найти пробелы;
- **SCOPE REDUCTION** — оставить минимальный полезный результат.

Проверяет:

- правильность проблемы;
- цену бездействия;
- уже существующее решение;
- пользовательский результат;
- отложенные элементы и будущий вред.

Использовать до финального `tasks.md`, а не после реализации.

### `/plan-eng-review`

**Когда:** план уже сформирован, но до начала кода нужно проверить инженерную реализацию.

Проверяет:

- ownership состояния;
- архитектурные seams и data flow;
- ошибки, пустые состояния и retries;
- зависимости и интеграции;
- тестовую стратегию;
- performance и observability;
- rollback/partial deploy, если применимо.

Для Expec: результат должен попасть в `design.md`, ADR или решение в текущем change.

### `/plan-design-review`

**Когда:** задача меняет пользовательский интерфейс, workflow, визуальную иерархию или responsive behavior.

Проверяет:

- information architecture;
- user flow;
- states: loading, empty, error, success;
- accessibility;
- responsive layout;
- consistency с design system;
- конкретность плана для реализации.

Не нужен для backend-only и механических изменений.

### `/autoplan`

**Когда:** нужен полный автоматический review-проход по существующему плану.

Обычно включает CEO, design, engineering и developer-experience review. Подходит для крупных личных изменений. Для обычной задачи лучше вызвать один нужный review, а не весь pipeline.

---

## Проверка кода и продукта

### `/review`

**Когда:** есть diff, ветка или PR перед merge.

Ищет не только style issues:

- ошибки в control flow;
- пропущенные edge cases;
- SQL/data safety;
- trust-boundary проблемы;
- conditional side effects;
- race conditions;
- несоответствие acceptance criteria;
- тесты, которые не проверяют заявленное поведение.

Результат: findings с severity и evidence. Исправление не считается проверенным без повторной проверки.

### `/qa`

**Когда:** нужно проверить, работает ли реальное приложение.

Поверхности:

- browser;
- API;
- CLI;
- jobs/workers;
- webhooks.

Режимы:

- **Quick** — critical/high;
- **Standard** — плюс medium, по умолчанию;
- **Exhaustive** — плюс low/cosmetic;
- **Regression** — проверка ранее найденной проблемы.

QA flow:

```text
baseline
→ exploratory probes
→ report findings
→ reproduce
→ regression test
→ minimal fix
→ re-test
→ commit verified fix
→ final report
```

Для браузерной QA нужны реальные evidence: screenshots, состояние страницы, console/network или другой подтверждающий результат.

### `/qa-only`

То же исследование, но без исправлений. Использовать, когда нужен независимый список проблем перед тем, как решать, что чинить.

### `/browse`

Только браузерное взаимодействие: открыть страницу, пройти flow, снять screenshot, посмотреть визуальное состояние или проверить live site. Если задача «найти баги и исправить», использовать `/qa`, а не `/browse`.

---

## Release-команды

### `/ship`

**Когда:** пользователь явно решил отправить изменения.

Типичный порядок:

```text
detect platform/base
→ inspect status
→ run checks
→ review diff
→ version/changelog, если принято в проекте
→ commit
→ push
→ create PR
```

`/ship` не означает автоматический merge или deploy без отдельного разрешения.

### `/land-and-deploy`

Использовать, когда одной командой нужен путь от готового PR до merge, deploy и проверки. Это более опасный flow: применим только при явном запросе.

### `/canary`

После deploy:

- проверить доступность;
- проверить ключевые пользовательские flows;
- посмотреть ошибки/метрики;
- убедиться, что поведение не ухудшилось.

### `/retro`

После завершённого цикла: что сделали, где были задержки, какие решения и практики стоит сохранить.

---

## Диагностика и специализированные проверки

| Команда | Когда |
|---|---|
| `/investigate` | Причина бага или failing test неизвестна; нужен гипотезо-ориентированный debug |
| `/codex` | Нужна независимая модель для second opinion/review |
| `/cso` | Security, OWASP, trust boundaries, secrets, auth |
| `/benchmark` | Page speed или performance regression |
| `/benchmark-models` | Сравнение моделей на одной задаче/наборе задач |
| `/devex-review` | Audit developer experience: time-to-hello-world, CLI/API/SDK |
| `/test-audit` | Найти низкоценные или дублирующие тесты |
| `/deslop-shared-libs` | Найти код, который стоит вынести в общую библиотеку |
| `/document-generate` | Написать документацию к модулю/фиче |
| `/document-release` | Обновить docs после shipped изменения |
| `/eval-plan` | Спроектировать и preregister платный eval |

---

## Рекомендуемые сценарии для личных проектов

### Новая продуктовая идея

```text
/office-hours
→ принять результат
→ перенести решения в OpenSpec proposal/design
→ /plan-ceo-review, если scope спорный
→ /plan-eng-review
→ OpenSpec tasks
```

### Понятная фича без продуктовой неопределённости

```text
OpenSpec clarify/spec/design/tasks
→ /plan-eng-review при архитектурном риске
→ реализация
→ /review
→ /qa для пользовательского flow
```

### Большая UI-фича

```text
/office-hours или OpenSpec
→ /plan-design-review
→ /plan-eng-review
→ реализация
→ /review
→ /qa
```

### Баг после реализации

```text
/investigate
→ regression test
→ fix
→ /review
→ /qa или regression QA
```

### Готово к PR

```text
/review
→ /qa
→ /ship
```

### Готово к production

```text
/ship
→ /canary
```

---

## Что не делать

- Не запускать `/autoplan` на каждую мелкую задачу.
- Не запускать `/office-hours` для уже принятого bugfix.
- Не заменять `/review` браузерной проверкой.
- Не считать зелёные unit tests доказательством корректности пользовательского flow.
- Не использовать `/ship` как синоним «сделать всё без подтверждений».
- Не превращать gstack design docs в альтернативное хранилище задач.
- Не запускать одновременно несколько конкурирующих планировщиков без причины.

## Связь с Expec

```text
GStack result
  → решение пользователя
  → proposal.md / design.md / ADR / tasks.md
```

GStack не владеет OpenSpec lifecycle. Он вызывается отдельно и возвращает findings или решения в текущий OpenSpec change.

| GStack | Куда переносить результат |
|---|---|
| `/office-hours` | `proposal.md`, иногда `design.md` |
| `/plan-ceo-review` | `proposal.md`, scope decisions, `TODOS.md` |
| `/plan-eng-review` | `design.md`, ADR, tasks acceptance |
| `/plan-design-review` | `design.md`, UI acceptance scenarios |
| `/review` | evidence/review report, исправления в коде |
| `/qa` | QA report, regression test, evidence |
| `/ship` | PR, changelog, release evidence |
| `/retro` | project learnings или отдельный retro report |

## Минимальный выбор

Если сомневаешься:

```text
Новая идея?       /office-hours
Неясный scope?    /plan-ceo-review
Неясная техника?  /plan-eng-review
Есть UI?           /plan-design-review
Есть diff?         /review
Нужно тестировать? /qa
Нужно отправить?  /ship
Причина бага неясна? /investigate
```
