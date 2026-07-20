# Splendor Card Vision Spike

이 스파이크의 목표와 성공 기준은 [docs/12-splendor-card-vision-spike.md](../../docs/12-splendor-card-vision-spike.md) 를 참고하세요.

## 빠른 시작

```bash
cd spikes/splendor_card_vision
uv sync --all-extras
uv run scv --help
```

주요 명령:

- `uv run scv assets:probe` — `private-assets/` 의 참고 이미지 유무와 크기를 리포트합니다.
- `uv run scv assets:preview` — 참고 이미지를 별도 창에 띄워 육안 확인합니다. (matplotlib 필요)
- `uv run pytest` — 스파이크 자체 테스트.
- `uv run jupyter lab notebooks/` — 실험 노트북.

## 폴더 구조

```
spikes/splendor_card_vision/
  pyproject.toml
  README.md
  REPORT.md              # M0.5 게이트 판정용 결과 리포트 (스파이크 종료 시 갱신)
  src/splendor_card_vision/
    __init__.py
    cli.py               # typer 기반 CLI
    common/              # 데이터 로딩, 지표
    approach_a/          # ID 매칭 + 룩업
    approach_b/          # 필드별 직접 인식
  tests/
  notebooks/             # 실험 노트북
  data/                  # 원본/라벨/스플릿 (원본은 git 제외)
  experiments/           # 학습 결과 (git 제외)
```

## 데이터 위치

원본 이미지는 `../../private-assets/` 에 두고 여기서 상대경로로 참조합니다.
`.gitignore` 에 의해 이미지 자체는 커밋되지 않습니다.

- `private-assets/1, 2, 3 단계 카드의 앞면과 뒷면 구성.jpeg`
- `private-assets/토큰과 귀족.jpeg`

## 앱과의 관계

이 스파이크는 Flutter 앱과 완전 독립적입니다. 스파이크에서 검증된 접근이
채택되면 결과 (모델 가중치 + 인퍼런스 코드) 를 `games/splendor/perception/`
으로 이관합니다. 이관 체크리스트는 REPORT.md 에 기록합니다.
