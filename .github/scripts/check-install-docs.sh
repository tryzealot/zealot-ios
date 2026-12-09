#!/bin/bash
# Guard the install docs and repo layout after dropping CocoaPods from the Example.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

if git ls-files --error-unmatch _Pods.xcodeproj >/dev/null 2>&1 || [ -e _Pods.xcodeproj ]; then
  echo 'error: _Pods.xcodeproj is a leftover CocoaPods symlink and must be removed' >&2
  exit 1
fi

if grep -q ':branch' README.md; then
  echo 'error: README.md must not install the SDK from a branch; use the release tag' >&2
  exit 1
fi

if ! grep -q ':tag =>' README.md || ! grep -q 'from: "' README.md; then
  echo 'error: CocoaPods and SwiftPM install examples must both resolve a release tag' >&2
  exit 1
fi

echo 'install docs and repo layout are clean'
