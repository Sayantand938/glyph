#!/bin/bash
# Pre-release API smoke test for Glyph dart_server.
# Creates a temp deck, exercises the full study/CRUD flow, then deletes it.
# Contract: tags is a comma-separated STRING (matches React client + DB schema).
# Usage: bash smoke_api.sh [base_url]
BASE="${1:-http://localhost:8899}"
PASS=0; FAIL=0

check() { # name expected actual
  if [ "$2" == "$3" ]; then PASS=$((PASS+1)); echo "PASS: $1";
  else FAIL=$((FAIL+1)); echo "FAIL: $1 (expected [$2], got [$3])"; fi
}

code() { curl -s -m 5 -o /tmp/smoke_body -w "%{http_code}" "$@"; }

echo "=== 1. Read-only endpoints on existing decks ==="
check "GET /api/decks" 200 "$(code $BASE/api/decks)"
check "GET /api/decks/1" 200 "$(code $BASE/api/decks/1)"
check "GET /api/decks/1/notes" 200 "$(code $BASE/api/decks/1/notes)"
check "GET /api/decks/1/stats" 200 "$(code $BASE/api/decks/1/stats)"
check "GET /api/decks/1/review-logs" 200 "$(code $BASE/api/decks/1/review-logs)"
check "GET /api/decks/1/study?filter=all" 200 "$(code "$BASE/api/decks/1/study?filter=all")"
check "GET /api/decks/1/study?filter=new" 200 "$(code "$BASE/api/decks/1/study?filter=new")"
check "GET /api/decks/1/study?filter=due" 200 "$(code "$BASE/api/decks/1/study?filter=due")"
check "GET /api/decks/search/cur" 200 "$(code $BASE/api/decks/search/cur)"
M=$(ls /home/sayantan/Projects/26-dec-2026/Glyph/data/media/ | head -1)
check "GET /media/$M" 200 "$(code $BASE/media/$M)"

echo "=== 2. Error handling ==="
check "GET nonexistent deck -> 404" 404 "$(code $BASE/api/decks/99999)"
check "GET nonexistent note -> 404" 404 "$(code $BASE/api/decks/1/notes/99999)"
check "POST deck empty name -> 400" 400 "$(code -X POST $BASE/api/decks -H 'Content-Type: application/json' -d '{"name":""}')"
check "POST note missing fields -> 400" 400 "$(code -X POST $BASE/api/decks/1/notes -H 'Content-Type: application/json' -d '{}')"
check "POST review invalid option -> 400" 400 "$(code -X POST $BASE/api/decks/1/study/review -H 'Content-Type: application/json' -d '{"noteId":1,"selectedOption":9}')"
check "GET study invalid filter -> falls back to all (200)" 200 "$(code "$BASE/api/decks/1/study?filter=bogus")"

echo "=== 3. Full CRUD + study flow on temp deck ==="
C=$(code -X POST $BASE/api/decks -H 'Content-Type: application/json' -d '{"name":"ZZ_SmokeTest"}')
check "create temp deck -> 201" 201 "$C"
DECK_ID=$(grep -o '"id":[0-9]*' /tmp/smoke_body | head -1 | cut -d: -f2)
echo "  temp deck id: $DECK_ID"

C=$(code -X POST $BASE/api/decks/$DECK_ID/notes -H 'Content-Type: application/json' \
  -d '{"question":"Smoke Q?","option1":"A","option2":"B","option3":"C","option4":"D","answer":1,"explanation":"smoke","tags":"smoke,test"}')
check "create note -> 201" 201 "$C"
NOTE_ID=$(grep -o '"id":[0-9]*' /tmp/smoke_body | head -1 | cut -d: -f2)
check "note id extracted" "nonempty" "$([ -n "$NOTE_ID" ] && echo nonempty || echo empty)"
echo "  note id: $NOTE_ID"

code "$BASE/api/decks/$DECK_ID/study?filter=all" >/dev/null
check "study session -> 200" 200 "200"
grep -q '"nextCard":{[^}]*"question":"Smoke Q?"' /tmp/smoke_body && check "study nextCard is our note" "yes" "yes" || { check "study nextCard is our note" "yes" "no"; head -c 300 /tmp/smoke_body; echo; }

code -X POST $BASE/api/decks/$DECK_ID/study/review -H 'Content-Type: application/json' \
  -d "{\"noteId\":$NOTE_ID,\"selectedOption\":1}" >/dev/null
check "submit correct review -> 200" 200 "200"
grep -q '"correct":true' /tmp/smoke_body && check "review graded correct" "yes" "yes" || { check "review graded correct" "yes" "no"; head -c 300 /tmp/smoke_body; echo; }
grep -q '"rating":3' /tmp/smoke_body && check "correct -> Good(3) auto-rating" "yes" "yes" || check "correct -> Good(3) auto-rating" "yes" "no"

code -X POST $BASE/api/decks/$DECK_ID/study/review -H 'Content-Type: application/json' \
  -d "{\"noteId\":$NOTE_ID,\"selectedOption\":2}" >/dev/null
check "submit wrong review -> 200" 200 "200"
grep -q '"correct":false' /tmp/smoke_body && check "review graded wrong" "yes" "yes" || check "review graded wrong" "yes" "no"
grep -q '"rating":1' /tmp/smoke_body && check "wrong -> Again(1) auto-rating" "yes" "yes" || check "wrong -> Again(1) auto-rating" "yes" "no"

C=$(code -X PUT $BASE/api/decks/$DECK_ID/notes/$NOTE_ID -H 'Content-Type: application/json' \
  -d '{"question":"Smoke Q2?","option1":"A","option2":"B","option3":"C","option4":"D","answer":2}')
check "update note -> 200" 200 "$C"
grep -q '"question":"Smoke Q2?"' /tmp/smoke_body && check "update persisted" "yes" "yes" || check "update persisted" "yes" "no"

code "$BASE/api/decks/$DECK_ID/stats" >/dev/null
check "stats after reviews -> 200" 200 "200"
grep -q '"totalReviews":2' /tmp/smoke_body && check "stats totalReviews=2" "yes" "yes" || { check "stats totalReviews=2" "yes" "no"; head -c 300 /tmp/smoke_body; echo; }

code "$BASE/api/decks/$DECK_ID/review-logs" >/dev/null
grep -q '"noteId":'"$NOTE_ID" /tmp/smoke_body && check "review logs recorded" "yes" "yes" || check "review logs recorded" "yes" "no"

C=$(code -X DELETE $BASE/api/decks/$DECK_ID)
check "delete temp deck -> 204" 204 "$C"
check "temp deck gone -> 404" 404 "$(code $BASE/api/decks/$DECK_ID)"
check "temp notes cascaded -> 404" 404 "$(code $BASE/api/decks/$DECK_ID/notes/$NOTE_ID)"

echo "=== RESULT: $PASS passed, $FAIL failed ==="
exit $FAIL