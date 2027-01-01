# 70 stages across four difficulties

Tested game source de39290b with the fixture driver in last-band/measure-campaign.gd. The harness starts fresh on every stage. Nine fixtures per stage per difficulty (three parties, three seeds per party), with a bounded training budget and no earned relics or campaign gains. No stalled fights out of 2,520. The table groups bosses separately from ordinary missions. This tests encounter flow rather than forecasting how often a human player will win.

| Encounter | Sample wins | Rounds P50 / P90 |
|---|---:|---:|
| All | 1574/2520 (62%) | 6 / 10 |
| easy | 543/630 (86%) | 5 / 9 |
| normal | 437/630 (69%) | 6 / 10 |
| hard | 331/630 (53%) | 6 / 10 |
| despair | 263/630 (42%) | 6 / 10 |
| war_troll | 23/36 (64%) | 5 / 8 |
| saruman | 34/36 (94%) | 5 / 8 |
| witchking_fellbeast | 22/45 (49%) | 6 / 9 |
| mouth_of_sauron | 12/36 (33%) | 6 / 8 |
| goblin_king | 37/45 (82%) | 4 / 7 |
| azog | 32/45 (71%) | 4 / 6 |
| smaug | 12/45 (27%) | 6 / 8 |
| sauron | 8/45 (18%) | 7 / 10 |
| glaurung | 18/45 (40%) | 5 / 7 |
| carcharoth | 37/45 (82%) | 4 / 6 |
| ungoliant | 19/54 (35%) | 5 / 7 |
| gothmog_balrog | 6/45 (13%) | 6 / 8 |
| ancalagon | 21/45 (47%) | 4 / 6 |
| morgoth | 19/54 (35%) | 7 / 10 |
| cave_troll | 7/9 (78%) | 5 / 7 |
| defense (no boss) | 120/190 (63%) | 10 / 17 |
| commander (no boss) | 172/207 (83%) | 4 / 7 |
| hold (no boss) | 185/242 (76%) | 3 / 8 |
| breakthrough (no boss) | 109/179 (61%) | 7 / 10 |
| survive (no boss) | 157/186 (84%) | 7 / 7 |
| scouting (no boss) | 122/177 (69%) | 5 / 9 |
| rescue (no boss) | 127/215 (59%) | 6 / 10 |
| escort (no boss) | 102/208 (49%) | 7 / 10 |
| purge (no boss) | 105/129 (81%) | 4 / 8 |
| annihilation (no boss) | 68/157 (43%) | 7 / 12 |

## 후반 보스는 두 조건을 함께 볼 것

| 보통 난이도 | 새 편성으로 해당 전투만 시작 | 누적 원정에서 처음 만났을 때 | 재도전 포함 |
|---|---:|---:|---:|
| 35전 스마우그 | 2/9 | 20/24 | 24/31 |
| 40전 사우론 | 0/9 | 18/23 | 22/37 |
| 60전 고스모그 | 2/9 | 19/19 | 19/19 |

첫 열은 이번 배포본의 독립 전투입니다. 뒤 두 열은 [구조·길잡이 적용 당시](roads.md) 30개 원정 중 해당 전투에 도달한 경우만 셌습니다. 나중에 적용한 돌파와 귀환 대상 선택은 포함되지 않습니다. 중도 탈락한 원정은 뒤쪽 전투에 참여하지 못하므로 세 열을 같은 조건으로 간주할 수 없습니다.

40전의 경우 독립 전투에서는 한 번도 이기지 못했지만 누적 원정에서는 처음 도달한 23개 부대 중 18개가 바로 이겼습니다. 39전을 끝냈을 때 출전 인원의 절반 미만이 서 있던 부대는 40전 첫 도전에서 7회 중 4회, 절반 이상이 서 있던 부대는 16회 중 14회 이겼습니다. 이때 임시 지원군은 잔존 인원에 넣지 않습니다. 표본이 작고 전력과 보상 선택도 다르므로 한쪽이 더 강한 이유를 이 수치만으로 단정할 수 없습니다.

다음 검사는 39전 직전의 동일한 저장 파일에서 출발해 퇴각과 후송, 치유, 충원 여부를 기록해 비교합니다. 40전의 난이도를 조정할 때는 독립 전투만으로 판단하지 마세요.

### 독립 전투 재현

Godot 4.6.2에서 별도 사용자 디렉터리를 지정하고 `last-band/game` 위치에서 실행합니다.

```sh
godot --headless --script ../measure-campaign.gd -- sample.tsv 9 70 all 1
node ../report-campaign.cjs sample.tsv
```
