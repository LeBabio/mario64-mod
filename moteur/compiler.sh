#!/bin/bash
# Compile sm64coopdx avec le correctif « portails visibles ».
#
# Usage :
#   moteur/compiler.sh linux     -> build/us_pc/sm64coopdx
#   moteur/compiler.sh windows   -> build/us_pc/sm64coopdx.exe (compilation croisée depuis Linux)
#
# Prérequis (Ubuntu) : build-essential git python3 libsdl2-dev libglew-dev zlib1g-dev
#                      libcurl4-openssl-dev bsdextrautils (hexdump)
# Pour Windows en plus : mingw-w64 libz-mingw-w64-dev curl
#
# Aucune ROM n'est nécessaire pour compiler : le jeu la demande au premier lancement.
set -e
CIBLE=${1:-linux}
ICI=$(cd "$(dirname "$0")" && pwd)
TRAVAIL=${TRAVAIL:-$PWD/coopdx-portails}
COMMIT=8cd6e59   # version de sm64coopdx sur laquelle le correctif a été fait

if [ ! -d "$TRAVAIL" ]; then
    git clone https://github.com/coop-deluxe/sm64coopdx "$TRAVAIL"
    git -C "$TRAVAIL" checkout $COMMIT
    git -C "$TRAVAIL" apply "$ICI/portails-visibles.patch"
fi
cd "$TRAVAIL"

if [ "$CIBLE" = linux ]; then
    make -j"$(nproc)"
    exit 0
fi

# --- Windows (MinGW) : SDL2 et GLEW statiques dans ./winlibs ---
L=$TRAVAIL/winlibs; P=$L/prefix; T=$L/outils
if [ ! -f "$P/lib/libglew32.a" ]; then
    mkdir -p "$L" "$P" "$T"
    curl -sSL -o "$L/sdl.tgz"  https://github.com/libsdl-org/SDL/releases/download/release-2.30.9/SDL2-devel-2.30.9-mingw.tar.gz
    curl -sSL -o "$L/glew.tgz" https://github.com/nigels-com/glew/releases/download/glew-2.2.0/glew-2.2.0.tgz
    tar xzf "$L/sdl.tgz" -C "$L"; tar xzf "$L/glew.tgz" -C "$L"
    cp -r "$L"/SDL2-2.30.9/x86_64-w64-mingw32/* "$P/"
    sed -i "s|^prefix=.*|prefix=$P|" "$P/bin/sdl2-config"
    make -C "$L/glew-2.2.0" SYSTEM=linux-mingw64 HOST=x86_64-w64-mingw32 glew.lib.static
    cp -r "$L/glew-2.2.0/include/GL" "$P/include/"
    cp "$L/glew-2.2.0/lib/libglew32.a" "$P/lib/"
    # GLEW statique : GLEW_STATIC doit être défini partout où glew.h est inclus
    sed -i '0,/#ifndef __glew_h__/s//#ifndef GLEW_STATIC\n#define GLEW_STATIC\n#endif\n#ifndef __glew_h__/' "$P/include/GL/glew.h"
fi
# Préfixe d'outils « mgw- » (variante posix de gcc, pour les pthreads)
mkdir -p "$T"
for t in gcc g++ cpp; do ln -sf /usr/bin/x86_64-w64-mingw32-$t-posix "$T/mgw-$t"; done
for t in ar as objcopy objdump windres ld nm strip; do ln -sf /usr/bin/x86_64-w64-mingw32-$t "$T/mgw-$t"; done
ln -sf "$P/bin/sdl2-config" "$T/mgw-sdl2-config"
ln -sf /usr/bin/x86_64-w64-mingw32-windres "$T/windres"

PATH=$T:$PATH make -j"$(nproc)" WINDOWS_BUILD=1 CROSS=mgw- EXTRA_CFLAGS="-I$P/include"
echo "Fini : $TRAVAIL/build/us_pc/sm64coopdx.exe"
