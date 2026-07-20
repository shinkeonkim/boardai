# 08. 게임 확장 프레임워크

```yaml
상태: Draft
버전: 0.1
최종 수정: 2026-07-20
```

이 문서는 신규 보드게임을 BoardAI 에 추가하기 위한 **플러그인 인터페이스** 를 정의한다. 첫 게임인 스플랜더의 구체 구현은 [09](./09-splendor-mvp.md) 에서 다룬다.

---

## 1. 목표

- 신규 게임 추가 시 코어 코드(앱/오케스트레이터/비전 파이프라인 등) 를 변경하지 않아도 되도록 한다. (FR-040)
- 규칙 로직은 순수 함수로 격리되어 무한 테스트 가능하게 한다. (FR-041)
- 게임별 리소스(카드 이미지, 룰 문서, 모델 가중치) 배포/버전 관리 방법을 표준화한다.

## 2. 게임 하나 = 3계층 서브프로젝트 (D5)

각 게임은 **자기 자신만의 Perception / Decision / Interaction 3계층** 을 하나의 서브프로젝트(=Flutter/Dart 패키지) 로 갖는다. 이 세 계층은 독립적으로 개발·테스트·실행이 가능해야 한다.

### 2.1 3계층 매핑

| 계층 (System) | 게임별 제공 산출물 | 이 문서 산출물 # |
|---|---|---|
| **Perception** | Vision Adapter (Recognizer, Composer, 자산) | G2 |
| **Decision** | Rules Module + AI Adapter | G1, G3 |
| **Interaction** | UI Adapter (게임별 위젯, 안내 렌더러) | G4 |
| (메타) | Manifest, contract 타입, 데모 하네스 | G5, G6, G7 |

### 2.2 산출물 상세

| # | 산출물 | 위치 | 설명 |
|---|---|---|---|
| G1 | **Rules Module** | `games/<id>/lib/decision/rules/` | 상태 · 이동 · 검증 · 종료 조건, 순수 함수 |
| G2 | **Vision Adapter** | `games/<id>/lib/perception/` | Recognizer + Composer + 자산 참조 |
| G3 | **AI Adapter** | `games/<id>/lib/decision/ai/` | 평가, 성격 정의, (선택) 학습 모델 |
| G4 | **UI Adapter** | `games/<id>/lib/interaction/` | 게임 전용 위젯 (BoardView, GuidanceCard, RulesReference) |
| G5 | **Manifest** | `games/<id>/manifest.json` | 메타데이터, 버전, 최소 앱 버전, 리소스 목록 |
| G6 | **Contract Types** | `games/<id>/lib/contract/` | 이 게임의 `GameState`/`Move` 정의 |
| G7 | **Demo Harness** | `games/<id>/example/` | 코어 앱 없이 3계층을 실기기에서 검증 (FR-072) |
| G8 | **Tests** | `games/<id>/test/` | 3계층 각각의 단위/통합 테스트 |

## 3. 인터페이스 정의 (언어 무관)

아래는 언어 무관한 형태로 표현한다. 실제 언어 정의는 앱 스택 확정 후 (AD-001) 에 확정.

### 3.1 Rules Module

```
type GameState  // 게임별 정의, JSON 직렬화 가능
type Move       // 게임별 정의
type Seat       // 자리 식별자

interface Rules<S extends GameState, M extends Move> {
  // 초기 상태 생성
  initial(config: SessionConfig): S

  // 현재 상태에서 seat 가 할 수 있는 모든 유효 move
  legalMoves(state: S, seat: Seat): M[]

  // move 를 적용해 새 상태 반환. move 유효성은 사전에 검증되어 있음.
  apply(state: S, move: M): S

  // 종료 여부와 승자
  isTerminal(state: S): { done: boolean, winners?: Seat[], scores?: Record<Seat, number> }

  // 사람의 관측 상태 vs 이전 확정 상태 → 후보 move 로 해석
  diffToMove(prev: S, observed: S, seat: Seat): M | null

  // 사람이 보게 될 문자열/시각화용 요약
  summarizeMove(move: M): MoveSummary
}
```

### 3.2 Vision Adapter

```
interface VisionAdapter<S> {
  detectionClasses(): DetectionClass[]  // Detect 단계가 사용하는 클래스
  recognizer: Recognizer                // bbox → label
  composer: (observations: Observation[]) => Partial<S>  // 관측 → 상태 델타
  assets: AssetManifest                 // 카드 임베딩, 아이콘 등
}
```

### 3.3 AI Adapter

```
interface AIAdapter<S, M> {
  personalities: Personality[]          // 예: aggressive / balanced / economic
  difficulties: Difficulty[]            // easy / medium / hard
  createPlayer(config): AIPlayer<S, M>  // [05] 참고
}
```

### 3.4 UI Adapter

```
interface UIAdapter<S, M> {
  BoardView(state: S): Widget
  GuidanceCard(move: M, state: S): Widget
  SetupPanel(): Widget                  // 게임 고유 세팅 (예: 확장팩 선택)
  RulesReference(): Widget              // 규칙 요약 화면
}
```

### 3.5 Manifest

```json
{
  "id": "splendor",
  "name": { "ko": "스플랜더", "en": "Splendor" },
  "version": "0.1.0",
  "minAppVersion": "0.1.0",
  "playerRange": { "min": 2, "max": 4 },
  "assets": [
    { "path": "vision/cards.tflite", "sha256": "..." },
    { "path": "vision/embeddings.bin", "sha256": "..." }
  ],
  "rulesDoc": "docs/rules-ko.md",
  "licenses": [
    { "type": "code", "spdx": "MIT" },
    { "type": "assets", "note": "실물 세트 소유자만 사용" }
  ]
}
```

## 4. 파일 구조 (Flutter/Dart 확정 기준)

각 게임은 표준 Dart 패키지 구조를 따르며, 상단에 3계층 구분 폴더를 둔다.

```
games/
  splendor/
    pubspec.yaml           # 자체 pub 패키지
    manifest.json          # 게임 메타데이터 (G5)
    lib/
      splendor.dart        # public entrypoint (export만)
      contract/            # GameState, Move 타입 (G6)
        state.dart
        move.dart
      decision/            # Rules + AI (G1, G3)
        rules/
          legal_moves.dart
          apply.dart
          terminal.dart
        ai/
          heuristic.dart
          mcts.dart
          personalities/
            aggressive.yaml
            balanced.yaml
            economic.yaml
      perception/          # Vision Adapter (G2)
        classes.dart
        recognizer.dart
        composer.dart
        assets/
          embeddings.bin
          model.tflite
      interaction/         # UI Adapter (G4)
        board_view.dart
        guidance_card.dart
        rules_reference.dart
    test/                  # 3계층 각각의 테스트 (G8)
      decision/
        rules_test.dart
        ai_selfplay_test.dart
      perception/
        recognizer_test.dart
        composer_replay_test.dart
      interaction/
        board_view_golden_test.dart
    example/               # Demo Harness (G7)
      lib/main.dart        # 3계층을 셀렉트해 단독 실행
      README.md
    docs/
      rules-ko.md
      rules-en.md
```

**핵심 격리 규약**:

- `lib/splendor.dart` 는 오직 export 만 하며 코어 앱이 등록하는 진입점.
- 게임 서브프로젝트는 `boardai_contracts` (코어 계약 패키지) 에만 의존한다. 다른 게임이나 앱 내부 구현에 절대 의존하지 않는다.
- 게임의 `pubspec.yaml` 은 다른 게임 패키지를 dependency 로 갖지 않는다. (CI 에서 강제)

## 5. 로딩 방식

앱 시작 시:

1. `games/*/manifest.json` 을 스캔.
2. 각 매니페스트의 최소 앱 버전 검사.
3. 자산 무결성 확인 (sha256).
4. Rules/Vision/AI/UI 모듈 등록.

앱은 게임 목록에 등록된 모든 게임을 노출한다.

## 6. 다이나믹 업데이트

MVP 는 앱 빌드 시점에 게임이 포함된다. 이후 다음 옵션을 검토:

- **on-demand download**: 사용자가 새 게임 선택 시 다운로드
- **커뮤니티 마켓플레이스**: 커뮤니티 컨트리뷰션 게임 배포

이 확장은 [OQ-004](./02-requirements.md#part-d-열려있는-질문-open-questions) (커뮤니티 게임 인증) 와 연결됨.

## 7. 테스트 인프라 (게임 무관)

프레임워크는 게임 개발자를 위한 공통 도구를 제공한다.

- **Rules 시뮬레이터 CLI**: `boardai rules test <game>` — 자가 대전으로 illegal move 발생 검사
- **Vision 회귀 테스트 러너**: 프레임 시퀀스 + 기대 이벤트 시퀀스 대조
- **AI 벤치**: 성격/난이도 조합의 자가 대전 통계 산출

## 7.1 데모 하네스 (Demo Harness) — 게임별 단독 실행 (G7)

각 게임 서브프로젝트는 코어 앱과 무관하게 실행 가능한 데모 하네스를 `example/` 에 둔다. 하네스는 다음 세 모드를 지원한다.

### 모드 1: Perception-Only

- 실기기에서 카메라를 켜고 이 게임의 Perception 파이프라인만 돌린다.
- 화면에는 실시간 프레임 + 인식 결과(bbox, 라벨, confidence) 를 오버레이한다.
- 저장/불러오기로 리플레이 프레임에 대해 회귀 확인 가능.
- **용도**: [12. 카드 비전 스파이크](./12-splendor-card-vision-spike.md) 의 실행 셸.

### 모드 2: Decision-Only

- 카메라 없이 미리 준비한 상태 시나리오(JSON) 를 로드.
- 각 성격/난이도 조합의 AI 응답과 근거(explainability) 를 표시.
- 자가 대전 배치 실행.
- **용도**: AI 회귀 테스트, 전략 튜닝.

### 모드 3: Interaction-Only

- Storybook 스타일. GuidanceCard, BoardView 등 위젯을 다양한 상태로 미리보기.
- 화면 캡처를 통한 시각 회귀 테스트.
- **용도**: UX 리뷰, 디자이너 협업.

**하네스 실행**:

```bash
cd games/splendor/example
flutter run                          # 기본: 3모드 선택 화면
flutter run --dart-define=MODE=perception
```

## 8. 코딩 규약

- **Rules 는 순수 함수로만.** I/O, 랜덤(외부 seed 만 허용), 시간 접근 금지.
- **Vision Adapter 는 게임 로직에 의존 금지.** Composer 는 관측 → GameState Delta 만 만들고, 유효성 판단은 Rules 담당.
- **UI Adapter 는 상태를 수정하지 않음.** 상호작용은 이벤트로 Orchestrator 에 전달.

## 9. 신규 게임 추가 체크리스트

1. `games/<id>/` 폴더 생성
2. Rules 모듈 작성 + 테스트 커버리지 90% 이상
3. 자가 대전 10,000회 illegal 0 확인
4. Vision Adapter 구현 (실물 촬영 데이터셋 첨부, 학습 스크립트 포함)
5. AI Adapter: 최소 초/중 난이도 + 3종 성격
6. UI Adapter: 최소 BoardView, GuidanceCard
7. Manifest 작성, 자산 sha256 등록
8. 규칙 문서 (한/영)
9. PR 생성. [10. 개발 워크플로우](./10-development.md) 리뷰 절차 통과

## 10. 열려있는 결정

| ID | 결정할 것 |
|---|---|
| FD-001 | Rules 정의를 코드로만 할지, 선언적 DSL(예: YAML) 로도 허용할지 |
| FD-002 | UI Adapter 를 앱 스택 하나에만 종속시킬지, 여러 스택 지원할지 (성능/유지비 트레이드오프) |
| FD-003 | 게임 자산의 배포 채널 (앱 번들 vs OTA vs 마켓플레이스) |
| FD-004 | 커뮤니티 게임의 인증/서명 정책 |

---

**이전** ← [07. 다중 디바이스](./07-multi-device.md) · **다음** → [09. 스플랜더 MVP](./09-splendor-mvp.md)
