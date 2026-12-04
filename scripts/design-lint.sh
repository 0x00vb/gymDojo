#!/bin/zsh
# Checks the app's SwiftUI code against docs/design-system.md. Exit 1 on any violation.
# Allow a line by ending it with `// design-ok: <reason>`. Run: scripts/design-lint.sh
cd "$(dirname "$0")/../strength-training" || exit 2
files=(${(f)"$(find Views ContentView.swift -name '*.swift' ! -name 'Motion.swift')"})
fail=0
check() {
  local rule=$1 pattern=$2
  local hits=$(grep -nE "$pattern" $files | grep -v 'design-ok' | grep -v '#Preview')
  if [[ -n $hits ]]; then
    echo "✗ $rule"; echo "$hits" | sed 's/^/    /'; fail=1
  else
    echo "✓ $rule"
  fi
}
check "no UPPERCASE labels (sentence case)" '\.textCase\(\.uppercase\)|\.uppercased\(\)|Text\("[A-Z]{2,}[A-Z ]*"\)'
check "no letter-spacing overrides on labels" '\.tracking\('
check "motion goes through Motion tokens (.motion / withMotion)" 'withAnimation|\.animation\('
check "no decorative gradients" 'RadialGradient|AngularGradient|EllipticalGradient|LinearGradient'
check "no hard-coded black/white except on ink fills" '\((\.|Color\.)(white|black)\b|color: \.(white|black)'
exit $fail
