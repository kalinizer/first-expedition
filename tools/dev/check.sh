#!/bin/bash
# check.sh dir name
cd $1; godot --headless --path . --import > /tmp/ck_$2_imp.txt 2>&1
timeout 150 godot --headless --path . --script res://tests/HeadlessSuite.gd > /tmp/ck_$2.txt 2>&1; e=$?
echo "== $2 exit $e | $(grep -E 'passed,' /tmp/ck_$2.txt | tail -1) | script errors: $(grep -cE 'SCRIPT ERROR|Parse Error' /tmp/ck_$2.txt)"
grep -E 'FAIL|Parse Error|SCRIPT ERROR' /tmp/ck_$2.txt | sort | uniq -c | sort -rn | head -6
