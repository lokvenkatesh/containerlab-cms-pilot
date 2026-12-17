#!/bin/zsh
# Run once after ./clab.sh deploy: addresses for the pilot nodes, and the analysis tools for the users.
cd ${0:A:h}
LAB=clab-cms-pilot
# A helper container joins each node's network namespace (same trick as capture.sh) to set its IP and routes.
net() { docker run --rm --net container:$LAB-$1 --cap-add NET_ADMIN nicolaka/netshoot sh -c "$2"; }
# Routes cover 192.168.0.0/18 only: a /16 would also capture Docker Desktop's 192.168.65.x DNS and break internet access.
addr() { net $1 "ip link set eth1 mtu 1500; ip addr replace $2/24 dev eth1; ip route replace 192.168.0.0/18 via $3; ip route replace 10.0.0.0/8 via $3"; }

echo "== Addresses"
addr user1      192.168.13.10 192.168.13.1
addr user2      192.168.14.10 192.168.14.1
addr cache      192.168.15.10 192.168.15.1
addr dataserver 192.168.23.10 192.168.23.1

for u in user1 user2; do
  echo "== Installing curl, uproot and numpy in $u (1-2 min)"
  docker exec -e DEBIAN_FRONTEND=noninteractive -e PIP_ROOT_USER_ACTION=ignore $LAB-$u sh -c \
    'apt-get update -qq >/dev/null && apt-get install -y -qq curl >/dev/null && pip install -q --disable-pip-version-check uproot numpy && mkdir -p /work'
  docker cp cutflow.py $LAB-$u:/work/ >/dev/null
done

echo "== Reachability"
net user1 "ping -c 2 -W 2 192.168.15.10 >/dev/null && echo 'user1 -> cache OK'"
net cache "ping -c 2 -W 2 192.168.23.10 >/dev/null && echo 'cache -> data server OK (across the spines)'"
