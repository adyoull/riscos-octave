#!/bin/bash
# 66-rapidjson.sh: RapidJSON's headers into the sysroot (jsonencode and
# jsondecode; header-only).
set -e
. "$(dirname "$0")/env.sh"
rm -rf $SYS/include/rapidjson
cp -r $SRC/rapidjson/include/rapidjson $SYS/include/
ls $SYS/include/rapidjson/document.h
