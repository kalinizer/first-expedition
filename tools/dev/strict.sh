cd ${G:-/home/user/game}
cat > override.cfg <<'X'
[debug]
gdscript/warnings/untyped_declaration=2
gdscript/warnings/unused_variable=2
gdscript/warnings/unused_parameter=2
gdscript/warnings/unused_local_constant=2
gdscript/warnings/unused_private_class_variable=2
gdscript/warnings/shadowed_variable=2
gdscript/warnings/shadowed_variable_base_class=2
gdscript/warnings/shadowed_global_identifier=2
gdscript/warnings/unreachable_code=2
gdscript/warnings/standalone_expression=2
gdscript/warnings/integer_division=0
gdscript/warnings/narrowing_conversion=2
gdscript/warnings/static_called_on_instance=2
gdscript/warnings/unused_signal=2
gdscript/warnings/confusable_local_declaration=2
gdscript/warnings/incompatible_ternary=2
X
timeout 100 godot --headless --path . --script res://tests/CheckScripts.gd 2>&1 | grep -E 'ERROR|BROKEN|checked|at: GDS' | grep -v 'Failed to load' | head -${1:-40}
rm -f override.cfg
