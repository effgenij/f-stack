#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" TMPDIR="$tmp" PYTHONDONTWRITEBYTECODE=1
mkdir -p "$HOME" "$tmp/demo project"
cd "$tmp/demo project"
sh "$root/install-skills.sh" . >/dev/null
[[ ! -e .pi && ! -e openspec ]]
skills=.agents/skills
doctor="$skills/f-doctor/scripts/doctor.py"
context="$skills/f-search/scripts/context.py"
check="$skills/f-verify/scripts/check.py"
python3 "$doctor" --json > "$tmp/report"
python3 - "$tmp/report" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
assert r['skills']['missing'] == [] and r['skills']['found'] == 22
assert r['missing_helpers'] == []
assert r['fff']['session'] == 'unknown' and r['updates'] == 'not checked'
assert r['schemas']['full'] == 'missing' and r['schemas']['task'] == 'missing'
assert set(r['schemas']) == {'task', 'lite', 'full', 'bugfix'}
assert set(r['ensemble']) == {'orca', 'agent_team', 'orca_ensemble', 'socket'}
assert all(isinstance(v, bool) for v in r['ensemble'].values())
PY
# Exercise registry parsing without contacting external services.
python3 - "$doctor" <<'PY'
import importlib.util, sys
from unittest.mock import patch
from pathlib import Path
from types import SimpleNamespace
spec = importlib.util.spec_from_file_location('doctor', sys.argv[1])
d = importlib.util.module_from_spec(spec)
spec.loader.exec_module(d)
args = SimpleNamespace(fff='available', updates=False)
with patch.object(d, 'HTTPSConnection') as https:
    assert d.inspect(Path.cwd(), args)['fff']['session'] == 'available'
    with patch.object(d.shutil, 'which', return_value=None):
        missing = d.inspect(Path.cwd(), args)['ensemble']
        assert missing == {'orca': False, 'agent_team': False, 'orca_ensemble': False, 'socket': False}
        d.ensemble_status()
        import os, tempfile
        with tempfile.NamedTemporaryFile() as binary:
            os.chmod(binary.name, 0o755)
            with patch.dict(os.environ, {'ORCA_ENSEMBLE_BIN': binary.name}):
                assert d.ensemble_status()['orca_ensemble'] is True
    https.assert_not_called()
    response = https.return_value.getresponse.return_value
    response.status = 200
    response.read.side_effect = [b'{"info":{"version":"0.10.0"}}', b'{"version":"1.0.0"}', OSError()]
    assert d.version_status('0.9.9', d.latest_version('graphify')) == 'available: 0.10.0'
    assert d.version_status('1.0.0', d.latest_version('pi-fff')) == 'no newer release'
    assert d.version_status('1.0.0', d.latest_version('graphify')) == 'not checked'
PY
mv "$skills/f-diagnose" "$tmp/hidden"
if python3 "$doctor" --json > "$tmp/report"; then exit 1; fi
grep -q f-diagnose "$tmp/report"
mv "$tmp/hidden" "$skills/f-diagnose"
sh "$root/install-skills.sh" . --with-roles >/dev/null
diff -r "$root/agents" .pi/agents
for name in coordinator explorer implementer verifier debugger reviewer; do
	grep -q '^model: ' ".pi/agents/f-$name.md"
done
echo custom >> .pi/agents/f-reviewer.md
sh "$root/install-skills.sh" . --update >/dev/null
grep -qx custom .pi/agents/f-reviewer.md
mkdir -p 'Repos/product a/graphify-out' Repos/skip repos/product-b
git -C 'Repos/product a' init -q
git -C repos/product-b init -q
echo '{}' > 'Repos/product a/graphify-out/graph.json'
python3 "$context" > "$tmp/ctx"
python3 - "$tmp/ctx" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
items = {x['root'].split('/', 1)[-1]: x for x in r['repositories']}
assert len(r['repositories']) == 2 and set(items) == {'product a', 'product-b'}, items
assert items['product a']['graph'] == 'present' and items['product a']['dirty']
assert items['product-b']['graph'] == 'missing' and not items['product-b']['dirty']
PY
python3 "$check" -- python3 -c 'print("x" * 50000)' > "$tmp/pass"
rc=0
python3 "$check" -- python3 -c 'import sys; print("private message", file=sys.stderr); sys.exit(7)' > "$tmp/fail" || rc=$?
[[ $rc == 7 ]]
rc=0
python3 "$check" -- f-stack-nonexistent-tool > "$tmp/missing" || rc=$?
[[ $rc == 127 ]]
python3 - "$tmp" <<'PY'
import json, sys
from pathlib import Path
root = Path(sys.argv[1])
for name, code in [('pass', 0), ('fail', 7), ('missing', 127)]:
    result = (root / name).read_text()
    assert len(result) < 1024 and 'private message' not in result
    record = json.loads(result)
    assert record['exit_code'] == code and record['started'] == (name != 'missing')
    log = Path(record['log'])
    assert log.stat().st_mode & 0o077 == 0
    if name == 'pass': assert log.stat().st_size == 50001
    if name == 'fail': assert 'private message' in log.read_text()
PY
echo 'ok: doctor, role profiles, multi-repository context, bounded logs and exit codes'
