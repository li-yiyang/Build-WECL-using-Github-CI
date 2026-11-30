#!/bin/bash
# This is a patch of
# https://fossil.turtleware.eu/wecl/file?name=make.sh
# original author: Daniel Kochmański
#
# What is patched:
# + removed the slime source
# + add -Oz -flto -g0 to reduce the final wasm size

LISP="${LISP:-ecl}"
source ~/Workshop/emsdk/emsdk_env.sh > /dev/null 2>/dev/null
emsdk activate latest >/dev/null 2>/dev/null

function clean () {
    echo "Cleaning..."
    rm -rf Build
    rm -f Code/{libecl*.a,wecl.js,wecl.wasm}
    rm -f Code/wasm-ecl/wecl.*
}

function distclean () {
    echo "Cleaning (hard)..."
    rm -rf Build
    rm -f Code/{libecl*.a,wecl.js,wecl.wasm}
    rm -rf Code/wasm-ecl/*
}

function build_mcclim() {
   echo "Building McCLIM..."
    cp -r packages.lisp utilities.lisp wecl.lisp script-loader.lisp \
       wecl.c jsapi wasm-ecl/
    pushd wasm-ecl
    emcc -O3 -Oz -flto -g0 \
         -DECL_MCCLIM=1 \
         -sASSERTIONS=1 \
         -sASYNCIFY -sASYNCIFY_STACK_SIZE=67108864 \
         -sASYNCIFY_IMPORTS=[cl_eval,js_wait,js_read] \
         -sSTACK_SIZE=67108864 \
         -sINITIAL_MEMORY=1073741824 \
         -sERROR_ON_UNDEFINED_SYMBOLS=0 \
         -sEXPORTED_RUNTIME_METHODS=ccall,cwrap,stringToNewUTF8,UTF8ToString,HEAPU8 \
         -sEXPORTED_FUNCTIONS=_wecl_late,_wecl_boot,_wecl_eval,_wecl_call,_wecl_test \
         --embed-file "help.doc" \
         --embed-file "jsapi" \
         --embed-file "packages.lisp" \
         --embed-file "utilities.lisp" \
         --embed-file "wecl.lisp" \
         --embed-file "script-loader.lisp" \
         libecl{,gc,gmp}.a libmcclim-null.a wecl.c -I./ -o wecl.js
    popd
    cp wasm-ecl/wecl.js wasm-ecl/wecl.wasm .
}

function build () {
    echo "Building..."
    cp -r packages.lisp utilities.lisp wecl.lisp script-loader.lisp \
       wecl.c jsapi wasm-ecl/
    pushd wasm-ecl
    emcc -O3 -Oz -flto -g0 \
         -sASSERTIONS=1 \
         -sASYNCIFY -sASYNCIFY_STACK_SIZE=67108864 \
         -sASYNCIFY_IMPORTS=[cl_eval,js_wait,js_read] \
         -sSTACK_SIZE=67108864 \
         -sINITIAL_MEMORY=1073741824 \
         -sERROR_ON_UNDEFINED_SYMBOLS=0 \
         -sEXPORTED_RUNTIME_METHODS=ccall,cwrap,stringToNewUTF8,UTF8ToString,HEAPU8 \
         -sEXPORTED_FUNCTIONS=_wecl_late,_wecl_boot,_wecl_eval,_wecl_call,_wecl_test \
         --embed-file "help.doc" \
         --embed-file "jsapi" \
         --embed-file "packages.lisp" \
         --embed-file "utilities.lisp" \
         --embed-file "wecl.lisp" \
         --embed-file "script-loader.lisp" \
         libecl{,gc,gmp}.a wecl.c -I./ -o wecl.js
    popd
    cp wasm-ecl/wecl.js wasm-ecl/wecl.wasm .
}

function serve () {
    echo "Serving..."
    pushd App
    ${LISP} --load "../webserver.lisp"
    popd
}

if [ "${1}" == "clean" ]; then
    clean
elif [ "${1}" == "distclean" ]; then
    distclean
elif [ "${1}" == "serve" ]; then
    serve
elif [ "${1}" == "build" ]; then
    clean
    cp -r Code Build
    pushd Build
    build
    popd
    rm -f App/wecl.{js,wasm}
    cp Build/wecl.{js,wasm} App/
elif [ "${1}" == "mcclim" ]; then
    clean
    cp -r Code Build
    pushd Build
    build_mcclim
    popd
    rm -f App/wecl.{js,wasm}
    cp Build/wecl.{js,wasm} App/
else
    echo "Command '${1}' not found."
fi
