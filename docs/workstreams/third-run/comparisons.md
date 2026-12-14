# November comparisons · archived 14 December

These are past experiments, with the corresponding commits reachable from main. They do not set the design process. Use a separate copy to reproduce an old result.

## Pricing an effect

The proposed [power check](https://github.com/SwitchOCE/Bramble/commit/7a3dac466936eb466813704c76de86053b153482) measures what a plain unit would need to gain to match its twin with an effect. Scale Attack and Health together. Repeat with a plausible formation, equipment and slot bonuses. State how often the effect can fire. A big gap between the plain and supported unit suggests an interaction worth playing. A single multiplier can hide that gap. This remains a diagnostic for a specific question. It does not select good designs automatically.

## The referee

The results and [run notes](run-notes.md) are here. The original [machine-specific scripts](https://github.com/SwitchOCE/Bramble/tree/ff6862a8fc1ddc458e7cc1c8b91da0830b2db466/tools/league) replace bot directories during a match. Keep them with their original isolated checkouts. The stopped league stays stopped.


## Different engines used in the comparisons

Each reference set belongs to exactly one historical rules hash. Use the whole commit, including its Rust implementation, vectors and build file. The current game uses a later set. Mixing these files would give a misleading parity result.

| Run | Commit | Rules hash prefix | What changed |
|---|---|---|---|
| Baseline | `276f53b72c9e63b8eb4989336afdcf236e4f688d` | `726a0b61` | Poolless engine with fight logs |
| Arm B | `e023b54b72fda729e7bf4ff57cbde2c1fd661aa1` | `8cedef7e` | First balance pass including one-neighbour Cleave |
| Arm C | `26801e735c09907ab6baf19cc2d73a19e25f9554` | `795c5077` | Badger changes, including Grudge, Gate Warden and Fury, plus refights |
