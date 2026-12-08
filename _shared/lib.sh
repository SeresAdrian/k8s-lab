# Tiny test helpers used by every lab's verify.sh. Usage: source ../_shared/lib.sh
PASS=0; FAIL=0
ok()   { echo "  PASS  $1"; PASS=$((PASS+1)); }
bad()  { echo "  FAIL  $1"; [ -n "${2:-}" ] && echo "        hint: $2"; FAIL=$((FAIL+1)); }
# check "description" "hint" command...
check() { local d="$1" h="$2"; shift 2; if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d" "$h"; fi; }
# eq "description" "hint" expected actual
eq() { if [ "$3" = "$4" ]; then ok "$1"; else bad "$1 (expected '$3', got '$4')" "$2"; fi; }
summary() { echo; echo "Result: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]; }
