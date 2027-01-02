#!/bin/bash
# Starts the local server copy and the web servers if their ports are closed. Nothing here talks to the live server.
W=${QA_WORK:-/d/js-qa}; HERE=$(cd "$(dirname "$0")" && pwd -W 2>/dev/null || pwd); up() { (exec 3<>/dev/tcp/127.0.0.1/$1) 2>/dev/null; }
mkdir -p $W/logs; cd $W/lab
up 54359 || { rm -f data/postmaster.pid; nohup node db.js > ../logs/db.log 2>&1 & for i in $(seq 30); do sleep 1; up 54359 && break; done; sleep 2; }
up 54361 || { nohup node server.js > ../logs/server.log 2>&1 & sleep 2; }
up 8835 || { QA_WORK=$(cd $W && pwd -W 2>/dev/null || pwd) nohup node "$HERE/serve.js" > ../logs/serve.log 2>&1 & sleep 1; }
for p in 54359 54361 8835 8836 8837 8838; do up $p && echo "port $p up" || echo "port $p DOWN"; done
# second database only for the rule tests, so that they never disturb a browser test
[ -d $W/lab/rules ] && { up 54358 || { cd $W/lab/rules; rm -f data/postmaster.pid; nohup node db.js > db.log 2>&1 & sleep 5; }; up 54358 && echo "port 54358 up"; }
