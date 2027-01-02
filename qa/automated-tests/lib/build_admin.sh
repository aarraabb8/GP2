#!/bin/bash
# Builds the admin site for the local server copy. Stops when the result still names the live server.
S=$(cd "$(dirname "$0")/../../../admin_web" && pwd); cd "$QA_WORK/admin_src" || exit 1
rm -rf src && cp -r "$S/src" src
VITE_SUPABASE_URL=http://127.0.0.1:54361 VITE_SUPABASE_KEY=lab npx vite build --outDir ../admin --emptyOutDir || exit 1
if grep -q "supabase\.co" ../admin/assets/*.js; then echo "STOP: this build talks to the live server"; rm -rf ../admin/assets; exit 1; fi
echo "admin ready"
