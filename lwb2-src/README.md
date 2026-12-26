# Last War Band 2 (Godot 4.6.2, 웹)

- 플레이: `/lwb2/` (GitHub Pages). 기존 게임(`/index.html`)과 파일을 공유하지 않는다.
- `game/` Godot 프로젝트. `scripts/figure.gd` 공용 뼈대, `scripts/moves.gd` 동작, `scripts/battle.gd` 전투, `scripts/main.gd` 화면.
- `tools/figs.py`, `tools/props.py` 캐릭터와 지형을 코드로 조형해 `game/data/*.bin`으로 저장. `tools/body.py` 몸 비율, `tools/sculpt.py` 조형 도구 (numpy, scikit-image, meshoptimizer 필요).
- 웹 빌드: Godot 4.6.2 + `web_nothreads_release` 템플릿, `godot --headless --export-release Web <출력>/index.html`. 결과를 `/lwb2/`에 복사.
- `tools/*.sh`, `tools/web.py`, `tools/sculpt.py`의 절대 경로는 작업 환경에 맞게 바꾼다.

## 캐릭터 기준
- 사람·엘프는 7등신(`tools/body.py`의 `hk`, `hip`). 드워프, 오크, 트롤은 같은 뼈대에서 비율 값만 다르다.
- 그림체: 어둡고 낡은 금속과 찢어진 천, 차가운 주광 + 오른쪽 뒤 주황 역광(`game/shaders/toon.gdshader`).
- 캐릭터는 전부 오리지널 디자인.
- 카메라는 모두 같은 각도(전투 28도, 결투와 살펴보기는 13~15도, 직교)를 쓴다. 그림을 방향별로 따로 그리지 않는다.
- 발은 받침 위 좌표로 고정하고 다리는 거기서 역산한다(IK).
