#!/bin/bash -xv
# SPDX-FileCopyrightText: 2025 Ryuichi Ueda ryuichiueda@gmail.com
# SPDX-License-Identifier: GPL-3.0-or-later

if [ "${BASH_VERSION:0:1}" -lt 5 ] ; then
	echo "Run on Bash 5 or later" >&2
	echo $0 LINE: $LINENO >> ./error
	exit 1
fi

err () {
	echo $0 LINE: $1 >> ./error
	echo "ERROR!" FILE: $0, LINENO: $1
	rm -f $tmp-*
	exit 1
}

repo_dir=${2:-~/GIT/rusty_bash}
test_dir="$PWD"
com="$repo_dir/target/debug/sush"
cd "$repo_dir"
tmp=/tmp/$$

[ "$1" == "nobuild" ] || cargo build || err $LINENO
cd "$test_dir"

res=$($com <<< "echo $'\U0000'$'\U0001\U0002\U0000'" | xxd -ps)
[ "$res" = "01020a" ] || err $LINENO

res=$($com <<< 'printf "\%d" 1')
[ "$res" = '\1' ] || err $LINENO

res=$($com <<< 'printf "\U0038"')
[ "$res" = '8' ] || err $LINENO

res=$($com <<< 'printf "\x38"')
[ "$res" = '8' ] || err $LINENO

res=$($com <<< 'printf "\x19" | xxd -ps')
[ "$res" = '19' ] || err $LINENO

res=$($com <<< "echo $'\x2A'")
[ "$res" = '*' ] || err $LINENO

res=$($com <<< "eval echo $'\x2A'")
[ "$res" != '*' ] || err $LINENO

res=$($com <<< "eval \"echo $'\x2A'\"")
[ "$res" = '*' ] || err $LINENO

res=$($com <<< 'printf "\x80" | xxd -ps')
[ "$res" = '80' ] || err $LINENO

res=$($com <<< 'LC_ALL=fr_FR.ISO8859-1 printf "\x80" | xxd -ps')
[ "$res" = '80' ] || err $LINENO

res=$($com <<< 'LC_ALL=fr_FR.ISO8859-1 printf "\U80" | xxd -ps')
[ "$res" = '80' ] || err $LINENO

if [ "$(uname)" = "Linux" ] ; then
	res=$($com <<< 'LC_CTYPE=fr_FR.ISO8859-1 printf "\U80" | xxd -ps')
	[ "$res" = '80' ] || err $LINENO
fi

res=$($com <<< "echo $'\Ufffffffe' | xxd -ps")
[ "$res" = '0a' ] || err $LINENO

res=$($com <<< "echo $'\U80000000' | xxd -ps")
[ "$res" = '0a' ] || err $LINENO

res=$($com <<< "echo $'\U79999999' | xxd -ps")
[ "$res" = 'fdb9a699a6990a' ] || err $LINENO

res=$($com <<< "printf '\uff'")
[ "$res" = 'ÿ' ] || err $LINENO

res=$($com <<< "printf '%b\n' '\303\251'")
[ "$res" = 'é' ] || err $LINENO

res=$($com << 'EOF'
a=$'\303\251' ; echo ${#a}
EOF
)
[ "$res" = '1' ] || err $LINENO

res=$($com <<< "printf '\uffffffff'")
[ "$res" = $'\357\277\277ffff' ] || err $LINENO

res=$($com <<< "printf '%.4f\n' 1")
[ "$res" = "1.0000" ] || err $LINENO

### Not work on Bash 3 (mac)
res=$($com << 'EOF'
a=$'\303'$'\251' ; echo ${#a}
EOF
)
[ "$res" = '1' ] || err $LINENO

res=$($com << 'EOF'
A=あ
B=$'\x81'
case $A in *$B*) echo match ;; esac
EOF
)
[ "$res" = 'match' ] || err $LINENO

res=$($com << 'EOF'
euro=$'\xe2\x82\xac'
o202=$'\x82'
echo "${euro##*$o202}" | xxd -ps
EOF
)
[ "$res" = 'ac0a' ] || err $LINENO

if [ "$(uname)" = "Linux" ] ; then
	res=$($com <<< "LANG=C printf '\Uff'")
	[ "$res" = '\u00FF' ] || err $LINENO
fi

res=$($com << 'EOF' 2>&1
a=$'\065\247\100\063\231\053\306\123\070\237\242\352\263'
$a
EOF
)
[ "$(echo $res | awk '{print $4}')" = '$'\''5\247@3\231+\306S8\237\242\352\263'\'':' ] || err $LINENO

res=$($com <<< 'function /a { echo hoge ; }; /a')
[ "$res" = 'hoge' ] || err $LINENO

res=$($com <<< 'foo-a () { echo hoge ; }; foo-a')
[ "$res" = 'hoge' ] || err $LINENO

res=$(LANG=C $com << 'EOF'
cat <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN <<FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN
FIN

echo NG
EOF
)
[ $? -eq 2 ] || err $LINENO
[ "$res" = "" ] || err $LINENO

res=$( $com << 'EOF'
foo() { echo OK; }
export -f foo
env | grep 'foo%%'
EOF
)
[ $? -eq 0 ] || err $LINENO

res=$( $com << 'EOF'
foo() { echo OK; }
export -f foo
unset -f foo
env | grep 'foo%%'
EOF
)
[ $? -eq 1 ] || err $LINENO

res=$( $com << EOF
foo() { echo OK; }
export -f foo
$com -c foo
EOF
)
[ "$res" = "OK" ] || err $LINENO

rm -f $tmp-*
echo $0 >> ./ok
exit
