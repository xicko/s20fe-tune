#!/bin/sh
# builds one magisk zip per module folder

for dir in tune dock; do
    VERSION=; VERSION_CODE=; ID=
    while IFS='=' read -r key value || [ -n "$key" ]; do
        case "$key" in
            id)          ID="$value" ;;
            version)     VERSION="$value" ;;
            versionCode) VERSION_CODE="$value" ;;
        esac
    done < "$dir/module.prop"
    out="$PWD/$ID-$VERSION-$VERSION_CODE.zip"
    rm -f "$out"
    (cd "$dir" && zip -r9 -q "$out" . -x "*.DS_Store" -x "__MACOSX*")
    echo "$out"
done
