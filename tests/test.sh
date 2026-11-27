#!/usr/bin/env bash
#
# Tests for ts2mpa: extract the audio from a transport stream and check its
# MD5 hash. Run it with 'make test', which builds ts2mpa first.
#

set -o pipefail
cd "$(dirname "$0")/.." || exit 1

expected=16ca542b014831455dbed9f04c9b754f

# Linux has md5sum, macOS has md5
md5_hash() {
	if command -v md5sum > /dev/null; then
		md5sum | cut -d ' ' -f 1
	else
		md5 -q
	fi
}

if ! actual=$(./ts2mpa -q tests/pips.ts - | md5_hash); then
	echo "FAIL: pips.ts (ts2mpa exited with an error)"
	exit 1
fi

if [ "$actual" != "$expected" ]; then
	echo "FAIL: pips.ts (MD5 is $actual, expected $expected)"
	exit 1
fi

echo "PASS: pips.ts"
