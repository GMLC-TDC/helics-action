#!/bin/bash

set -e

# For local builds set INSTALL_PREFIX, sudo_cmd and either HELICS_VERSION or HELICS_REF.

# Set up a temporary directory
echo "Creating temporary directory"
tmpdir="$(mktemp -d)"
pushd "$tmpdir" || exit
trap 'popd >/dev/null; rm -rf "$tmpdir"' EXIT

# Pick a CMake generator based on the platform
CMAKE_GEN=""
if [[ "$(uname -s)" != MINGW* ]]; then CMAKE_GEN="-GNinja"; fi

if [[ -n "${HELICS_REF:-}" ]]; then
	# Only fetch a branch from HELICS or a full commit ID.
	ref=$HELICS_REF
	if [[ ! "$ref" =~ ^[0-9a-fA-F]{40}$ ]]; then
		ref="refs/heads/$ref"
		git check-ref-format "$ref"
	fi
	git init -q
	git remote add origin https://github.com/GMLC-TDC/HELICS.git
	git fetch --no-tags --depth=1 origin "$ref"
	git checkout --quiet --detach FETCH_HEAD
	git submodule update --init --recursive
	revision=$(git rev-parse HEAD)
else
	# Download HELICS release source archive
	SOURCE_ARCHIVE="Helics-${HELICS_VERSION}-source.tar.gz"
	echo "Downloading HELICS source archive ($SOURCE_ARCHIVE)"
	curl -o "helics.tar.gz" -L "https://github.com/GMLC-TDC/HELICS/releases/download/${HELICS_VERSION}/${SOURCE_ARCHIVE}"

	# Extract HELICS source code
	echo "Extracting HELICS archive"
	tar xf "helics.tar.gz"
fi

# Install Boost
echo "Installing Boost"
BOOST_VERSION="1.82.0"
BOOST_ROOT="$PWD/boost-prefix"
BOOST_URL="https://sourceforge.net/projects/boost/files/boost/${BOOST_VERSION}/boost_${BOOST_VERSION//./_}.tar.bz2/download"
(
	tmp_boost="$(mktemp -d "$tmpdir/boost.XXXXXXXX")"
	pushd "$tmp_boost"
	curl --insecure --location --output "download.tar.bz2" "$BOOST_URL"
	tar xfj "download.tar.bz2"
	mkdir -p "$BOOST_ROOT"
	cp -r boost_*/* "$BOOST_ROOT"
	popd
	rm -rf "$tmp_boost"
)
export BOOST_ROOT

# Build HELICS
echo "Building HELICS"
mkdir build
cd build || exit
cmake ${CMAKE_GEN} -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_STANDARD=20 -DHELICS_BUILD_CXX_SHARED_LIB=ON -DHELICS_BUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF -DHELICS_ZMQ_SUBPROJECT=ON ..
cmake --build . --parallel

# Install HELICS
echo "Installing HELICS"
${sudo_cmd:-} cmake --build . --target install

if [[ -n "${HELICS_REF:-}" && -n "${GITHUB_OUTPUT:-}" ]]; then
	echo "version=$revision" >>"$GITHUB_OUTPUT"
fi
