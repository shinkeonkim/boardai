# BoardAI

보드게임을 같이 해주는 AI. Vision / AI 기반 / 멀티 플레이어 / 다양한 게임 지원. 첫 게임은 스플랜더.

- 원본 비전 문서: [`기획안.md`](./기획안.md)
- 프로젝트 문서: [`docs/`](./docs/README.md) — 요구사항 · 아키텍처 · 게임 프레임워크 · 로드맵.

## 빠른 시작

전제: Flutter 3.44.x (Dart 3.12.x), macOS 또는 Linux, 스파이크 개발 시 [uv](https://docs.astral.sh/uv/).

```bash
./scripts/bootstrap.sh
```

이 스크립트가 melos 설치, 모든 패키지 pub get, analyze, test, 스파이크 세팅까지 수행합니다.

## 저장소 지도

```
apps/mobile/                  # 최종 사용자용 Flutter 앱
packages/                     # 코어 패키지 (contracts, orchestrator, ai, perception, protocol, persistence, tools)
games/splendor/               # 스플랜더 게임 패키지 (3계층: contract/decision/interaction/perception)
games/splendor/example/       # 스플랜더 데모 하네스 (Perception/Decision/Interaction 3모드)
spikes/splendor_card_vision/  # 카드 정보 인식 검증 서브프로젝트 (Python + uv)
services/                     # (예정) FastAPI 기반 선택적 AI/Session 서버
private-assets/               # 저작권/개인 소유 자산 (git 추적 제외)
docs/                         # 프로젝트 문서
scripts/                      # 개발 스크립트
```

계층/약결합 원칙과 게임별 3계층 격리는 [docs/03-system-architecture.md](./docs/03-system-architecture.md#10-게임별-3계층-격리-d5), [docs/08-game-framework.md](./docs/08-game-framework.md) 참고.

## 자주 쓰는 명령

```bash
melos bootstrap                    # 모든 패키지 pub get + workspace 링크
melos run analyze                  # 전체 dart analyze
melos run format                   # 전체 dart format 검사
melos run test                     # 전체 테스트 (dart + flutter)
melos run demo:splendor            # 스플랜더 데모 하네스 실행

# 앱 실행 (macOS 에서 Chrome 으로 즉시 확인 가능)
cd apps/mobile
flutter run -d chrome              # 브라우저에서 실행 (in-memory 세션)
flutter build web --release        # build/web/ 에 정적 산출물 생성

# 카드/토큰/귀족 인식 실험 (Python)
cd spikes/splendor_card_vision
uv run scv assets probe            # 참고 이미지 유무 확인
uv run scv perceive summary        # 감지된 컴포넌트 (card/noble/token) 개수 요약
uv run scv perceive annotate       # experiments/annotations/ 에 오버레이 이미지 저장
uv run pytest -q                   # 스파이크 테스트
```

## 앱 실행 안내

**Chrome (즉시 실행 가능)**:
```bash
cd apps/mobile
flutter run -d chrome
```

**macOS 데스크톱**: Xcode 정식 설치 필요 (`sudo xcode-select --install` 후 App Store 에서 Xcode 설치)
```bash
flutter build macos --release
open build/macos/Build/Products/Release/boardai_mobile.app
```

**Android**: Android Studio 및 SDK 설치 후
```bash
flutter build apk --release
```

**iOS**: Xcode + CocoaPods 설치 후 실기기 연결
```bash
flutter build ios --release
```

## 지금 어디까지 왔나

- **M0 문서화 완료** — 요구사항, 아키텍처, 게임 프레임워크, 스플랜더 MVP, 스파이크, 서버 스펙 문서화.
- **M1.1 저장소 부트스트랩 완료** — Melos 모노레포, 10개 Flutter/Dart 패키지, 스플랜더 데모 하네스 실행 가능.
- **M1.2 GamePlugin + 매니페스트 로딩 완료** — `GameRegistry` + `SplendorPlugin`, 앱 홈에서 등록 게임 목록/인원 범위 표시.
- **M1.3 스플랜더 Rules 완전 구현 완료** — 4가지 액션 + 노블 자동 획득 + 토큰 상한 + 라운드 종료. 100 게임 자가 대전에서 illegal 0.
- **M1.4 휴리스틱 AI 완료** — 8차원 평가함수 + 성격별 가중치 (aggressive/balanced/economic). 랜덤 대비 승률 우세.
- **M1.5 MCTS AI 완료** — UCT + rollout (그리디+ε), 난이도/성격별 iteration 튜닝. 휴리스틱 대비 승률 이상.
- **M1.7 SQLite 지속성 완료** — drift 기반 `DriftSessionStore` (Sessions/SessionEvents/SessionSnapshots + FK cascade + PRAGMA).
- **M1.6 앱 세션 세팅/InGame/GuidanceCard 완료** — 홈에서 진행 중 세션 표시, Setup 에서 자리별 사람/AI/성격/난이도 선택, InGame 에서 human 은 legal move 목록, AI 는 자동 실행 후 GuidanceCard, 매 move 마다 DriftSessionStore 에 스냅샷 저장.
- **M0.5 카드 비전 스파이크** — 부트스트랩 완료, 참고 이미지 로딩 가능. 실제 인식 접근 A/B 구현은 다음 단계.

**주의**: `games/splendor/lib/src/contract/splendor_catalog.dart` 의 카드 90장은 저작권상 실제 게임 카드가 아닌 규칙 검증용 합성 데이터입니다. 정확한 카드 스캔이 확보되면 이 파일만 교체하면 됩니다.

다음 단계는 [docs/11-roadmap.md](./docs/11-roadmap.md) 참고.

## 라이선스

미결정. [docs/10-development.md](./docs/10-development.md#12-라이선스와-서명) 참고.
