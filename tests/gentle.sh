# Sourced by the test scripts. Tests run beside servers on the same machine: lowest useful priority, at most a third of the processors (MOC_TEST_CPUS=n for another number, 0 = no limit),
# and one temporary folder that is removed at the end, whatever the tools in between leave behind (swiftc leaves empty folders). Children inherit all of it, so the first script decides.
if [ -z "${MOC_GENTLE:-}" ]; then
  export MOC_GENTLE=1
  renice -n 15 -p $$ >/dev/null 2>&1 || true
  if command -v taskset >/dev/null 2>&1; then
    all=$(nproc --all 2>/dev/null || nproc); use=${MOC_TEST_CPUS:-$(( all / 3 > 2 ? all / 3 : 2 ))}
    if [ "$use" -gt 0 ] && [ "$use" -lt "$all" ]; then taskset -pc $(( all - use ))-$(( all - 1 )) $$ >/dev/null 2>&1 || true; fi
  fi
  MOC_GENTLE_TMP=$(mktemp -d "${TMPDIR:-/tmp}/moc-tmp.XXXXXXXX"); export TMPDIR=$MOC_GENTLE_TMP
  trap 'rm -rf "$MOC_GENTLE_TMP"' EXIT
  gentle_clean() { rm -rf "$MOC_GENTLE_TMP"; }
else
  gentle_clean() { :; }
fi
