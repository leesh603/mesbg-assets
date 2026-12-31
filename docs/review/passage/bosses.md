# One round to counterattack

Fixed parties, each starting with a fixed training budget, with no earned chapter gains or signets. These are repeatable encounters rather than a forecast of human wins. Compare e27c6b77 with f1c26b4a. P50 and P90 are round counts at the 50th and 90th percentiles. The boss breakdown combines difficulties, including extra encounters in Despair.

Run Godot 4.6.2 from last-band/game in a separate user directory with the same measure-campaign.gd driver from f1c26b4a for each revision.

```
godot --headless --script ../measure-campaign.gd -- sample.tsv 12 70 all 1 bosses
node ../report-campaign.cjs before.tsv after.tsv
```

| Encounter | Before wins | Rounds P50 / P90 | After wins | Rounds P50 / P90 |
|---|---:|---:|---:|---:|
| All | 310/840 (37%) | 6 / 9 | 389/840 (46%) | 5 / 8 |
| easy | 90/168 (54%) | 6 / 10 | 107/168 (64%) | 5 / 9 |
| normal | 78/168 (46%) | 6 / 9 | 97/168 (58%) | 5 / 8 |
| hard | 52/168 (31%) | 6 / 8 | 72/168 (43%) | 5 / 7 |
| despair | 90/336 (27%) | 6 / 9 | 113/336 (34%) | 6 / 8 |
| war_troll | 22/48 (46%) | 6 / 9 | 29/48 (60%) | 5 / 8 |
| saruman | 40/48 (83%) | 5 / 10 | 43/48 (90%) | 5 / 8 |
| witchking_fellbeast | 25/60 (42%) | 6 / 9 | 30/60 (50%) | 5 / 9 |
| mouth_of_sauron | 14/48 (29%) | 6 / 8 | 16/48 (33%) | 6 / 8 |
| goblin_king | 46/60 (77%) | 5 / 7 | 49/60 (82%) | 4 / 7 |
| azog | 31/60 (52%) | 5 / 7 | 38/60 (63%) | 5 / 7 |
| smaug | 10/60 (17%) | 6 / 8 | 15/60 (25%) | 6 / 8 |
| sauron | 3/60 (5%) | 7 / 11 | 9/60 (15%) | 7 / 9 |
| glaurung | 22/60 (37%) | 5 / 7 | 24/60 (40%) | 5 / 7 |
| carcharoth | 40/60 (67%) | 5 / 7 | 43/60 (72%) | 4 / 6 |
| ungoliant | 14/72 (19%) | 6 / 8 | 24/72 (33%) | 5 / 7 |
| gothmog_balrog | 7/60 (12%) | 7 / 9 | 8/60 (13%) | 6 / 8 |
| ancalagon | 13/60 (22%) | 5 / 7 | 26/60 (43%) | 4 / 7 |
| morgoth | 16/72 (22%) | 7 / 11 | 27/72 (38%) | 7 / 9 |
| cave_troll | 7/12 (58%) | 5 / 7 | 8/12 (67%) | 5 / 7 |

Of 840 matched encounters, 98 became wins and 19 became losses.
