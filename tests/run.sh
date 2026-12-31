#!/bin/sh
# tests/run.sh - Runs every command of work-items.pl on a small Working
# Group repository in a temporary folder, including the example registry in
# docs/work-items.md, and stops at the first failure. Run it from the root
# of wg-tools: sh tests/run.sh

set -e
tools=$(pwd)
script="$tools/work-items.pl"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p 03-Work-Items 06-Website files
run() { perl "$script" "$@"; }

fail() { echo "FAILED: $1"; exit 1; }
expect() {
    # expect <text> <command...>: the output of the command must contain text
    text=$1; shift
    out=$("$@" 2>&1) || true
    printf '%s\n' "$out" | grep -qF -- "$text" || { printf '%s\n' "$out"; fail "expected \"$text\" from: $*"; }
}

echo "1. The example in docs/work-items.md"
mkdir -p 03-Work-Items/jcs/v1.0
awk '/^## The Work Item Registry/{f=1} f&&/^```$/{n++; next} f&&n==1{print}' "$tools/docs/work-items.md" > 03-Work-Items/jcs/registry.yaml
for n in 01 02; do printf '%%PDF %s' "$n" > "03-Work-Items/jcs/v1.0/draft-ts-jordan-jcs-$n.pdf"; done
expect "no problems found" run update
run check >/dev/null || fail "check of the example"
expect "version 1.0:" run status

echo "2. A changed draft, and FORCE"
printf '%%PDF changed' > 03-Work-Items/jcs/v1.0/draft-ts-jordan-jcs-01.pdf
expect "error:" run update
expect "no problems found" run update --force

echo "3. init-doc, start-doc, add-draft, last-call, public-review, approved, published"
printf 'abc\nA Better Canonicalization (ABC)\n\ny\n' | run init-doc >/dev/null
expect "version 1.0: Planned" run status
printf 'abc\n\n2026-01-05\ny\n' | run start-doc >/dev/null
expect "version 1.0: In Development" run status
printf '%%PDF abc' > files/draft-tn-abc-01.pdf
mkdir -p files/draft-tn-abc-01.latex && echo x > files/draft-tn-abc-01.latex/main.tex
printf 'abc\n\nfiles/draft-tn-wrong-01.pdf\nfiles/draft-tn-abc-01.pdf\nfiles/draft-tn-abc-01.latex\n\nA summary.\n\n2026-01-10\ny\nAn Author\nAn Org\n\nn\nn\nn\nA. Author, "ABC," OSTERA.\nJSON\ny\n' \
    | perl "$script" add-draft --id abc >/dev/null
test -f 03-Work-Items/abc/v1.0/draft-tn-abc-01.pdf || fail "add-draft copied the PDF"
test -f 03-Work-Items/abc/v1.0/draft-tn-abc-01.latex/main.tex || fail "add-draft copied the LaTeX folder"
run check >/dev/null || fail "check after add-draft"
printf '\n2026-01-11\n2026-01-25\ny\n' | run last-call --id abc >/dev/null
printf '\n2026-01-11\n2026-02-10\ny\n' | run public-review --id abc >/dev/null
printf '\n2026-01-12\ny\n' | run approved --id abc | grep -q 'conditional approval' || fail "approved says when it is conditional"
expect "approved: draft 01, on 2026-01-12" run status
printf '\n3\nNo comments received.\ny\n' | run last-call --id abc >/dev/null
grep -q 'outcome: "No comments received."' 03-Work-Items/abc/registry.yaml || fail "last-call outcome"
printf '2026-02-10\n2026-02-11\ny\n' | run published --id abc | grep -q 'the day after the Public Review of draft 01 closes (2026-02-10)' || fail "published is after the Public Review"
grep -q 'published: 2026-02-11' 03-Work-Items/abc/registry.yaml || fail "published wrote the date"
expect "version 1.0: Published" run status
run check >/dev/null || fail "check after the commands"

echo "4. build"
expect "no problems found" run build
test -f 06-Website/_data/work_items/abc.json || fail "build wrote the data"
grep -q '"status" : "Published"' 06-Website/_data/work_items/abc.json || fail "build wrote the stage"
test -f 06-Website/work-items/abc/v1.0/draft-tn-abc-01.latex.zip || fail "build zipped the LaTeX folder"

echo "All tests passed."
