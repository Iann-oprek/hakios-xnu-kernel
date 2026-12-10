#!/bin/bash
# Make ../../Mu-cupid: a clone of the Mu-Silicium fork our port was made on
# (obaosp/uefi-cupid, a Project-Silicium/Mu-Silicium fork with the WaipioPkg
# SM8450 silicon package cupid needs), at the commit in BASE, with the cupid
# port (this directory) put into it. See README.md here for how to build it.
set -e
cd "$(dirname "$(readlink -f "$0")")"
MU=../../Mu-cupid
[ -e $MU ] && { echo "uefi/cupid/apply.sh: $MU already exists"; exit 1; }
git clone https://github.com/obaosp/uefi-cupid.git $MU
git -C $MU checkout -q "$(cat BASE)"
git -C $MU submodule update --init --recursive
git -C $MU apply --whitespace=nowarn "$PWD/mu-silicium.patch"
cp -r files/. $MU/
echo "uefi/cupid/apply.sh: done; next: uefi/cupid/README.md"
