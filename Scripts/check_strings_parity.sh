#!/bin/bash
# 三语 Localizable.strings 键集对齐校验：缺键/多键都会导致 UI 回退到裸键名或翻译漂移。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAIL=0

for lang in zh-Hans zh-Hant en; do
    file="$ROOT/Resources/$lang.lproj/Localizable.strings"
    if [[ ! -f "$file" ]]; then
        echo "FAIL: $lang.lproj/Localizable.strings 不存在" >&2
        FAIL=1
        continue
    fi
    plutil -lint "$file" > /dev/null || { echo "FAIL: $lang strings 语法错误" >&2; FAIL=1; }
done

keys() {
    plutil -convert json -o - "$1" | python3 -c "import json,sys; print('\n'.join(sorted(json.load(sys.stdin))))"
}

ZHHANS=$(keys "$ROOT/Resources/zh-Hans.lproj/Localizable.strings")
ZHHANT=$(keys "$ROOT/Resources/zh-Hant.lproj/Localizable.strings")
EN=$(keys "$ROOT/Resources/en.lproj/Localizable.strings")

for pair in "zh-Hant:$ZHHANT" "en:$EN"; do
    lang="${pair%%:*}"; body="${pair#*:}"
    if [[ "$body" != "$ZHHANS" ]]; then
        echo "FAIL: $lang 与 zh-Hans 键集不一致" >&2
        diff <(printf '%s\n' "$ZHHANS") <(printf '%s\n' "$body") >&2 || true
        FAIL=1
    fi
done

# 代码引用键完整性：UIStrings 里 localized("…") 引用的每个键必须存在于 zh-Hans，
# 否则 UI 会静默回退到裸键名。
CODEKEYS=$(grep -rhoE 'localized\("[A-Za-z0-9]+"\)' "$ROOT/Sources/PasteManager" \
    | sed -E 's/localized\("([A-Za-z0-9]+)"\)/\1/' | sort -u)
MISSING=$(comm -23 <(printf '%s\n' "$CODEKEYS") <(printf '%s\n' "$ZHHANS"))
if [[ -n "$MISSING" ]]; then
    echo "FAIL: 代码引用了 strings 中不存在的键" >&2
    printf '%s\n' "$MISSING" >&2
    FAIL=1
fi

# 单文件重复键检查（plutil 会静默去重，重复键是维护事故）
for lang in zh-Hans zh-Hant en; do
    file="$ROOT/Resources/$lang.lproj/Localizable.strings"
    DUP=$(grep -oE '^"[^"]+" =' "$file" | sort | uniq -d)
    if [[ -n "$DUP" ]]; then
        echo "FAIL: $lang 存在重复键" >&2
        printf '%s\n' "$DUP" >&2
        FAIL=1
    fi
done

if [[ "$FAIL" == "1" ]]; then
    exit 1
fi
COUNT=$(printf '%s\n' "$ZHHANS" | wc -l | tr -d ' ')
echo "strings parity OK: $COUNT keys × 3 languages"
