#!/bin/bash
# Puts the data of the local copy back to the state of the rules database (never touched by browser tests).
W=${QA_WORK:-/d/js-qa}; WW=$(cd $W && pwd -W 2>/dev/null || pwd)
stop() { powershell -NoProfile -c "Get-NetTCPConnection -LocalPort $1 -State Listen -ErrorAction SilentlyContinue | select -Expand OwningProcess -Unique | % { \$p=(Get-CimInstance Win32_Process -Filter \"ProcessId=\$_\").ParentProcessId; Stop-Process -Id \$p,\$_ -Force -ErrorAction SilentlyContinue }"; }
stop 54361; stop 54359; stop 54358; sleep 2
rm -rf $W/lab/data && cp -r $W/lab/rules/data $W/lab/data && rm -f $W/lab/data/postmaster.pid
bash "$(dirname "$0")/lab.sh"
