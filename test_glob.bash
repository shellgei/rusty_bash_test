#!/bin/bash -xv
# SPDX-FileCopyrightText: 2023 Ryuichi Ueda ryuichiueda@gmail.com
# SPDX-License-Identifier: GPL-3.0-or-later

err () {
	echo $0 LINE: $1 >> ./error
	echo "ERROR!" FILE: $0, LINENO: $1
	exit 1
}


repo_dir=${2:-~/GIT/rusty_bash}
test_dir="$PWD"
com="$repo_dir/target/release/sush"
cd "$repo_dir"

[ "$1" == "nobuild" ] || cargo build --release || err $LINENO
cd "$test_dir"

res=$($com <<< 'echo /bin/?' | grep -F '/bin/[')
[ "$?" == "0" ] || err $LINENO

res=$($com <<< 'echo /*' | grep '/etc')
[ "$?" == 0 ] || err $LINENO

res=$($com <<< 'echo ~+/*' | grep '*')
[ "$?" == 1 ] || err $LINENO

res=$($com <<< 'echo ~/*' | grep -F '/.')
[ "$?" == 1 ] || err $LINENO

res=$($com <<< 'echo ~/.*' | grep -F '/.')
[ "$?" == 0 ] || err $LINENO

res=$($com <<< 'echo /etc*/' | grep -F '/etc/')
[ "$?" == 0 ] || err $LINENO

res=$($com <<< 'echo .*' | grep -F './.')
[ "$?" == 1 ] || err $LINENO

res=$($com <<< 'echo ./*' | grep -F './')
[ "$?" == "0" ] || err $LINENO

res=$($com <<< 'echo *"$PATH"')
[ "$?" == "0" ] || err $LINENO

res=$($com <<< 'echo /*"b"*' | grep -F '*')
[ "$?" == "1" ] || err $LINENO

res=$($com <<< "echo /*'b'*" | grep -F '*')
[ "$?" == "1" ] || err $LINENO

res=$($com <<< 'echo /"*"' | grep -F '*')
[ "$?" == "0" ] || err $LINENO

res=$($com <<< 'cd /etc ; echo *.conf/' | grep -F '*')
[ "$?" == "0" ] || err $LINENO

res=$($com <<< 'echo @(あ|{い,う,})')
[ "$res" == "@(あ|い) @(あ|う) @(あ|)" ] || err $LINENO

res=$($com <<< 'a="*"; echo "@($a)"')
[ "$res" = '@(*)' ] || err $LINENO

res=$($com <<< 'echo \/e\tc/* | grep -F "*"')
[ $? -eq 1 ] || err $LINENO

if [ "$(uname)" = Linux ] ; then
	res=$($com <<< 'touch /tmp/2 ; echo /tmp/[1-5]' | grep 2)
	[ "$?" == "0" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/1 ; echo /tmp/[5-1]' | grep -- -)
	[ "$?" == "0" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/5 ; echo /tmp/[5-1]' | grep -- -)
	[ "$?" == "0" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/C ; echo /tmp/[A-D]' | grep C)
	[ "$?" == "0" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/c ; echo /tmp/[a-d]' | grep c)
	[ "$?" == "0" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/9 ; echo /tmp/[1-59]' | grep 9)
	[ "$?" == "0" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/{1..9} ; echo /tmp/[1-37-9]')
	[ "$res" == "/tmp/1 /tmp/2 /tmp/3 /tmp/7 /tmp/8 /tmp/9" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/{1..9} ; ls /tmp/[!1-37-9] | grep "/tmp/[1-9]" | xargs')
	[ "$res" == "/tmp/4 /tmp/5 /tmp/6" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/{1..9} ; echo /tmp/[1-]')
	[ "$res" == "/tmp/1" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/{1..9} ; ls /tmp/[!1-] | grep ^/tmp/1$')
	[ "$?" == "1" ] || err $LINENO
	
	res=$($com <<< 'touch /tmp/{1..9} ; ls /tmp/[!1-] | grep ^/tmp/5$')
	[ "$?" == "0" ] || err $LINENO
fi 

res=$($com << 'EOF'
mkdir -p /tmp/$$
cd /tmp/$$
mkdir a b
touch a/{aa,ab}
touch b/{bb,bc}
ln -s a c
shopt -s globstar
echo 1: **
echo 2: **/
echo 3: **/*
echo 4: **/**/*
echo 5: a/**
echo 6: a/**/**
rm a/*
rm b/*
rm c
rmdir a b
rmdir /tmp/$$
EOF
)
[ "$res" = "1: a a/aa a/ab b b/bb b/bc c
2: a/ b/ c/
3: a a/aa a/ab b b/bb b/bc c
4: a a/aa a/ab b b/bb b/bc c
5: a/ a/aa a/ab
6: a a/aa a/ab" ] || err $LINENO

res=$($com <<< 'shopt -u globskipdots ; echo /..*')
[ "$res" = "/.." ] || err $LINENO

res=$($com <<< 'shopt -u globskipdots ; echo /../.*')
[ "${res:0:12}" = "/../. /../.." ] || err $LINENO

if [ "$(uname)" = "Linux" ] ; then
	res=$($com <<< 'shopt -u globskipdots ; echo /..*/l* | grep lib')
	[ "$?" -eq 0 ] || err $LINENO
fi

res=$($com <<< 'case "]" in [a]] ) echo NG ;; esac')
[ "$res" = "" ] || err $LINENO

res=$($com <<< 'case "]" in [\]] ) echo OK ;; esac')
[ "$res" = "OK" ] || err $LINENO

res=$($com <<< 'case "]" in []] ) echo OK ;; esac')
[ "$res" = "OK" ] || err $LINENO

res=$($com <<< 'case "]" in [^]] ) echo NG ;; esac')
[ "$res" = "" ] || err $LINENO

echo $0 >> ./ok
