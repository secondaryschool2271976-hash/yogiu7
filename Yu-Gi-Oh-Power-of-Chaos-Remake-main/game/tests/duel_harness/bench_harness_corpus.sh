#!/usr/bin/env bash
# Run the duel-harness corpus in serial, name-unique batches; retain logs and summarize timings.
# Usage: GODOT=/path/to/godot DATA=/path/to/extracted/data ./bench_harness_corpus.sh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="${GAME_DIR:-$REPO_DIR/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game}"
HARNESS_DIR="$GAME_DIR/tests/duel_harness"
GODOT="${GODOT:?Set GODOT to the Godot 4.7.2 binary}"
DATA="${DATA:?Set DATA to the extracted game-data folder}"
OUT="${OUT:-$REPO_DIR/harness-corpus-bench-$(date +%Y%m%d-%H%M%S)}"
GAME="${GAME:-yugi}"
mkdir -p "$OUT"

if [[ ! -x "$GODOT" ]]; then echo "Godot binary is not executable: $GODOT" >&2; exit 2; fi
if [[ ! -d "$HARNESS_DIR" || ! -d "$DATA" ]]; then echo "Missing harness dir or DATA dir" >&2; exit 2; fi

# First-fit color fixture files by scenario name. A merged harness invocation cannot safely
# attribute duplicate scenario names, so no batch may contain the same name twice.
python3 - "$HARNESS_DIR" "$OUT" <<'PY'
import glob, json, os, sys
root, out = sys.argv[1:]
fixtures = []
nonfixtures = []
for path in sorted(glob.glob(os.path.join(root, '*.json'))):
    try:
        doc = json.load(open(path, encoding='utf-8'))
    except Exception as e:
        raise SystemExit(f"Cannot parse {path}: {e}")
    if not isinstance(doc, dict) or not isinstance(doc.get('scenarios'), list):
        nonfixtures.append(os.path.basename(path))
        continue
    names = []
    for i, cell in enumerate(doc['scenarios']):
        if not isinstance(cell, dict) or not isinstance(cell.get('name'), str):
            raise SystemExit(f"Missing string scenario name: {path} cell {i}")
        names.append(cell['name'])
    if len(names) != len(set(names)):
        raise SystemExit(f"Scenario name repeated within fixture: {path}; cannot safely merge")
    fixtures.append((os.path.basename(path), names))

batches, used = [], []
for filename, names in fixtures:
    nameset = set(names)
    for i, batch_names in enumerate(used):
        if nameset.isdisjoint(batch_names):
            batches[i].append(filename)
            batch_names.update(nameset)
            break
    else:
        batches.append([filename])
        used.append(set(nameset))

for i, batch in enumerate(batches, 1):
    with open(os.path.join(out, f'batch-{i:02d}.txt'), 'w', encoding='utf-8') as f:
        f.write(''.join(name + '\n' for name in batch))
with open(os.path.join(out, 'plan.txt'), 'w', encoding='utf-8') as f:
    f.write(f'fixture_files={len(fixtures)}\n')
    f.write(f'declared_cells={sum(len(ns) for _, ns in fixtures)}\n')
    f.write(f'batches={len(batches)}\n')
    f.write(f'non_fixture_json={len(nonfixtures)} {", ".join(nonfixtures)}\n')
    for i, batch in enumerate(batches, 1):
        f.write(f'batch_{i:02d}_fixtures={len(batch)} cells={sum(len(dict(fixtures)[n]) for n in batch)}\n')
PY

START_NS="$(date +%s%N)"
printf 'Started %s\n' "$(date -Is)" > "$OUT/summary.txt"
cat "$OUT/plan.txt" >> "$OUT/summary.txt"

# Batches run one at a time. Each Godot/Xvfb process is detached into its own log; wait before
# starting the next, because the harness guard refuses concurrent Godot processes (exit 3).
for manifest in "$OUT"/batch-*.txt; do
    batch="$(basename "$manifest" .txt)"
    mapfile -t files < "$manifest"
    scenario_arg=""
    for file in "${files[@]}"; do
        [[ -n "$scenario_arg" ]] && scenario_arg+=,
        scenario_arg+="res://tests/duel_harness/$file"
    done
    log="$OUT/$batch.log"
    status="$OUT/$batch.exit"
    rm -f "$status"
    batch_start="$(date +%s%N)"
    echo "Starting $batch (${#files[@]} fixture files) at $(date -Is)" | tee -a "$OUT/summary.txt"
    (
        set +e
        xvfb-run -a "$GODOT" --rendering-driver opengl3 --path "$GAME_DIR" \
            res://tests/duel_harness/duel_harness.tscn -- \
            --data="$DATA" --scenarios="$scenario_arg" --game="$GAME" \
            > "$log" 2>&1
        rc=$?
        printf '%s\n' "$rc" > "$status"
        exit "$rc"
    ) &
    pid=$!
    echo "$pid" > "$OUT/$batch.pid"
    # The child records its exit code before exiting. Polling the status file avoids waiting
    # on kill -0, which can stay true for an unreaped zombie until the parent calls wait.
    while [[ ! -f "$status" ]]; do sleep 2; done
    wait "$pid" || true
    batch_end="$(date +%s%N)"
    batch_wall="$(python3 - "$batch_start" "$batch_end" <<'PY'
import sys
print(f'{(int(sys.argv[2])-int(sys.argv[1]))/1e9:.3f}')
PY
)"
    rc="$(cat "$status" 2>/dev/null || echo missing)"
    if grep -Eq 'TIMING CONTENDED|timing=CONTENDED|elapsed=[^[:space:]]+[[:space:]]+CONTENDED' "$log"; then
        state=CONTENDED_SKIPPED
    elif grep -q 'TIMING CLEAN:' "$log" && grep -q '^== SPEED TOTAL ' "$log" && grep -q '^== HARNESS .*elapsed=' "$log"; then
        state=CLEAN
    else
        state=INCOMPLETE_SKIPPED
    fi
    printf '%s rc=%s state=%s wall_s=%s log=%s\n' "$batch" "$rc" "$state" "$batch_wall" "$log" | tee -a "$OUT/summary.txt"
done

END_NS="$(date +%s%N)"
OVERALL_WALL="$(python3 - "$START_NS" "$END_NS" <<'PY'
import sys
print(f'{(int(sys.argv[2])-int(sys.argv[1]))/1e9:.3f}')
PY
)"

# Parse only clean batch logs. Associate every printed SPEED cell with its source fixture name,
# sum cell wall times by fixture, identify missing cells, and rank the measured fixture totals.
python3 - "$HARNESS_DIR" "$OUT" "$OVERALL_WALL" <<'PY' | tee -a "$OUT/summary.txt"
import glob, json, os, re, sys
root, out, wall = sys.argv[1:]
print(f'\nObserved serial plan wall clock: {wall} s')
logs = sorted(glob.glob(os.path.join(out, 'batch-*.log')))
clean = []
for log in logs:
    text = open(log, encoding='utf-8', errors='replace').read()
    if 'TIMING CLEAN:' in text and 'TIMING CONTENDED' not in text and 'timing=CONTENDED' not in text and '== SPEED TOTAL ' in text and '== HARNESS ' in text:
        clean.append((log, text))
    elif 'TIMING CONTENDED' in text or 'timing=CONTENDED' in text:
        print(f'CONTENDED batch skipped: {os.path.basename(log)}')
    else:
        print(f'INCOMPLETE batch skipped: {os.path.basename(log)}')
all_clean = len(clean) == len(logs) and len(logs) > 0
if all_clean:
    print('Full-corpus wall clock is valid only if every planned fixture cell appears in the clean batch logs below.')
else:
    print('Full-corpus timing: UNAVAILABLE (at least one batch was skipped or incomplete).')

fixture_cells = {}
for manifest in sorted(glob.glob(os.path.join(out, 'batch-*.txt'))):
    for filename in open(manifest, encoding='utf-8'):
        filename = filename.strip()
        if not filename: continue
        doc = json.load(open(os.path.join(root, filename), encoding='utf-8'))
        fixture_cells[filename] = [c['name'] for c in doc['scenarios']]

measured = {}
for log, text in clean:
    batch = os.path.basename(log).replace('.log', '')
    mf = os.path.join(out, batch + '.txt')
    batch_files = [line.strip() for line in open(mf, encoding='utf-8') if line.strip()] if os.path.exists(mf) else []
    name_to_fixture = {}
    declared = []
    for filename in batch_files:
        for name in fixture_cells.get(filename, []):
            if name in name_to_fixture:
                raise SystemExit(f'Duplicate name in batch {batch}: {name!r}')
            name_to_fixture[name] = filename
            declared.append(name)
    got = {}
    for m in re.finditer(r"^== SPEED '(.*)' total=(\d+)ms", text, re.M):
        name, ms = m.group(1), int(m.group(2))
        if name not in name_to_fixture:
            print(f'UNMAPPED SPEED row in {batch}: {name!r}')
            continue
        got[name] = ms
    missing = [n for n in declared if n not in got]
    if missing:
        print(f'{batch}: missing SPEED rows={len(missing)} of {len(declared)} declared cells')
    else:
        print(f'{batch}: all {len(declared)} declared cells have SPEED rows')
    for name, ms in got.items():
        filename = name_to_fixture[name]
        row = measured.setdefault(filename, [0, 0])
        row[0] += ms
        row[1] += 1

all_fixture_cells = sum(len(v) for v in fixture_cells.values())
measured_cells = sum(row[1] for row in measured.values())
print(f'Per-fixture timing: {len(measured)} fixtures, {measured_cells}/{all_fixture_cells} cell SPEED rows measured.')
print('Top 20 measured fixture cell-time sums (ms; sum of harness per-cell wall times, not exclusive machine wall time):')
for filename, (ms, cells) in sorted(measured.items(), key=lambda kv: (-kv[1][0], kv[0]))[:20]:
    print(f'{ms/1000:9.3f}s  {cells:4d} cells  {filename}')
if all_clean and measured_cells == all_fixture_cells and len(measured) == len(fixture_cells):
    print('FULL_CORPUS_COMPLETE=yes')
else:
    print('FULL_CORPUS_COMPLETE=no')
PY

printf '\nLogs, batch manifests, and this summary are in: %s\n' "$OUT" | tee -a "$OUT/summary.txt"
