#!/usr/bin/env bash
#
# Tests for ts2mpa: extract the audio from a transport stream and check its
# MD5 hash. Run it with 'make test', which builds ts2mpa first.
#
# In pips.ts, the audio is on PID 2002 (0x7d2) with PES stream ID 0xd4,
# and the PMT is on PID 2000. It ends after 11 whole PES packets, which
# hold 88 whole MPEG audio frames.
#

cd "$(dirname "$0")/.." || exit 1

expected=16ca542b014831455dbed9f04c9b754f
failed=0

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

# Linux has md5sum, macOS has md5
md5_hash() {
	if command -v md5sum > /dev/null; then
		md5sum | cut -d ' ' -f 1
	else
		md5 -q
	fi
}

pass() {
	echo "PASS: $1"
}

fail() {
	echo "FAIL: $1 ($2)"
	failed=1
}

# Check that a file ts2mpa wrote has the expected MD5 hash
check_md5() {
	local name=$1 file=$2 actual

	if [ ! -f "$file" ]; then
		fail "$name" "$file was not written"
		return
	fi

	actual=$(md5_hash < "$file")
	if [ "$actual" = "$expected" ]; then
		pass "$name"
	else
		fail "$name" "MD5 is $actual, expected $expected"
	fi
}

# Check that a file ts2mpa wrote is empty
check_empty() {
	local name=$1 file=$2

	if [ ! -f "$file" ]; then
		fail "$name" "$file was not written"
	elif [ -s "$file" ]; then
		fail "$name" "$file is not empty"
	else
		pass "$name"
	fi
}

# Check that ts2mpa printed a message (into $tmp/messages.txt)
check_message() {
	if grep -qF "$1" "$tmp/messages.txt"; then
		pass "prints '$1'"
	else
		fail "prints '$1'" "it doesn't"
	fi
}

# Check that a command fails
check_fails() {
	local name=$1
	shift

	if "$@" < /dev/null > /dev/null 2>&1; then
		fail "$name" "it exited with status 0"
	else
		pass "$name"
	fi
}


# Extracting the audio

./ts2mpa -q tests/pips.ts "$tmp/named.mp2"
check_md5 "named output file" "$tmp/named.mp2"

./ts2mpa -q tests/pips.ts - > "$tmp/stdout.mp2"
check_md5 "output to STDOUT" "$tmp/stdout.mp2"

./ts2mpa -q - "$tmp/stdin.mp2" < tests/pips.ts
check_md5 "input from STDIN" "$tmp/stdin.mp2"

cp tests/pips.ts "$tmp/pips.ts"
./ts2mpa -q "$tmp/pips.ts"
check_md5 "automatic output file name" "$tmp/pips.mp2"

./ts2mpa -q -p 2002 tests/pips.ts "$tmp/pid-decimal.mp2"
check_md5 "-p 2002 (PID in decimal)" "$tmp/pid-decimal.mp2"

./ts2mpa -q -p 0x7d2 tests/pips.ts "$tmp/pid-hex.mp2"
check_md5 "-p 0x7d2 (PID in hex)" "$tmp/pid-hex.mp2"

./ts2mpa -q -s 0xd4 tests/pips.ts "$tmp/stream-id.mp2"
check_md5 "-s 0xd4 (stream ID)" "$tmp/stream-id.mp2"


# Messages

./ts2mpa tests/pips.ts "$tmp/messages.mp2" 2> "$tmp/messages.txt"
check_message "MPEG-1 layer 2, 96 kbps, 48000 Hz, Mono"
check_message "TS packets processed: 210"
check_message "Total written: 25344 bytes"

./ts2mpa -q tests/pips.ts "$tmp/quiet.mp2" 2> "$tmp/quiet.txt"
check_empty "-q prints nothing" "$tmp/quiet.txt"


# No audio to extract: ts2mpa writes an empty file (and still exits with 0)

./ts2mpa -q -p 2000 tests/pips.ts "$tmp/pmt.mp2"
check_empty "-p 2000 (the PMT) gives no audio" "$tmp/pmt.mp2"

./ts2mpa -q -s 0xc0 tests/pips.ts "$tmp/other-stream-id.mp2"
check_empty "-s 0xc0 (another stream ID) gives no audio" "$tmp/other-stream-id.mp2"

./ts2mpa -q /dev/null "$tmp/empty.mp2"
check_empty "empty input gives no audio" "$tmp/empty.mp2"



# Bad command lines (their output files are in $tmp, in case one works)

check_fails "no arguments" ./ts2mpa
check_fails "missing input file" ./ts2mpa tests/missing.ts "$tmp/missing.mp2"
check_fails "-p 0" ./ts2mpa -p 0 tests/pips.ts "$tmp/bad-pid.mp2"
check_fails "-s abc" ./ts2mpa -s abc tests/pips.ts "$tmp/bad-stream-id.mp2"
check_fails "unknown option -x" ./ts2mpa -x tests/pips.ts "$tmp/bad-option.mp2"
check_fails "STDIN with no output file" ./ts2mpa -


exit $failed
