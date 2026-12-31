#!/bin/sh
set -eu
image=${1:?usage: smoke.sh IMAGE}
test "$(docker image inspect "$image" --format '{{.Config.User}}')" = "1000:1000"
docker run --rm -i --network none --read-only --cap-drop ALL --security-opt no-new-privileges --tmpfs /tmp:rw,exec,nodev,nosuid,mode=1777,size=512m --entrypoint /bin/sh "$image" -s <<'SCRIPT'
set -eu
test "$(id -u):$(id -g)" = 1000:1000
if touch /work/denied; then echo "unexpected root filesystem write" >&2; exit 1; fi
cd /tmp
printf '%s\n' '#include <stdio.h>' 'int main(void){ puts("c-static-ok"); return 0; }' > fixture.c
printf '%s\n' '#include <iostream>' 'int main(){ std::cout << "cxx-static-ok"; }' > fixture.cc
printf '%s\n' 'all:' '	cc -Wall -Werror -static -o fixture-c fixture.c' '	c++ -Wall -Werror -static -o fixture-cxx fixture.cc' > Makefile
make
test "$(./fixture-c)" = c-static-ok
test "$(./fixture-cxx)" = cxx-static-ok
for f in fixture-c fixture-cxx; do file "$f" | grep -E 'statically linked|static-pie linked'; if readelf -l "$f" | grep -q INTERP; then echo 'unexpected dynamic interpreter' >&2; exit 1; fi; done
gcc --version | head -1
echo 'PASS: rootless offline static C and C++ builds, make and actual execution'
SCRIPT
