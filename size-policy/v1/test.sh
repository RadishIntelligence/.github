#!/usr/bin/env bash
set -euo pipefail

checker="$(cd -- "$(dirname -- "$0")" && pwd)/check.sh"
version=$(bash "$checker" --version)
[[ "$version" == '1.0.0' ]]
cmp "$checker" "$(dirname -- "$checker")/../../.radish-size/check.sh"

fixture=$(mktemp -d "${TMPDIR:-/tmp}/radish-size-fixture.XXXXXXXX")
trap 'rm -rf -- "$fixture"' EXIT
cd "$fixture"
git -c init.defaultBranch=main init --quiet
git config --local user.name 'Repository size fixture'
git config --local user.email 'size-fixture@example.invalid'
git config --local core.hooksPath /dev/null

mkdir -p src docs .radish-size

# Grandfathered oversized code file (exceeds line limit and max_line_bytes) before adoption baseline.
awk 'BEGIN { for (i = 1; i <= 1250; i++) printf "const row_%d = %d;\n", i, i }' > src/legacy.ts
printf 'const legacyLong = "%s";\n' "$(awk 'BEGIN { for (i = 1; i <= 420; i++) printf "x" }')" >> src/legacy.ts
printf '# Base\n' > README.md
git add README.md src/legacy.ts
git commit --quiet -m 'fixture baseline'
base=$(git rev-parse HEAD)
printf 'version\t%s\nbaseline\t%s\n' "$version" "$base" > .radish-size/policy.tsv
git add .radish-size/policy.tsv
git commit --quiet -m 'adopt size policy'
adoption=$(git rev-parse HEAD)

fail_with() {
  local expected=$1 rc=0
  shift
  bash "$checker" "$@" > result.txt 2>&1 || rc=$?
  [[ "$rc" == 1 ]] || { cat result.txt; return 1; }
  grep -F -- "$expected" result.txt >/dev/null || { cat result.txt; return 1; }
}

unstage() {
  git rm --cached --force --quiet -- "$@"
}

# 1. Normal new code & doc pass.
printf 'export const ok = 1;\n' > src/ok.ts
printf '# Normal Doc\n\nShort text.\n' > docs/normal.md
git add src/ok.ts docs/normal.md
bash "$checker" --staged
unstage src/ok.ts docs/normal.md

# 2. New code file with single compressed ultra-long line fails even if lines=1.
printf 'export const jsx = "%s";\n' "$(awk 'BEGIN { for (i = 1; i <= 400; i++) printf "a" }')" > src/compressed.tsx
git add src/compressed.tsx
fail_with 'max_line_bytes=' --staged
unstage src/compressed.tsx

# 3. New doc with compressed dense lines (low line count, high avg_line_bytes) fails.
awk 'BEGIN {
  for (i = 1; i <= 25; i++) {
    printf "line %02d: ", i;
    for (j = 1; j <= 550; j++) printf "a";
    printf "\n";
  }
}' > docs/dense.md
git add docs/dense.md
fail_with 'avg_line_bytes=' --staged
unstage docs/dense.md

# 4. New AGENTS.md over 20 KiB fails even if line count <= 300.
awk 'BEGIN {
  for (i = 1; i <= 60; i++) {
    printf "- rule %02d: ", i;
    for (j = 1; j <= 350; j++) printf "z";
    printf "\n";
  }
}' > AGENTS.md
git add AGENTS.md
fail_with 'bytes=' --staged
unstage AGENTS.md

# 5. Ratchet on grandfathered oversized file: shrinking or equal passes, growing fails.
awk 'BEGIN { for (i = 1; i <= 1245; i++) printf "const row_%d = %d;\n", i, i }' > src/legacy.ts
printf 'const legacyLong = "%s";\n' "$(awk 'BEGIN { for (i = 1; i <= 410; i++) printf "x" }')" >> src/legacy.ts
git add src/legacy.ts
bash "$checker" --staged > result.txt 2>&1
grep -F 'grandfathered oversized code_source did not grow' result.txt >/dev/null

# Growing lines on grandfathered file is blocked.
printf 'const extra = 1;\n' >> src/legacy.ts
awk 'BEGIN { for (i = 1; i <= 10; i++) printf "const extra_%d = %d;\n", i, i }' >> src/legacy.ts
git add src/legacy.ts
fail_with 'Ratchet blocked code_source growth' --staged
git checkout -- src/legacy.ts
git reset --quiet HEAD -- src/legacy.ts

# 6. Allow entry permits bounded file, rejects exceeding its explicit cap.
printf 'export const wide = "%s";\n' "$(awk 'BEGIN { for (i = 1; i <= 500; i++) printf "b" }')" > src/allowed.ts
printf 'allow\tsrc/allowed.ts\t200\t8192\t600\tfixture wide table\n' >> .radish-size/policy.tsv
git add src/allowed.ts .radish-size/policy.tsv
bash "$checker" --staged
printf 'export const tooWide = "%s";\n' "$(awk 'BEGIN { for (i = 1; i <= 650; i++) printf "b" }')" > src/allowed.ts
git add src/allowed.ts
fail_with 'max_line_bytes=' --staged
git checkout -- .radish-size/policy.tsv
git reset --quiet HEAD -- .radish-size/policy.tsv
unstage src/allowed.ts

# 7. Exempt pattern skips vendor/generated files.
mkdir -p public/libs
printf '/* minified */ %s\n' "$(awk 'BEGIN { for (i = 1; i <= 1000; i++) printf "m" }')" > public/libs/vendor.js
printf 'exempt\tpublic/libs/*\tthird-party minified bundle\n' >> .radish-size/policy.tsv
git add public/libs/vendor.js .radish-size/policy.tsv
bash "$checker" --staged
git checkout -- .radish-size/policy.tsv
git reset --quiet HEAD -- .radish-size/policy.tsv
unstage public/libs/vendor.js

# 8. Range and pre-push catch intermediate violations even if later deleted.
printf 'export const transient = "%s";\n' "$(awk 'BEGIN { for (i = 1; i <= 500; i++) printf "t" }')" > src/transient.ts
git add src/transient.ts
git commit --quiet -m 'add transient wide file'
git rm --quiet src/transient.ts
git commit --quiet -m 'remove transient wide file'
head=$(git rev-parse HEAD)
fail_with 'src/transient.ts' --range "$adoption" "$head"
printf 'refs/heads/main %s refs/heads/main %s\n' "$head" "$adoption" |
  fail_with 'src/transient.ts' --pre-push

# 9. Merge inheriting grandfathered oversized file verbatim passes.
git switch --quiet -c stable "$adoption"
git switch --quiet -c dev "$adoption"
printf '# dev note\n' > docs/dev.md
git add docs/dev.md
git commit --quiet -m 'normal dev commit'
dev_head=$(git rev-parse HEAD)
git switch --quiet stable
git merge --quiet --no-ff dev -m 'merge dev'
merged=$(git rev-parse HEAD)
printf 'refs/heads/dev %s refs/heads/dev %s\n' "$merged" "$dev_head" |
  bash "$checker" --pre-push

# 10. Audit mode reports pre-existing oversized legacy file.
fail_with 'src/legacy.ts' --audit

# 11. LICENSE.md is exempt and *Tests/ paths classify as code_test (higher 1800-line budget).
awk 'BEGIN { for (i = 1; i <= 700; i++) printf "license line %d\n", i }' > LICENSE.md
mkdir -p Foo.ContractTests
awk 'BEGIN { for (i = 1; i <= 1300; i++) printf "var x%d = %d;\n", i, i; }' > Foo.ContractTests/Program.cs
git add LICENSE.md Foo.ContractTests/Program.cs
bash "$checker" --staged
unstage LICENSE.md Foo.ContractTests/Program.cs

printf '%s\n' 'Repository size checker regression cases passed.'
