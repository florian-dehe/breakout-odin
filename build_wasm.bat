@echo off

REM Build game as WASM
odin build web -target:js_wasm32 -build-mode:obj -out:dist/index.wasm.o ^
-define:RAYLIB_WASM_LIB=env.o -define:RAYGUI_WASM_LIB=env.o

REM Set ODIN_PATH variable
for /f %%i in ('odin root') do set "ODIN_PATH=%%i"
set files=dist\index.wasm.o %ODIN_PATH%\vendor\raylib\wasm\libraylib.a

REM Compile using Emscripten
set flags=-sUSE_GLFW=3 -sWASM_BIGINT -sWARN_ON_UNDEFINED_SYMBOLS=0 ^
-sASSERTIONS --shell-file web/shell.html
cmd /c emcc -g -o dist\index.html %files% %flags%
