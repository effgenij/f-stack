# Code Review

## Reviewer

- Agent / model: независимый субагент eff-reviewer/general-purpose в свежем контексте (две модели не использовались; ограничение зафиксировано).
- Reviewed revision and base: рабочее дерево поверх HEAD `404fe4e` (некоммиченные изменения change `orca-ensemble-apply`).

## Checks

- `bash test/contract.test.sh` — ok.
- `bash test/ensemble.test.sh` — ok (plan/brief/delegate/report/sync на фейковом `orca-ensemble`, BLOCKED, mismatch, шаблон team-файла и установка `--with-ensemble`).
- `bash test/extension.test.sh` — ok (позадачный чекбокс-гейт, `checkboxGateBlocker`, `/f-stack permit`, гейт публикующих команд, поток расширения на jiti).
- `bash test/feature.test.sh` — ok (схемы OpenSpec 2.4.1).
- `bash test/skills.test.sh` — ok (установка скиллов, шаблона команды и сетевой сценарий).
- `bash test/tools.test.sh` — ok (`f-doctor`: блок `ensemble`, `ORCA_ENSEMBLE_BIN`, роли, контекст, логи).
- `openspec schema validate task|lite|full|deep|bugfix` — valid.
- `openspec validate orca-ensemble-apply` — valid.
- Пилот на живом Orca (задача 7.2) не выполнялся: требуется отдельное разрешение; CLI `orca-ensemble` в PATH не найден (устанавливается из Orca command palette).

## Findings

Раунд 1 (Verifier: CHANGES_REQUESTED, исправлено):

- High, `skills/f-apply/scripts/ensemble.py`: id ключа не попадал в `title` payload, из-за чего повторный `delegate` и `sync` могли не сопоставить задачу. Исправлено: `[T<key>]` в `title`, запасной разбор ключа без скобок, тесты.
- High, `extensions/f-stack.ts`: глобальный fallback открывал чекбоксы многозадачного change. Исправлено: `checkboxGateBlocker` требует позадачные доказательства для многозадачных change; глобальный fallback только для одно-задачных старых сессий.
- High, `extensions/f-stack.ts`: правка с неизменным числом отмеченных задач обходила гейт. Исправлено: гейт срабатывает на `newlyCheckedTasks(...).length > 0`.
- Medium, `extensions/f-stack-core.ts`: шаблоны публикующих команд пропускали `git -C/-c/--git-dir ... commit/push` и ложно блокировали `git merge-base`. Исправлено, тесты добавлены.
- Medium, `extensions/f-stack.ts`: гейт публикации не работал без активного change. Исправлено: `missingPermissions` проверяется до проверки `changeId`.
- Medium, `specs/apply-ensemble/spec.md`: требование Team Profile File требовало роль `coordinator` и модели в шаблоне. Спецификация и proposal/design приведены в соответствие с шаблоном (lead + 4 роли, `model` опционален).
- Low: `sync` в design и внешний запуск в skill/docs приведены к фактическим полям/флагам.

Раунд 2 (Verifier: APPROVED):

- Low, `extensions/f-stack.ts`: суффикс причины блокировки упоминал артефакт ревью в неподходящей ветке — суффикс удалён.
- Low, `extensions/f-stack-core.ts`: legacy fallback считал задачи по старому тексту — теперь считает по новому тексту; `git commit-tree`/`push-lfs` больше не блокируются.
- Low, `skills/f-doctor/scripts/doctor.py`: добавлен учёт `ORCA_ENSEMBLE_BIN`.
- Pre-existing: замечаний, требующих изменения, нет. Гейт публикации остаётся эвристикой по командной строке (зафиксировано в рисках design.md).

## Принятие живого пилота владельцем

- 2026-12-22 владелец сообщил, что вручную провёл пилот первой версии и
  результат корректен. Задача 7.2 принята на основании этого подтверждения.
- Отдельный run report владелец не предоставил; ссылка на него и повторный
  запуск агентом отсутствуют. Это ограничение evidence зафиксировано явно.

## Verdict

Verdict: APPROVED
