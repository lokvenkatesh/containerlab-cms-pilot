#!/bin/zsh
# Two-user pilot: both users fetch ZZTo4L.root through the shared cache, then run the same fixed cutflow.
# Pass = the data server sends the file once, both downloads have the same sha256, both cutflows are identical.
cd ${0:A:h}
LAB=clab-cms-pilot
RUN=$(date +%Y%m%d-%H%M%S)          # new cache key per run, so every run starts with an empty cache
X() { docker exec $LAB-$1 "${@:2}"; }
START=$(docker logs $LAB-dataserver 2>/dev/null | wc -l)
OUT=results/run-$RUN.txt
{
for u in user1 user2; do
  echo "\n== $u: download ZZTo4L.root through the cache"
  X $u sh -c "rm -f /work/ZZTo4L.root; curl -s -H 'X-Pilot-Run: $RUN' -o /work/ZZTo4L.root -D /tmp/h -w 'size=%{size_download} bytes  time=%{time_total}s\n' http://192.168.15.10/data/ZZTo4L.root; grep -i x-cache-status /tmp/h"
  X $u sha256sum /work/ZZTo4L.root
  echo "== $u: fixed H->4l cutflow"
  X $u python /work/cutflow.py /work/ZZTo4L.root /work/cutflow.json
  X $u sha256sum /work/cutflow.json
done
echo "\n== Data server: requests for ZZTo4L.root during this run (expected: exactly 1)"
docker logs $LAB-dataserver 2>/dev/null | tail -n +$((START+1)) | grep ZZTo4L || echo "(none)"
} 2>&1 | tee $OUT
echo "\nResults saved to $PWD/$OUT"
