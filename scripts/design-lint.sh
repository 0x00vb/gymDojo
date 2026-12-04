#!/bin/zsh
# Checks strength-training/Views against docs/design-system.md. Exit 1 on any violation.
# Allow a line by ending it with `// design-ok: <reason>`.
cd "${0:A:h}/../strength-training/Views" || exit 2
fail=0
check() {
  local rule=$1 pattern=$2
  local hits=$(grep -rnE "$pattern" . --include='*.swift' | grep -v 'design-ok' | grep -v '^./DesignSystem/Motion.swift')
  if [[ -n $hits ]]; then
    echo "✗ $rule"; echo "$hits" | sed 's/^/    /'; fail=1
  else
    echo "✓ $rule"
  fi
}
check "no UPPERCASE eyebrows (sentence case, 13 semibold fgMuted)" '\.textCase\(\.uppercase\)|\.uppercased\(\)'
check "no letter-spacing overrides on labels" '\.tracking\('
check "motion goes through Motion tokens" 'withAnimation|\.animation\((\.|[a-z]+:)'
check "no decorative gradients" 'RadialGradient|AngularGradient|EllipticalGradient'
check "no hard-coded black/white except on ink fills" 'Color\.(white|black)|\.foregroundStyle\(\.(white|black)\)'
exit $fail
