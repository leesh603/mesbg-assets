# Normal expeditions with a continuing roster

Thirty seeded runs with measure-road.gd before (ea2ec379) and after (88a7549c) field rescue and guides, prior to the breakthrough change. No test gold, XP or fighters. The driver buys from the market, fields a recommended company, takes a consistent preference order for loot and sticks to the first available road. An early rescue changes later choices. The seed sets are identical but individual battles are not paired. These are automated stress tests, not player win rates.

| Encounter | Before wins | Rounds P50 / P90 | After wins | Rounds P50 / P90 |
|---|---:|---:|---:|---:|
| All | 1702/2147 (79%) | 5 / 10 | 1854/2244 (83%) | 5 / 10 |
| Stages 1–5 | 155/160 (97%) | 4 / 7 | 154/159 (97%) | 4 / 7 |
| Stages 6–10 | 161/178 (90%) | 4 / 7 | 150/150 (100%) | 4 / 7 |
| Stages 11–15 | 157/169 (93%) | 5 / 9 | 155/161 (96%) | 4 / 7 |
| Stages 16–20 | 155/167 (93%) | 5 / 9 | 158/171 (92%) | 4 / 7 |
| Stages 21–25 | 158/268 (59%) | 7 / 13 | 193/315 (61%) | 7 / 12 |
| Stages 26–30 | 134/199 (67%) | 6 / 14 | 146/226 (65%) | 6 / 13 |
| Stages 31–35 | 123/139 (88%) | 6 / 12 | 142/169 (84%) | 6 / 13 |
| Stages 36–40 | 146/242 (60%) | 6 / 12 | 140/189 (74%) | 6 / 11 |
| Stages 41–45 | 103/159 (65%) | 6 / 13 | 111/129 (86%) | 5 / 9 |
| Stages 46–50 | 84/108 (78%) | 5 / 10 | 114/151 (75%) | 6 / 11 |
| Stages 51–55 | 80/80 (100%) | 5 / 8 | 102/117 (87%) | 5 / 9 |
| Stages 56–60 | 79/88 (90%) | 5 / 10 | 99/114 (87%) | 5 / 10 |
| Stages 61–65 | 77/80 (96%) | 5 / 8 | 95/96 (99%) | 5 / 9 |
| Stages 66–70 | 90/110 (82%) | 4 / 8 | 95/97 (98%) | 4 / 8 |
| Rematch after a loss | 55/351 (16%) | 5 / 11 | 58/302 (19%) | 5 / 11 |
| Fielding under half enemy points | 67/301 (22%) | 4 / 10 | 45/220 (20%) | 4 / 9 |

Before cleared 20 in 29/30 (97%), 40 in 21/30 (70%), 70 in 15/30 (50%).

Before reached stage 70 completion in 15/30 (50%) of runs. 131 calls for aid. 16 emergency musters.

After cleared 20 in 30/30 (100%), 40 in 22/30 (73%), 70 in 19/30 (63%).

1018 field rescues in 2244 battles. 375 victories left fewer than half standing.

After reached stage 70 completion in 19/30 (63%) of runs. 166 calls for aid. 2 emergency musters.

## 구조와 길잡이 적용 후 결전별 첫 도전

같은 원정이 한 막을 여러 번 되풀이해도 첫 도전은 한 번만 셉니다. 직전 전투의 잔존 인원은 전장에 남은 아군 중 임시 지원군을 뺀 수입니다. 전사자를 구조했어도 그 전투가 끝날 때 부상으로 후송 중이면 포함하지 않습니다. 결전까지 도달하지 못한 부대는 분모에서 제외했습니다.

| 결전 | 첫 도전 | 직전 전투 잔존 절반 미만 | 절반 이상 | 재도전 포함 |
|---:|---:|---:|---:|---:|
| 5 | 29/30 (97%) | 0/1 (0%) | 29/29 (100%) | 30/33 (91%) |
| 10 | 30/30 (100%) | 3/3 (100%) | 27/27 (100%) | 30/30 (100%) |
| 15 | 30/30 (100%) | 1/1 (100%) | 29/29 (100%) | 30/30 (100%) |
| 20 | 27/30 (90%) | — | 27/30 (90%) | 30/37 (81%) |
| 25 | 24/28 (86%) | 5/8 (63%) | 19/20 (95%) | 27/38 (71%) |
| 30 | 24/24 (100%) | 7/7 (100%) | 17/17 (100%) | 24/24 (100%) |
| 35 | 20/24 (83%) | 1/2 (50%) | 19/22 (86%) | 24/31 (77%) |
| 40 | 18/23 (78%) | 4/7 (57%) | 14/16 (88%) | 22/37 (59%) |
| 45 | 22/22 (100%) | 4/4 (100%) | 18/18 (100%) | 22/22 (100%) |
| 50 | 20/20 (100%) | 6/6 (100%) | 14/14 (100%) | 20/20 (100%) |
| 55 | 20/20 (100%) | 4/4 (100%) | 16/16 (100%) | 20/20 (100%) |
| 60 | 19/19 (100%) | 6/6 (100%) | 13/13 (100%) | 19/19 (100%) |
| 65 | 19/19 (100%) | 4/4 (100%) | 15/15 (100%) | 19/19 (100%) |
| 70 | 19/19 (100%) | 6/6 (100%) | 13/13 (100%) | 19/19 (100%) |

`88a7549c`의 `last-band/game` 디렉터리에서 아래 첫 줄을 실행합니다. 두 번째 줄은 이번 보고서 도구가 있는 브랜치의 같은 디렉터리에서 실행합니다. 두 작업이 같은 출력 파일을 쓰도록 경로를 지정하세요.

```sh
godot --headless --script ../measure-road.gd -- /tmp/roads.tsv 30 70
node ../report-campaign.cjs /tmp/roads.tsv
```
