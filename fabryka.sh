#!/usr/bin/env bash
mkdir -p /data
while true
do
    echo "Fabryka żyje $(date +%T)" | tee -a /data/fabryka.log
    sleep 5
done