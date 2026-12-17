#!/usr/bin/env bash
set -euo pipefail
awk '
  /^MemTotal:/ { total=$2 }
  /^MemAvailable:/ { available=$2 }
  END {
    if (total > 0) printf "%d\n", ((total-available)*100/total + 0.5)
    else print "0"
  }
' /proc/meminfo
