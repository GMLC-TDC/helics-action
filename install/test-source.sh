#!/bin/bash
# Exercise the real Git, CMake and install steps without contacting GitHub.
set -eu
installer="$(cd "$(dirname "$0")" && pwd)/install-helics-source.sh"
fixtures=$(mktemp -d)
trap 'rm -rf "$fixtures"' EXIT
export fixtures GITHUB_OUTPUT="$fixtures/outputs" INSTALL_PREFIX="$fixtures/install prefix" sudo_cmd=""

mkdir -p "$fixtures/boost_test"
touch "$fixtures/boost_test/test.hpp"
tar -C "$fixtures" -cjf "$fixtures/boost.tar.bz2" boost_test
curl() {
	case "${!#}" in
	*/boost/*) cp "$fixtures/boost.tar.bz2" download.tar.bz2 ;;
	*/v3.1.0/Helics-v3.1.0-source.tar.gz) cp "$fixtures/release.tar.gz" helics.tar.gz ;;
	*) echo "Unexpected download: ${!#}" >&2 && return 1 ;;
	esac
}
export -f curl

cd "$fixtures"
git init -q -b feature/test upstream
cd upstream
cat >CMakeLists.txt <<'EOF'
cmake_minimum_required(VERSION 3.18)
project(Example NONE)
install(FILES revision DESTINATION share)
EOF
echo first >revision
git add CMakeLists.txt revision
git -c user.name=Test -c user.email=test@example.org commit -qm first
first=$(git rev-parse HEAD)
echo second >revision
git -c user.name=Test -c user.email=test@example.org commit -qam second
second=$(git rev-parse HEAD)
echo release >revision
tar -czf "$fixtures/release.tar.gz" CMakeLists.txt revision
export GIT_ALLOW_PROTOCOL=file GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0="url.file://$PWD.insteadOf" GIT_CONFIG_VALUE_0=https://github.com/GMLC-TDC/HELICS.git

check_revision() {
	local actual
	actual=$(cat "$INSTALL_PREFIX/share/revision")
	if [[ "$actual" != "$1" ]]; then
		echo "Expected $1, installed $actual" >&2
		exit 1
	fi
	echo "Installed $actual"
}

export HELICS_VERSION=v3.1.0
HELICS_REF=feature/test bash "$installer"
check_revision second
grep -Fx "version=$second" "$GITHUB_OUTPUT"
rm "$INSTALL_PREFIX/share/revision"
HELICS_REF="$first" bash "$installer"
check_revision first
grep -Fx "version=$first" "$GITHUB_OUTPUT"
if HELICS_REF=missing bash "$installer"; then
	echo "A missing branch should fail the install" >&2
	exit 1
fi
check_revision first
rm "$INSTALL_PREFIX/share/revision"
HELICS_REF="" bash "$installer"
check_revision release
