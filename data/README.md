# Data

`ZZTo4L.root` (572.5 MiB, 3,333,903 events, tree `h4lTree`) comes from the CMS Open Data samples used in Phil Harris's [h4l_agent_test](https://github.com/violatingcp/h4l_agent_test) tutorial. It is not stored in this repo.

```bash
curl -L -o data.tgz "https://www.dropbox.com/scl/fi/tj2j72ub3smel2wg8arei/data.tgz?rlkey=rx0ol2uvz36dhegqcgyi4cvzc&dl=1"
tar xzf data.tgz          # creates data/ with 12 .root files
```

Copy `ZZTo4L.root` into this folder:

```bash
cp data/ZZTo4L.root <this-repo>/data/
```
