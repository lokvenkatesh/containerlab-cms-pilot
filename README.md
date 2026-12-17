# Two-user CMS pilot with containerlab

The first step toward a multi-user CMS network testbed for SciNet: two analysis users read the same CMS Open Data file through a shared cache, over a multivendor leaf-spine fabric that runs on a laptop.

It builds on Everson Borges's [containerlab-leaf-spine](https://github.com/eversonscherrer/containerlab-leaf-spine) lab (the fabric, router configs and `clab.sh` come from there) and adds four nodes: two users, a cache and a data server.

**Visual explainer:** [lokvenkatesh.github.io/containerlab-cms-pilot](https://lokvenkatesh.github.io/containerlab-cms-pilot/), an interactive walk-through of the pilot, the results and what comes next.

**Pass criteria:** the data server sends the file **once**, and both users get **identical** files and **identical** cutflows.

```mermaid
flowchart TD
    BL["border-leaf<br/>FRR · AS 65000"]
    S1["spine1<br/>Nokia SR Linux · AS 65100"]
    S2["spine2<br/>FRR · AS 65100"]
    L1["leaf1<br/>Nokia SR Linux · AS 65101"]
    L2["leaf2<br/>Nokia SR Linux · AS 65102"]
    U1(["user1 · cutflow<br/>192.168.13.10"])
    U2(["user2 · cutflow<br/>192.168.14.10"])
    C(["cache · nginx<br/>192.168.15.10"])
    D(["dataserver · nginx<br/>ZZTo4L.root<br/>192.168.23.10"])

    BL --- S1
    BL --- S2
    S1 --- L1
    S1 --- L2
    S2 --- L1
    S2 --- L2
    L1 --- U1
    L1 --- U2
    L1 --- C
    L2 --- D

    classDef frr fill:#5bc0f8,stroke:#1b6fa8,color:#000
    classDef srl fill:#0b1f4d,stroke:#5bc0f8,color:#fff
    classDef host fill:#f4f4f4,stroke:#888,color:#000
    classDef pilot fill:#ffe6b3,stroke:#c78a00,color:#000
    class BL,S2 frr
    class S1,L1,L2 srl
    class U1,U2,C,D pilot
```

The users reach the cache through leaf1 only. The cache reaches the data server across the spines, so the one transfer we count really crosses the fabric. Everson's tc1, tc2 and client are still in the topology (not shown).

## How it works

1. user1 asks the cache for `ZZTo4L.root`. The cache doesn't have it (MISS), fetches it from the data server and keeps a copy.
2. user2 asks for the same file. The cache answers from its copy (HIT); the data server sends nothing.
3. Both users run the same fixed cutflow (`cutflow.py`) on their copy.
4. The run passes if the data server logged one request, both sha256 sums match, and both cutflows are identical.

The cutflow is deliberately fixed (no agent), so any difference between users comes from the network or the cache, not from the analysis. An agent-driven analysis can be swapped in once sharing is confirmed.

## Requirements

- Docker Desktop with about 8 GB of memory assigned to it, and about 6 GB of free disk for images and data.
- `ZZTo4L.root` in `data/` (572.5 MiB, not stored in the repo): see [data/README.md](data/README.md).
- Nothing else: containerlab runs in a container (see `clab.sh`), and the users install their Python tools in `setup.sh`.

## Usage

```bash
./clab.sh deploy             # start the lab (12 nodes)
# wait 1-2 minutes for SR Linux to boot and BGP to come up
./setup.sh                   # addresses for the pilot nodes, tools for the users
./run_pilot.sh               # the experiment; output is also saved to results/run-<timestamp>.txt
./clab.sh destroy --cleanup  # stop and remove everything
```

Every `run_pilot.sh` run starts with an empty cache: it sends a new `X-Pilot-Run` tag that is part of the cache key.

Useful checks:

```bash
docker logs clab-cms-pilot-dataserver | grep ZZTo4L          # every request the data server received
docker exec -it clab-cms-pilot-user1 bash                    # user shell
docker exec -it clab-cms-pilot-leaf1 sr_cli                  # SR Linux CLI
```

## Results

First run on December 16, 2026 (details in [results/2026-12-16-first-run.md](results/2026-12-16-first-run.md)):

| Check | Result |
|---|---|
| Requests for ZZTo4L.root at the data server | 1 (600,302,406 bytes) |
| Cache status | user1 MISS, user2 HIT |
| Download time | user1 134.8 s, user2 68.2 s |
| sha256 of the downloaded file | identical on both users |
| Cutflow | identical on both users (3,333,903 → 49,811 events in 118 < m4l < 130 GeV) |

This is a validation cutflow, not a physics measurement: ZZTo4L is a background sample. Times reflect software forwarding on a laptop.

## Addressing

| Segment | Prefix |
|---|---|
| Everson's fabric and clients | as in [containerlab-leaf-spine](https://github.com/eversonscherrer/containerlab-leaf-spine#addressing) |
| leaf1 ↔ user1 | 192.168.13.0/24 |
| leaf1 ↔ user2 | 192.168.14.0/24 |
| leaf1 ↔ cache | 192.168.15.0/24 |
| leaf2 ↔ dataserver | 192.168.23.0/24 |

## Files

| File | Purpose |
|---|---|
| `cms-pilot.clab.yml` | Topology: Everson's fabric plus user1, user2, cache and dataserver |
| `configs/leaf1.cli`, `configs/leaf2.cli` | SR Linux configs, with the new pilot ports added at the end |
| `configs/cache.conf` | nginx cache configuration |
| `configs/*` (other) | Router configs from containerlab-leaf-spine, unchanged |
| `clab.sh` | Wrapper that runs containerlab in a container |
| `setup.sh` | Sets the pilot nodes' addresses and installs the users' tools |
| `cutflow.py` | Fixed H→4ℓ validation cutflow |
| `run_pilot.sh` | Runs the experiment and saves the output |
| `results/` | Results of past runs |

## Known issues (already handled)

- **Routes and Docker Desktop DNS.** A route for all of 192.168.0.0/16 also captures Docker Desktop's 192.168.65.x DNS, so the users lose internet access and can't install packages. The pilot nodes route only 192.168.0.0/18.
- **New images on the pilot nodes.** `python:3.12-slim` and `nginx:alpine` have no `ip` tool, so `setup.sh` sets their addresses from a netshoot helper container that joins their network namespace.
- **Run from a local folder, not an iCloud-synced Desktop.** iCloud can time out when moving the folder and can offload the data file.
- Everson's notes on SR Linux versions, MTU and boot time still apply: see [containerlab-leaf-spine](https://github.com/eversonscherrer/containerlab-leaf-spine#known-issues-on-macos-already-handled).

## Next steps

- Run both users at the same time, to check that concurrent requests share one fetch (`proxy_cache_lock`).
- Shape the spine links with `tc` and add sFlow, so contention is controlled and visible.
- More users, priorities, link failures and degradation; then compare static routing, a rule-based scheduler and an agent.

## Credits

- Leaf-spine fabric, router configs and `clab.sh`: Everson Borges, [containerlab-leaf-spine](https://github.com/eversonscherrer/containerlab-leaf-spine).
- Data: CMS Open Data samples from Phil Harris, [h4l_agent_test](https://github.com/violatingcp/h4l_agent_test).
