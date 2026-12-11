#!/bin/bash
# Run one Travis test leg of the upstream Gradle suite (AllTest* filter from build.gradle)
# and print every test task's summary and skipped test at the end of the log.
set -f
LEG="$1"
case "$LEG" in
  core-pqc)     TASKS=(:core:test --tests 'org.bouncycastle.pqc.*') ;;
  core-other)   TASKS=(:core:test -PexcludeTests='org.bouncycastle.pqc.*') ;;
  prov)         TASKS=(:prov:test) ;;
  util-pkix-pg) TASKS=(:util:test :pkix:test :pg:test) ;;
  *) echo "unknown leg $LEG"; exit 2 ;;
esac

# Travis kills a job after 10 minutes without output; some suites run longer silently.
( while true; do sleep 300; echo "keepalive: tests still running"; done ) &
HB=$!

rm -f build/seal-test-summary.txt
./gradlew --no-daemon --console=plain -s --init-script ci/seal-init.gradle "${TASKS[@]}"
RC=$?
kill $HB 2>/dev/null

echo "===== SEAL TEST REPORT ($LEG) ====="
if [ -f build/seal-test-summary.txt ]; then
  grep "SEAL SKIPPED" build/seal-test-summary.txt || echo "SEAL SKIPPED: none"
  grep "SEAL TEST SUMMARY" build/seal-test-summary.txt
else
  echo "no test summary produced"
  [ "$RC" -eq 0 ] && RC=1
fi
echo "gradle exit code: $RC"
exit $RC
