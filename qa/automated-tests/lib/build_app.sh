#!/bin/bash
# usage: build_app.sh <out folder> [extra flutter flags]; builds the app in $QA_WORK/app against the local server copy
cd "$QA_WORK/app" && flutter build web --no-web-resources-cdn --no-pub --no-wasm-dry-run --dart-define=JORDANSIDE_SUPABASE_URL=http://127.0.0.1:54361 --dart-define=JORDANSIDE_SUPABASE_KEY=lab --output "$1" "${@:2}"
