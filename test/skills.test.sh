#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
project="$tmp/clean project"
mkdir "$project"
export HOME="$tmp/home"
install_skills() { sh "$root/install-skills.sh" "$project" "$@"; }
install_skills
[[ ! -e "$project/openspec" ]]
skills="$project/.agents/skills"
diff -r "$root/skills" "$skills"
for name in f-stack f-stack-plan f-explore f-search f-proposal f-diagnose f-spec f-design \
	f-tasks f-apply f-implement f-tdd f-refactor f-verify f-review f-pr f-qa \
	f-retro f-adr f-glossary f-doubt f-doctor; do
	file="$skills/$name/SKILL.md"
	grep -qx "name: $name" "$file"
	grep -q '^description: .' "$file"
	while read -r link; do
		[[ -f "$skills/$name/$link" ]] || { echo "Broken link in $file: $link" >&2; exit 1; }
	done < <(grep -Eo '\.\./[a-z-]+/SKILL\.md' "$file" || true)
done
mkdir "$project/openspec"
echo 'schema: custom' > "$project/openspec/config.yaml"
install_skills
diff -r "$root/skills" "$skills"
grep -qx 'schema: custom' "$project/openspec/config.yaml"

# A conflict at the end of the list must stop the whole installation.
rm -r "$skills/f-stack"
echo 'local edit' > "$skills/f-review/SKILL.md"
if install_skills; then exit 1; fi
grep -qx 'local edit' "$skills/f-review/SKILL.md"
[[ ! -e "$skills/f-stack" ]]
mkdir "$tmp/outside"
ln -s "$tmp/outside" "$skills/f-stack"
if install_skills; then exit 1; fi
if install_skills --update; then exit 1; fi
[[ ! -e "$tmp/outside/SKILL.md" ]]
unlink "$skills/f-stack"
# A late conflict must not leave a partial backup or modify the project.
mv "$skills/f-tasks/SKILL.md" "$tmp/original"
mkdir "$skills/f-tasks/SKILL.md"
if install_skills --update; then exit 1; fi
if [[ -e "$HOME/.local/state/f-stack/backups" || -e "$skills/f-stack" ]]; then
	echo "late conflict left a partial backup or changed the project" >&2
	exit 1
fi
grep -qx 'local edit' "$skills/f-review/SKILL.md"
rmdir "$skills/f-tasks/SKILL.md"
mv "$tmp/original" "$skills/f-tasks/SKILL.md"
echo keep > "$skills/f-review/notes.txt"
install_skills --update
cmp "$root/skills/f-review/SKILL.md" "$skills/f-review/SKILL.md"
grep -qx keep "$skills/f-review/notes.txt"
shopt -s nullglob
backups=("$HOME"/.local/state/f-stack/backups/*)
[[ ${#backups[@]} == 1 ]]
grep -qx 'local edit' "${backups[0]}/.agents/skills/f-review/SKILL.md"
install_skills --update
again=("$HOME"/.local/state/f-stack/backups/*)
[[ ${#again[@]} == 1 ]]
[[ -f "$skills/f-stack/SKILL.md" ]]
# Exercise sh -s from the target directory, without a network dependency.
mkdir -p "$tmp/bin" "$tmp/downloads" "$tmp/network project/openspec"
export TMPDIR="$tmp/downloads" PATH="$tmp/bin:$PATH" ARCHIVE="$tmp/source.tar.gz"
RELEASE_TAG="v$(<"$root/VERSION")"
export RELEASE_TAG
tar -czf "$ARCHIVE" -C "$root/.." "${root##*/}/skills" "${root##*/}/schemas" "${root##*/}/agents" "${root##*/}/templates" "${root##*/}/VERSION"
cat > "$tmp/bin/curl" <<'STUB'
#!/bin/sh
[ "$2" = "https://codeload.github.com/effgenij/f-stack/tar.gz/refs/tags/$RELEASE_TAG" ] || exit 23
cat "$ARCHIVE"
exit "${CURL_STATUS:-0}"
STUB
chmod +x "$tmp/bin/curl"
cd "$tmp/network project"
pipe_install() { cat "$root/install-skills.sh" | sh -s -- . --with-schemas "$@"; }
pipe_install --with-roles --with-ensemble
diff -r "$root/agents" .pi/agents
diff -r "$root/skills" .agents/skills
diff "$root/templates/teams/f-stack-apply.team.json" .agents/teams/f-stack-apply.team.json
diff "$root/templates/teams/f-stack-plan.team.json" .agents/teams/f-stack-plan.team.json
for schema_dir in openspec/schemas/*; do
	[ "${schema_dir##*/}" != deep ] || exit 1
done
diff -r "$root/schemas/full" openspec/schemas/full
diff -r "$root/schemas/lite" openspec/schemas/lite
diff -r "$root/schemas/task" openspec/schemas/task
diff -r "$root/schemas/bugfix" openspec/schemas/bugfix
echo edited > .agents/skills/f-proposal/SKILL.md
cp -R . "$tmp/before"
if CURL_STATUS=22 pipe_install --update; then exit 1; fi
diff -r "$tmp/before" .
printf 'invalid archive\n' > "$tmp/broken.tar.gz"
if ARCHIVE="$tmp/broken.tar.gz" pipe_install --update; then exit 1; fi
diff -r "$tmp/before" .
mkdir "$tmp/wrong"
echo 0.3.0 > "$tmp/wrong/VERSION"
tar -czf "$tmp/wrong.tar.gz" -C "$tmp" wrong/VERSION
if ARCHIVE="$tmp/wrong.tar.gz" pipe_install --update 2> "$tmp/reason"; then exit 1; fi
grep -Fq "Архив не соответствует $RELEASE_TAG" "$tmp/reason"
diff -r "$tmp/before" .
pipe_install --update
diff -r "$root/skills" .agents/skills
cmp "$root/templates/teams/f-stack-apply.team.json" .agents/teams/f-stack-apply.team.json
cmp "$root/templates/teams/f-stack-plan.team.json" .agents/teams/f-stack-plan.team.json
[[ -z $(ls -A "$TMPDIR") ]]
echo 'ok: clean project, repeat, config, conflict, symlink, update, backup and stdin'
