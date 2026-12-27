#!/usr/bin/env bash
# shellcheck disable=SC2155,SC2115
# test.sh: the scripts of the reviewers, with a stand-in for GitHub. Above all: nothing but a yes from every reviewer ever gives the approval.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bad=0
is() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1"$'\n'"        got:      $2"$'\n'"        expected: $3"; bad=1; fi; }

# The stand-in: writes down what is sent, answers with files.
mkdir -p "$tmp/bin" "$tmp/statuses"
cat > "$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
# shellcheck disable=SC2155,SC2115
case "$*" in
  *"/statuses/"*) case "$*" in *"context=Signed"*) [ "$GH_TOKEN" = app ] || exit 1 ;; esac # the signed one: only as the app
    for a in "$@"; do case $a in state=* | context=*) printf '%s ' "${a#*=}" ;; esac; done >> "$FAKE/sent"; echo >> "$FAKE/sent" ;;
  *"/commits/"*"/statuses"*) # An answer that comes only after a few looks, as on GitHub.
    if [ -e "$FAKE/sent" ] && [ -e "$FAKE/late" ]; then echo >> "$FAKE/late"; if [ "$(wc -l < "$FAKE/late")" -ge 3 ]; then rm "$FAKE/late"; mv "$FAKE/late-answer" "$FAKE/statuses/abc"; fi; fi
    sha=${2#*/commits/}; cat "$FAKE/statuses/${sha%%/*}" 2> /dev/null || echo '[]' ;;
  *"/reviews --input -"*) [ ! -e "$FAKE/no-review" ] || exit 1; json=$(cat); jq -r .event <<< "$json" >> "$FAKE/sent"; jq -r .body <<< "$json" > "$FAKE/body" ;;
  *"/actions/runs/"*) cat "$FAKE/run" ;;
  # The review that was asked answers at once, when a test gave it an answer.
  *"/dispatches"*) echo "asked ${!###*=}" >> "$FAKE/sent"; case ${!###*=} in 1) sha=abc ;; *) sha=def ;; esac; [ ! -e "$FAKE/answer.$sha" ] || mv "$FAKE/answer.$sha" "$FAKE/statuses/$sha" ;;
  *"/pulls?state=open"*) cat "$FAKE/pulls" ;;
  # One pull request, as it is now. "meanwhile" replaces the list once the first review was asked: a push, a merge.
  *"/pulls/"[0-9]) if [ -e "$FAKE/meanwhile" ] && [ -e "$FAKE/sent" ]; then mv "$FAKE/meanwhile" "$FAKE/pulls"; fi
    jq --argjson n "${2##*/}" '.[] | select(.number == $n)' "$FAKE/pulls" ;;
  *"/reviews?per_page=100"*) case "$*" in *--jq*) ;; *) cat "$FAKE/reviews" 2> /dev/null || echo '[]' ;; esac ;;
esac
GH
chmod +x "$tmp/bin/gh"
unset GITHUB_STEP_SUMMARY # the made-up figures below are not for the page of the run
export PATH="$tmp/bin:$PATH" FAKE=$tmp PROJECT=$tmp/repo REPO=o/r NUMBER=1 RUN_URL=https://run

# --- Which reviewers ---
repo=$tmp/repo
git init -q -b main "$repo"
g() { git -C "$repo" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
put() { mkdir -p "$repo/$(dirname "$1")"; printf '%s\n' "$2" >> "$repo/$1"; }
save() { g add -A; g commit -qm x; g rev-parse HEAD; }
pick() { bash "$here/select.sh" pick "$1" "$2"; }
put README.md a; put apps/web/src/lib/zoom.ts a; base=$(save)
g update-ref refs/remotes/origin/main "$base"; g remote add origin "$repo"
g checkout -qb work

put docs/GUIDE.md b; docs=$(save)
is "documents only: the two that see everything" "$(pick "$base" "$docs")" '["results","rules"]'
put .claude/skills/x/SKILL.md 'token delete save('; claude=$(save)
is "instructions for Claude, whatever words are in them" "$(pick "$docs" "$claude")" '["claude-files","results","rules"]'
put src/a.test.ts 'localStorage token'; test=$(save)
is "a test only" "$(pick "$claude" "$test")" '["tests","results","rules"]'
put src/storage/slots.ts a; saves=$(save)
is "a file about saving calls its reviewer" "$(pick "$test" "$saves" | jq 'index("saved-data") != null')" true
put src/components/Row.tsx '<p>'; screen=$(save)
is "a component calls the reviewers of screens" "$(pick "$saves" "$screen" | jq -c '. - (. - ["screens","accessibility"])')" '["screens","accessibility"]'
put apps/web/src/lib/zoom.ts 'const d = localStorage.x'; words=$(save)
is "a word in a file of another subject calls its reviewer" "$(pick "$screen" "$words" | jq 'index("saved-data") != null')" true
put newthing/engine.zig a; new=$(save)
is "a kind of file nobody knows calls all of them" "$(pick "$words" "$new" | jq length)" "$(jq ".reviewers | length" "$here/default.json")"
is "and each one must read the whole change" "$(bash "$here/select.sh" files "$words" "$new" security)" newthing/engine.zig
is "each reviewer gets the files of its subject" "$(bash "$here/select.sh" files "$claude" "$screen" saved-data)" src/storage/slots.ts
is "and those with one of its words" "$(bash "$here/select.sh" files "$screen" "$words" saved-data)" apps/web/src/lib/zoom.ts

# --- Lighter reviews: what the project leaves out ---
light=$tmp/light
git init -q -b main "$light"
lg() { git -C "$light" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
lput() { mkdir -p "$light/$(dirname "$1")"; printf '%s\n' "$2" >> "$light/$1"; }
lsave() { lg add -A; lg commit -qm x; lg rev-parse HEAD; }
mkdir -p "$light/.github"
echo '{"skip": "^docs/(?!DECISIONS)|^README\\.md$", "new_files": ["security"], "reviewers": [{"key": "security"}, {"key": "screens", "main_only": true}, {"key": "results", "model": "sonnet", "covers": ["rules"]}, {"key": "rules", "main_only": true}]}' > "$light/.github/claude-review.json"
lput README.md a; lput src/a.tsx '<p>'; lbase=$(lsave)
lg update-ref refs/remotes/origin/main "$lbase"; lg remote add origin "$light"; lg checkout -qb work
lpick() { PROJECT=$light bash "$here/select.sh" pick "$1" "$2"; }
lput docs/GUIDE.md b; lput README.md b; ldocs=$(lsave)
is "only files to skip: nobody" "$(lpick "$lbase" "$ldocs")" '[]'
is "and it says so" "$(PROJECT=$light bash "$here/select.sh" skipped "$lbase" "$ldocs")" true
is "the label full-review: as without lighter reviews" "$(FULL_REVIEW=true lpick "$lbase" "$ldocs")" '["results","rules"]'
lput docs/DECISIONS.md c; ldec=$(lsave)
is "a document the skip doesn't cover is read" "$(lpick "$ldocs" "$ldec")" '["results"]'
lput src/a.tsx '<b className="x">'; lscreen=$(lsave)
is "a reviewer of main only is not asked on a pull request" "$(lpick "$ldec" "$lscreen")" '["results"]'
is "but it is with the label" "$(FULL_REVIEW=true lpick "$ldec" "$lscreen" | jq -c 'index("screens") != null')" true
lput newthing/engine.zig a; lnew=$(lsave)
is "a new folder: only those of new_files, and the one that reads everything" "$(lpick "$lscreen" "$lnew")" '["security","results"]'
is "and with the label, all of them" "$(FULL_REVIEW=true lpick "$lscreen" "$lnew")" '["security","screens","results","rules"]'
is "an empty change is never skipped" "$(PROJECT=$light bash "$here/select.sh" skipped "$lnew" "$lnew")" false
export HEAD=$ldocs
is "the plan says skipped" "$(PROJECT=$light bash "$here/plan.sh" 2> /dev/null)" '{"run":[],"kept":[],"skipped":true}'
jq -n '[{context: "Claude review / results", state: "failure", creator: {login: "github-actions[bot]"}}]' > "$tmp/statuses/$ldocs"
is "a reviewer that asked for changes is asked again, documents or not" "$(PROJECT=$light bash "$here/plan.sh" 2> /dev/null)" '{"run":["results"],"kept":[]}'
rm -f "$tmp"/statuses/*
fault() { cp "$light/.github/claude-review.json" "$tmp/l.json"; jq "$1" "$tmp/l.json" > "$light/.github/claude-review.json"; bash "$here/check.sh" "$light" 2> /dev/null | grep -c "$2" || true; cp "$tmp/l.json" "$light/.github/claude-review.json"; }
is "the one that reads everything can't be left to main" "$(fault '.reviewers[2].main_only = true' 'results: it must look')" 1
is "a covered subject must be left to main" "$(fault '.reviewers[3].main_only = false' 'must then be main_only')" 1
is "a skip that would pass instructions for Claude is a fault" "$(fault '.skip = "\\.md$"' 'skip: CLAUDE.md would go in')" 1
is "a skip that would pass a workflow is a fault" "$(fault '.skip = "^\\.github/"' 'workflows/x.yml would go in')" 1
is "an unknown model is a fault" "$(fault '.reviewers[0].model = "gpt"' 'unknown model')" 1
is "new_files names a reviewer" "$(fault '.new_files = ["cook"]' 'cook is not a reviewer')" 1
export HEAD=$new

# --- A project's own settings ---
own=$tmp/own; mkdir -p "$own/.github" "$own/.claude/skills/my-review-food"
echo '{"about": "A test.", "reviewers": [{"key": "results"}, {"key": "tests", "files": "^t/"}, {"key": "food", "title": "Food", "files": "food"}]}' > "$own/.github/claude-review.json"
config() { bash "$here/config.sh" "$own"; }
is "only the reviewers it names" "$(config | jq -c '[.reviewers[].key]')" '["results","tests","food"]'
is "what it doesn't say comes from the shared ones" "$(config | jq -c '[.reviewers[0].always, .reviewers[1].title, .reviewers[1].files]')" '[true,"Tests and checks","^t/"]'
is "a reviewer without a text is a fault" "$(bash "$here/check.sh" "$own" | grep -c 'food: no text')" 1
printf '%s\n' --- 'name: x' --- '# Food' '| `aa` | x |' '| `bb` | x |' '| `cc` | x |' '| `dd` | x |' > "$own/.claude/skills/my-review-food/SKILL.md"
is "with its text, all in order" "$(bash "$here/check.sh" "$own" | grep -c 'all in order')" 1
jq '.reviewers[2].agent = "cook"' "$own/.github/claude-review.json" > "$tmp/c.json"; cp "$own/.github/claude-review.json" "$tmp/before.json"; cp "$tmp/c.json" "$own/.github/claude-review.json"
is "an agent that doesn't read its skill is a fault" "$(bash "$here/check.sh" "$own" | grep -c 'the agent cook')" 1
mkdir -p "$own/.claude/agents"; echo 'Read my-review-food/SKILL.md' > "$own/.claude/agents/cook.md"
is "its lessons are missing" "$(bash "$here/check.sh" "$own" | grep -c 'food: no lessons')" 1
echo '# Lessons' > "$own/.claude/skills/my-review-food/LESSONS.md"
is "with them, all in order" "$(bash "$here/check.sh" "$own" | grep -c 'all in order')" 1
jq '.reviewers[1].agent = "tester"' "$own/.github/claude-review.json" > "$tmp/c.json"; cp "$tmp/c.json" "$own/.github/claude-review.json"
echo 'Read my-review-tests/SKILL.md' > "$own/.claude/agents/tester.md"
is "the project's own text is gone, though a shared one exists: a fault" "$(bash "$here/check.sh" "$own" | grep -c "tests: the project's own text is missing")" 1
cp "$tmp/before.json" "$own/.github/claude-review.json"
jq '.places = "^(("' "$tmp/before.json" > "$own/.github/claude-review.json"
is "a pattern of places that is not valid is a fault" "$(bash "$here/check.sh" "$own" 2> /dev/null | grep -c 'pattern is not valid')" 1
cp "$tmp/before.json" "$own/.github/claude-review.json"
is "a skill without its reviewer is a fault" "$(mkdir "$own/.claude/skills/my-review-lost"; bash "$here/check.sh" "$own" | grep -c 'my-review-lost')" 1
echo '{' > "$own/.github/claude-review.json"
is "settings that can't be read: a failure, never the default ones" "$(config 2> /dev/null || echo failed)" failed

# --- Approvals kept ---
export HEAD=$docs
says() { jq -n --arg by "${3:-github-actions[bot]}" --arg state "$2" '$ARGS.positional | map({context: "Claude review / \(.)", state: $state, creator: {login: $by}})' --args $4 > "$tmp/statuses/$1"; }
plan() { bash "$here/plan.sh" 2> /dev/null; }
is "first review: all that are needed" "$(plan)" '{"run":["results","rules"],"kept":[]}'
says "$docs" success '' results
is "a retry asks only those without an answer" "$(plan | jq -c .run)" '["rules"]'
says "$docs" success someone 'results rules'
is "a status written by somebody else counts for nothing" "$(plan | jq -c .run)" '["results","rules"]'
export HEAD=$new
g checkout -q -b fix "$screen"; put docs/GUIDE.md c; export HEAD=$(save)
all=$(pick "$base" "$HEAD" | jq -r 'join(" ")')
says "$screen" success '' "$all"
is "after a fix of documents: the others keep their approval" "$(plan | jq -c .run)" '["results","rules"]'
says "$screen" failure '' "$all"
is "after changes requested: asked again, even if its files didn't move" "$(plan | jq -c '.kept')" '[]'
says "$screen" success '' "$all"; put src/components/Row.tsx '<b className="y">'; export HEAD=$(save)
is "its own files moved: asked again" "$(plan | jq -c '.run | index("screens") != null')" true
is "nothing of its subject moved: kept" "$(plan | jq -c '[.kept[].key] | index("saved-data") != null')" true
rm -f "$tmp"/statuses/*
g checkout -q -b byword "$base"; put apps/web/src/lib/zoom.ts 'const d = localStorage.x'; word=$(save)
put apps/web/src/lib/zoom.ts 'touched(true)'; export HEAD=$(save)
says "$word" success '' saved-data
is "a file it was given for a word moved on another line: asked again" "$(plan | jq -c '.run | index("saved-data") != null')" true
put docs/GUIDE.md d; export HEAD=$(save)
says "$HEAD" success '' saved-data; put docs/GUIDE.md e; export HEAD=$(save)
is "that file didn't move: kept" "$(plan | jq -c '[.kept[].key] | index("saved-data") != null')" true
rm -f "$tmp"/statuses/*
printf 'a\ntouched(true)\n' > "$repo/apps/web/src/lib/zoom.ts"; export HEAD=$(save)
is "the word is gone and it never spoke: not asked" "$(plan | jq -c '.run | index("saved-data")')" null
says "$word" failure '' saved-data
is "it had asked for changes: asked again, though the word is gone" "$(plan | jq -c '.run | index("saved-data") != null')" true
bash "$here/gather.sh" "$tmp/nosubject" saved-data > /dev/null 2>&1
is "and it gets all the files" "$(xargs < "$tmp/nosubject/yours.txt")" "apps/web/src/lib/zoom.ts docs/GUIDE.md"
says "$HEAD" error '' saved-data
is "asked again until it answers" "$(plan | jq -c '.run | index("saved-data") != null')" true
says "$HEAD" success '' saved-data
is "it said yes: done" "$(plan | jq -c '.run | index("saved-data")')" null
for i in $(seq 700); do put "newthing/a-folder-with-quite-a-long-name/file-number-$i.zig" a; done; many=$(save)
says "$many" success '' "$(jq -r '[.reviewers[].key] | join(" ")' "$here/default.json")"; put docs/GUIDE.md f; export HEAD=$(save)
is "a second push to a very large change still gets its plan" "$(plan | jq '.run + .kept | length')" "$(jq '.reviewers | length' "$here/default.json")"
put supabase/functions/x/deno.json '"a": "jsr:@b/c"'; deno=$(save)
is "a package of a server function calls the reviewer of packages" "$(pick "$HEAD" "$deno" | jq 'index("delivery") != null')" true
rm -f "$tmp"/statuses/*

# --- What is gathered ---
g checkout -q main; put CLAUDE.md PROJECT-RULE; put x/package-lock.json '  "version": "1"'; save > /dev/null; g update-ref refs/remotes/origin/main main
g checkout -q -b change; put CLAUDE.md CHANGED-RULE; put a.ts code; put x/package-lock.json '  "version": "2"'; export HEAD=$(save)
g checkout -q main
bash "$here/gather.sh" "$tmp/gathered" results > /dev/null 2>&1
is "the rules are main's, then the shared ones" "$(for w in PROJECT-RULE CHANGED-RULE '^# Shared rules'; do grep -c "$w" "$tmp/gathered/RULES.md" || true; done | xargs)" "1 0 1"
is "the change and its files" "$(xargs < "$tmp/gathered/yours.txt") $(grep -c '^+code' "$tmp/gathered/change.diff")" "CLAUDE.md a.ts x/package-lock.json 1"
is "a lock file only as its packages" "$(grep -c '"version": "2"' "$tmp/gathered/packages.txt") $(grep -c '"version"' "$tmp/gathered/change.diff" || true)" "1 0"

# --- What a reviewer is told ---
cat > "$tmp/bin/claude" <<'CL'
#!/usr/bin/env bash
# shellcheck disable=SC2155,SC2115
printf '%s\n' "$@" > "$FAKE/asked"
cat "$FAKE/claude-answer"
CL
chmod +x "$tmp/bin/claude"
mkdir -p "$tmp/work" "$own/.claude/skills/my-review-tests"
echo '{"about": "ABOUT-IT", "reviewers": [{"key": "results"}, {"key": "tests"}]}' > "$own/.github/claude-review.json"
printf '%s\n' --- 'name: HIDDEN' --- 'OWN-TEXT' '| `own_line` | x |' > "$own/.claude/skills/my-review-tests/SKILL.md"
echo OWN-LESSON > "$own/.claude/skills/my-review-tests/LESSONS.md"
printf 'a.ts\nx/package-lock.json\n' > "$tmp/work/yours.txt"
reads() { jq -nc --arg read "$1" '{is_error: false, structured_output: {verdict: "approve", findings: [], files: [{file: "a.ts", read: $read}]}}' > "$tmp/claude-answer"; }
ask() { PROJECT=$own bash "$here/review.sh" "$tmp/work" tests 2> /dev/null || echo refused; }
reads whole
is "an approval with every file read is passed on" "$(ask | jq -r .verdict)" approve
is "method, project, shared text, own text and lessons are all given" "$(for w in '^# Review a change' ABOUT-IT '^# Tests and checks' OWN-TEXT OWN-LESSON; do grep -c "$w" "$tmp/asked"; done | xargs)" "1 1 1 1 1"
is "the header of a skill isn't" "$(grep -c HIDDEN "$tmp/asked" || true)" 0
is "both checklists must be answered" "$(grep '"checklist"' "$tmp/asked" | jq -c '.properties.checklist.required | [index("own_line"), index("weakened")] | all(. != null)')" true
is "Opus unless the project says otherwise" "$(grep -A1 -- '--model' "$tmp/asked" | tail -1)" opus
echo '{"reviewers": [{"key": "results", "model": "sonnet", "covers": ["rules"]}, {"key": "rules", "main_only": true}, {"key": "tests"}]}' > "$own/.github/claude-review.json"
mkdir -p "$own/.claude/skills/my-review-rules"; printf '%s\n' 'RULES-OWN' '| `rules_own` | x |' > "$own/.claude/skills/my-review-rules/SKILL.md"; echo RULES-LESSON > "$own/.claude/skills/my-review-rules/LESSONS.md"
covered() { PROJECT=$own bash "$here/review.sh" "$tmp/work" results 2> /dev/null || echo refused; }
covered > /dev/null
is "a reviewer on Sonnet" "$(grep -A1 -- '--model' "$tmp/asked" | tail -1)" sonnet
is "it is given the texts and lessons of what it covers" "$(for w in '^# Right results' '^# Owner.s rules' RULES-OWN RULES-LESSON 'and Owner.s rules and documents'; do grep -c "$w" "$tmp/asked"; done | xargs)" "1 1 1 1 1"
is "and must answer both checklists" "$(grep '"checklist"' "$tmp/asked" | jq -c '.properties.checklist.required | [index("right_result"), index("docs_true"), index("rules_own")] | all(. != null)')" true
echo '{"about": "ABOUT-IT", "reviewers": [{"key": "results"}, {"key": "tests"}]}' > "$own/.github/claude-review.json"
reads "not read"
is "an approval with a file left out is refused" "$(ask)" refused
echo '{"is_error": true, "result": "limit"}' > "$tmp/claude-answer"
is "no answer is not an answer" "$(ask)" refused

# --- The verdict ---
export HEAD=abc1234567 PLAN='{"run":["screens","results"],"kept":[]}'
answers=$tmp/answers; mkdir -p "$answers"
finding() { jq -nc --argjson b "$1" '[{blocking: $b, file: "a.ts", line: 1, problem: "P", evidence: "E", cause: "C", fix: "F"}]'; }
answer() { jq -nc --arg v "$2" --argjson f "${3:-[]}" '{verdict: $v, findings: $f, summary: "S", checklist: {one: "x"}, tried: [], files: [], context: [], lessons: ["L"], not_checked: "n"}' > "$answers/$1.json"; }
verdict() { rm -f "$tmp/sent" "$tmp/body"; bash "$here/verdict.sh" "$answers" > /dev/null 2>&1 && code=0 || code=$?; final=$(grep 'Claude approval' "$tmp/sent" | tail -1 | xargs || true); }

answer screens approve; answer results approve; verdict
is "all approve" "$final" "success Claude approval"
is "each one has its own status" "$(grep -c 'success Claude review /' "$tmp/sent")" 2
is "lessons carry their reviewer" "$(grep -c '^- \*\*Lesson (screens):\*\* L' "$tmp/body")" 1
answer screens approve "$(finding false)"; verdict
is "a point that isn't blocking doesn't stop it" "$final" "success Claude approval"
answer screens request_changes "$(finding true)"; verdict
is "one asks for changes" "$final" "failure Claude approval"
is "the others keep theirs" "$(grep -c 'success Claude review / results' "$tmp/sent")" 1
answer screens approve "$(finding true)"; verdict
is "a blocking finding never goes with an approval" "$final" "failure Claude approval"
answer screens request_changes; verdict
is "changes requested without a finding: not approved" "$final" "failure Claude approval"
touch "$tmp/no-review"; answer screens request_changes "$(finding true)"; verdict; rm "$tmp/no-review"
is "a review that can't be posted: nothing final, asked again" "$final$code" "1"
answer screens approve; rm "$answers/screens.json"; verdict
is "one gives no answer" "$final" "error Claude approval"
is "what the other said is kept for the next try" "$(grep -c 'success Claude review / results' "$tmp/sent")" 1
for broken in '' 'not json' '[]' '"approve"' '{"verdict":"approve"}' '{"verdict":"yes","findings":[]}' '{"verdict":"approve","findings":[{}]}'; do
  printf '%s' "$broken" > "$answers/screens.json"; verdict
  is "an answer that is '$broken'" "$([ "$final" = "success Claude approval" ] && echo approved || echo no)" no
done
rm "$answers"/*; verdict
is "nobody answers" "$final" "error Claude approval"
for broken in '' null '{}' '{"run":[],"kept":[]}' '{"run":[],"kept":[],"skipped":false}'; do PLAN=$broken verdict; is "the plan is '$broken'" "$final" "error Claude approval"; done
PLAN='{"run":[],"kept":[],"skipped":true}' verdict
is "only files to skip: approved without a reviewer" "$final" "success Claude approval"
is "and it says why on the pull request" "$(grep -c 'Approved without a review' "$tmp/body")" 1
PLAN='{"run":["results"],"kept":[],"skipped":true}' verdict
is "skipped, but someone still had to answer: not approved" "$final" "error Claude approval"
PLAN='{"run":[],"kept":[{"key":"screens","commit":"def4567890"}]}' verdict
is "all kept from an earlier commit" "$final" "success Claude approval"
is "and written on this one" "$(grep -c 'success Claude review / screens' "$tmp/sent")" 1
# The status signed by the app: on a full approval only, before the other one, and nothing is approved without it.
export GH_TOKEN=workflow SIGNED_STATUS='Signed approval' SIGN_TOKEN=app
signed() { grep -c 'success Signed approval' "$tmp/sent" || true; }
answer screens approve; answer results approve; verdict
is "signed, then approved" "$(grep -oE '^success (Signed|Claude) approval' "$tmp/sent" | xargs)$code" "success Signed approval success Claude approval0"
answer screens request_changes "$(finding true)"; verdict; is "changes requested: not signed" "$(signed) $final" "0 failure Claude approval"
is "and an earlier signature of this commit is taken back" "$(grep -c '^failure Signed approval' "$tmp/sent")" 1
SIGN_TOKEN=other verdict; is "changes requested still counts when the app is refused" "$final$code" "failure Claude approval0"
rm "$answers/screens.json"; verdict; is "one gives no answer: not signed" "$(signed) $final" "0 error Claude approval"
is "and taken back too" "$(grep -c '^error Signed approval' "$tmp/sent")" 1
answer screens approve
SIGN_TOKEN='' verdict; is "the app gave no token: not approved, asked again" "$(signed) $final$code" "0 error Claude approval1"
SIGN_TOKEN=other verdict; is "the app is refused: not approved, asked again" "$(signed) $final$code" "0 error Claude approval1"
is "what the reviewers said is posted all the same" "$(grep -c 'Approved, but not signed yet' "$tmp/body")" 1
is "and the reviewers' approvals are kept for the next try" "$(grep -c '^success Claude review /' "$tmp/sent")" 2
PLAN='{"run":[],"kept":[],"skipped":true}' verdict; is "only files to skip: signed too" "$(grep -oE '^success (Signed|Claude) approval' "$tmp/sent" | xargs)$code" "success Signed approval success Claude approval0"
PLAN='{"run":[],"kept":[],"skipped":true}' SIGN_TOKEN='' verdict; is "and not approved if the app can't sign" "$(signed) $final$code" "0 error Claude approval1"
unset SIGNED_STATUS SIGN_TOKEN GH_TOKEN
answer screens approve; answer results approve
jq --arg long "$(head -c 90000 /dev/zero | tr '\0' x)" '.checklist.one = $long' "$answers/screens.json" > "$tmp/long" && mv "$tmp/long" "$answers/screens.json"; verdict
is "a very long review still fits, and its folded part is closed" "$([ "$(wc -m < "$tmp/body")" -lt 65000 ] && tail -1 "$tmp/body")" "</details>"

is "it says that it was cut" "$(grep -c 'The rest was cut' "$tmp/body")" 1
is "what nobody could check is said before the folded part" "$(sed '/^<details>/,$d' "$tmp/body" | grep -c '^- \*\*Screens.*:\*\* n$')" 1
DRY_RUN=true verdict
is "a trial writes nothing on GitHub" "$(cat "$tmp/sent" 2> /dev/null)" ""
STATUS=Trial; export STATUS; verdict
is "the status has the name that was asked" "$(grep -c '^success Trial' "$tmp/sent")" 1
unset STATUS

# --- Asked again every hour ---
pr() { jq -nc --argjson n "$1" --arg sha "$2" --argjson ago "${3:-90}" --arg state "${4:-open}" '{number: $n, state: $state, draft: false, updated_at: (now - $ago * 60 | floor | todate), head: {sha: $sha, repo: {full_name: "o/r"}}}'; }
pulls() { printf '%s\n' "$@" | jq -sc . ; }
pulls "$(pr 1 abc)" > "$tmp/pulls"
mark() { jq -n --arg s "$1" --argjson ago "$2" '[{context: "Claude approval", state: $s, created_at: (now - $ago * 60 | floor | todate), target_url: "https://github.com/o/r/actions/runs/7"}]' > "$tmp/statuses/${3:-abc}"; }
export AGAIN_WAIT=0 AGAIN_POLL=0
again() { rm -f "$tmp/sent"; echo "$1" > "$tmp/run"; bash "$here/again.sh" > /dev/null; [ ! -e "$tmp/sent" ] || xargs < "$tmp/sent"; }
mark success 90; is "approved: left alone" "$(again completed)" ""
mark failure 90; is "changes requested: left alone" "$(again completed)" ""
mark error 5; is "no answer: asked again" "$(again completed)" "asked 1"
mark pending 90; is "still reading after 90 minutes: left alone" "$(again in_progress)" ""
mark pending 90; is "stopped without a word: asked again" "$(again completed)" "asked 1"
rm "$tmp/statuses/abc"; is "nobody ever asked: asked" "$(again completed)" "asked 1"
pulls "$(pr 1 abc 2)" > "$tmp/pulls"; is "just pushed, its review is about to be asked: left alone" "$(again completed)" ""
mark error 90; is "no answer, but just reopened: left alone too" "$(again completed)" ""
# One at a time, oldest first, and none after a review that got no answer.
two() { rm -f "$tmp"/answer.* "$tmp/meanwhile"; pulls "$(pr 5 def)" "$(pr 1 abc)" > "$tmp/pulls"; mark error 90 abc; mark error 90 def; answer answer.def success; }
answer() { jq -n --arg s "$2" '[{context: "Claude approval", state: $s, created_at: (now | floor | todate), target_url: "https://github.com/o/r/actions/runs/8"}]' > "$tmp/$1"; }
two; answer answer.abc success; is "two waiting, the first answered: both asked, the oldest first" "$(again completed)" "asked 1 asked 5"
two; answer answer.abc failure; is "changes requested is an answer too" "$(again completed)" "asked 1 asked 5"
two; answer answer.abc error; is "the first got no answer: the other waits for the next hour" "$(again completed)" "asked 1"
two; is "no answer in time: the other waits too" "$(again completed)" "asked 1"
two; answer late-answer success; : > "$tmp/late"; is "the answer comes later: the old mark is not taken for it" "$(AGAIN_WAIT=20 again completed)" "asked 1 asked 5"
two; jq -s '.[0] + [range(8) as $i | .[1][0]]' "$tmp/statuses/abc" <(mark pending 200 x; cat "$tmp/statuses/x") > "$tmp/u" && mv "$tmp/u" "$tmp/statuses/abc"
is "the first failed 8 times: it holds the other back no longer" "$(again completed)" "asked 5"
two; jq -s '.[0] + [range(3) as $i | .[1][0]]' "$tmp/statuses/abc" <(mark pending 200 x; cat "$tmp/statuses/x") > "$tmp/u" && mv "$tmp/u" "$tmp/statuses/abc"
is "after 3 tries already: once a day" "$(again completed)" "asked 5"
# The list gets old while the first one is read.
two; answer answer.abc success; pulls "$(pr 1 abc)" "$(pr 5 new 1)" > "$tmp/meanwhile"
is "the second was pushed to meanwhile: its own review is not cut short" "$(again completed)" "asked 1"
two; answer answer.abc success; pulls "$(pr 1 abc)" "$(pr 5 def 30 closed)" > "$tmp/meanwhile"
is "the second was closed meanwhile: not asked" "$(again completed)" "asked 1"
two; answer answer.abc success; pulls "$(pr 1 abc)" "$(pr 5 def 30 | jq -c '.draft = true')" > "$tmp/meanwhile"
is "or made a draft" "$(again completed)" "asked 1"
two; pulls "$(pr 1 new 1)" "$(pr 5 def)" > "$tmp/meanwhile"
is "the one being read was pushed to: on to the next one" "$(AGAIN_WAIT=20 again completed)" "asked 1 asked 5"
two; pulls "$(pr 1 abc 1 closed)" "$(pr 5 def)" > "$tmp/meanwhile"
is "or merged" "$(AGAIN_WAIT=20 again completed)" "asked 1 asked 5"
rm -f "$tmp"/answer.* "$tmp"/statuses/*

[ "$bad" = 0 ] && echo "All good"
exit "$bad"
