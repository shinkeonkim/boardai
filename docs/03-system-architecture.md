# 03. 시스템 아키텍처

```yaml
상태: Draft
버전: 0.1
최종 수정: 2026-07-20
```

이 문서는 BoardAI 전체 시스템의 컴포넌트, 데이터 흐름, 배포 토폴로지를 정의한다. 세부 구현은 [04](./04-computer-vision.md), [05](./05-ai-player.md), [06](./06-mobile-app.md), [07](./07-multi-device.md) 에서 다룬다.

---

## 1. 개괄 (High-Level)

BoardAI 는 다음 세 축의 시스템이다. 이 셋을 **BoardAI 의 3계층(Three Layers)** 이라고 부른다.

- **Perception** — 카메라 → 인식 → 게임 상태
- **Decision** — 게임 상태 → 규칙 → AI 행동
- **Interaction** — 앱 → 사람에게 안내 → 사람의 확인

세 계층은 **게임마다 공통 골격을 공유하면서도 게임별로 개성이 크게 다르다.** 따라서 시스템은 다음 두 축을 함께 만족해야 한다.

1. **수평적 (계층 축)** — Perception ↔ Decision ↔ Interaction 은 서로 인터페이스로만 소통 (§9 원칙 참고).
2. **수직적 (게임 축)** — 각 게임은 자기 자신만의 Perception/Decision/Interaction 3계층 구현을 서브프로젝트로 갖는다. 각 게임의 3계층은 다른 게임과 완전히 격리되어 개발·테스트·실행이 가능해야 한다. (D5)

```
┌────────────────────────────────────────────────────────────────────┐
│                          Physical Table                            │
│              (실물 카드 · 토큰 · 보드 · 플레이어의 손)             │
└──────────────────────┬─────────────────────────────────────────────┘
                       │  (물리적 이벤트)
                       ▼
       ┌───────────────────────────────┐
       │        Camera Device          │
       │  (스마트폰 카메라, 상단 거치) │
       └──────────────┬────────────────┘
                      │  (프레임 스트림)
                      ▼
       ┌─────────────────────────────────────┐
       │      Perception Pipeline (04)       │
       │  detect → recognize → track → state │
       └──────────────┬──────────────────────┘
                      │  (GameState)
                      ▼
       ┌─────────────────────────────────────┐
       │      Game Rules Engine (08)         │
       │  legal-moves, apply-move, is-end?   │
       └──────────────┬──────────────────────┘
                      │  (GameState + LegalMoves)
                      ▼
   ┌──────────┴──────────┐    ┌──────────────────────────┐
   │   AI Player (05)    │    │       Mobile App (06)    │
   │  Strategy · Persona │◄──►│   UI · Guidance · Input  │
   └─────────────────────┘    └──────────────────────────┘
                                        │
                                        ▼
                                    사용자
```

## 2. 논리적 컴포넌트 (Logical Components)

| # | 컴포넌트 | 책임 | 상세 문서 |
|---|---|---|---|
| C1 | **Camera Ingest** | 프레임 캡처, 노출/포커스 안정화, 프리프로세싱 | [04](./04-computer-vision.md) |
| C2 | **Perception Pipeline** | 객체 탐지 · 분류 · 추적 · 상태 합성 | [04](./04-computer-vision.md) |
| C3 | **Game State Store** | 정규화된 `GameState` 의 단일 원본, 이벤트 저널 | 본 문서 §5 |
| C4 | **Rules Engine** | legal moves, apply move, terminal 판정 | [08](./08-game-framework.md) |
| C5 | **AI Player** | 상태 → 행동 선택. 성격/난이도 파라미터. | [05](./05-ai-player.md) |
| C6 | **Session Orchestrator** | 턴 순서, 인식 확인, AI 호출, 사용자 안내 발화 | 본 문서 §4 |
| C7 | **Mobile App UI** | 렌더링, 사용자 입력, 안내 표시 | [06](./06-mobile-app.md) |
| C8 | **Device Bridge** | 카메라 폰 ↔ 앱 폰 통신, 페어링, 재연결 | [07](./07-multi-device.md) |
| C9 | **Model Registry** | 게임별 비전/AI 자산(모델 가중치, 룰 모듈) 관리 | [08](./08-game-framework.md) |
| C10 | **Observability** | 로깅, 지표, 세션 리플레이 | [10](./10-development.md) |
| C11 | **Local Persistence** | 세션·이벤트 저널의 로컬 SQLite 저장 (D7) | 본 문서 §9 원칙 6 |
| C12 | **AI Server** (선택) | FastAPI 기반 원격 AI 추론 엔드포인트 | [13](./13-ai-server.md) |
| C13 | **Session Server** (선택) | PostgreSQL 기반 세션 공유/백업 서버 | [14](./14-session-server.md) |

## 3. 배포 토폴로지 (Deployment Topology)

두 가지 배포 형태를 지원한다.

### 3.1 T1: 분리형 (권장, 기본)

```
┌───────────────────────┐            ┌───────────────────────┐
│   Camera Phone         │  Wi-Fi/    │   App Phone            │
│                        │  LAN       │                        │
│  · Camera Ingest (C1)  │──────────► │  · Perception (C2)     │
│  · lightweight capture │            │  · State Store (C3)    │
│  · encoding (H.264)    │            │  · Rules (C4)          │
│                        │            │  · AI Player (C5)      │
│                        │            │  · Session (C6)        │
│                        │            │  · UI (C7)             │
└───────────────────────┘            └───────────────────────┘
```

- **장점** — 앱 화면과 카메라가 분리되어 UX 우수. 앱 폰의 화면을 자유롭게 사용.
- **단점** — 두 대 필요. 페어링 UX 필요.

### 3.2 T2: 통합형 (T1의 서브셋)

카메라 폰과 앱 폰이 동일 디바이스. 사용자가 폰을 거치대에 두고 화면을 세로/가로로 나눠 사용. 카메라와 사용자 UI가 같은 폰에서 동작.

- **장점** — 세트업 간단.
- **단점** — 화면 사용 제약. 발열/배터리 부담.

### 3.3 T3: 클라우드 강화 (선택)

기본 로컬 처리 위에, 사용자 동의 시 강한 AI(고 난이도) 또는 신규 모델 다운로드를 위해 클라우드를 사용. **필수 의존은 아니다.**

### 3.4 T4: 분산 서버 배포 (선택, 커뮤니티 호스팅/셀프 호스팅용)

로컬 오프라인 경로는 항상 유지하되, 다음 두 서버를 선택적으로 도입할 수 있는 구성.

```
[Camera Phone] ── LAN ──► [App Phone] ──── HTTPS/WSS ────► [AI Server]  (FastAPI + LLM/OpenAI)
                              │                        └──► [Session Server] (FastAPI + PostgreSQL)
                              │
                              └── Local SQLite (기본 세션 저장소, 항상 존재)
```

- **AI Server**: 강한 AI 추론(하드 난이도, 대규모 정책망, LLM 기반 실험) 을 위한 원격 엔드포인트. 인터페이스는 온-디바이스 `AIPlayer` 와 동일 계약을 유지. 상세는 [13. AI 서버](./13-ai-server.md).
- **Session Server**: 세션 상태를 여러 디바이스에서 공유하거나 백업할 때 사용. 로컬 SQLite 를 원본으로 유지하며 서버는 미러/공유 역할. 상세는 [14. 세션 서버](./14-session-server.md).

**중요 원칙**: 서버 도입은 **완전히 선택적**. 서버가 없어도 앱은 로컬 SQLite + 온-디바이스 AI 로 모든 코어 기능을 수행한다. 서버 사용 여부는 사용자 설정.

## 4. Session Orchestrator (C6) - 핵심 상태 머신

Orchestrator 는 시스템 전체의 사회자다. 대략적인 상태 머신은 다음과 같다.

```
[SETUP]
   │  (플레이어 배치 확정, 캘리브레이션 완료)
   ▼
[AWAIT_TURN(seat)]
   │  ┌──────── seat 가 사람 ──────────┐
   │  │  (선택적) 후보 표시             │
   │  │  사용자 행동 대기               │
   │  │  → 인식 결과 반영               │
   │  │  → Rules.validate(state, move) │
   │  │  → OK: apply · advance         │
   │  │  → NG: 경고 · 대기 유지         │
   │  └────────────────────────────────┘
   │  ┌──────── seat 가 AI ────────────┐
   │  │  AI.select_move(state)         │
   │  │  → 사용자에게 안내              │
   │  │  → 확인 대기 (버튼 or 자동)     │
   │  │  → 인식으로 실행 확인           │
   │  │  → apply · advance             │
   │  └────────────────────────────────┘
   ▼
[CHECK_END]
   │  Rules.is_terminal?
   │   ├─ Yes → [END]
   │   └─ No  → [AWAIT_TURN(next_seat)]
   ▼
[END]
```

핵심 원칙:

- **인식과 상태는 결코 자동 동기화되지 않는다.** 모든 상태 변화는 `apply(move)` 를 통해서만 이뤄지며, 인식 결과는 "이 move 가 일어난 것 같다" 를 제안할 뿐이다. Orchestrator 가 rules 로 검증 후 커밋한다.
- **인간의 자유도가 크다.** 사람 턴에서는 사용자가 스스로 행동하고 앱은 인식으로 따라간다. AI 턴에서는 앱이 안내하고 사용자가 대신 실행한다. 두 경로 모두 최종적으로 rules validation 을 거친다.

## 5. Game State (C3) - 데이터 모델 원칙

`GameState` 는 다음 원칙을 따른다.

- **정규화(normalized).** 파생 값(총점, 남은 카드 수 등) 은 즉시 계산 가능해야 하며 저장하지 않는다.
- **불변(immutable).** `apply(state, move) → state'` 는 새 상태를 반환. 이전 상태는 유지되어 리플레이/롤백 가능.
- **직렬화 가능(serializable).** JSON/Protobuf 로 표현되어 저장·전송·리플레이 가능.
- **버전 필드 포함.** 스키마 마이그레이션 대비.

세부 스키마는 게임별로 다르므로 [08. 게임 프레임워크](./08-game-framework.md) 에서 표준 인터페이스를 정의하고, 스플랜더 구체 스키마는 [09](./09-splendor-mvp.md) 에서 정의한다.

## 6. 이벤트 저널 (Event Journal)

세션 중 발생한 모든 이벤트를 append-only 로 기록한다.

```
Event = {
  ts:      timestamp,
  type:    "PerceptionFrame" | "MoveProposed" | "MoveApplied"
         | "MoveRejected"    | "UserAck"      | "Warning" | ...,
  payload: {...},
  state_hash: sha256(GameState after this event)
}
```

용도:

- **리플레이** — 세션 재현으로 회귀 테스트 및 디버깅
- **관측성** — 문제 발생 시 원인 추적
- **AI 학습(향후)** — 실제 대전 데이터 (사용자 동의 하에 익명화)

## 7. 통신 프로토콜 개요

### 7.1 Device Bridge (카메라 폰 ↔ 앱 폰)

- 프로토콜: WebSocket over TLS (LAN)
- 스트림: 저지연 비디오 (H.264 / MJPEG) + 별도 컨트롤 채널 (JSON)
- 페어링: QR 코드 or 6자리 코드 (자세한 내용은 [07](./07-multi-device.md))

### 7.2 앱 내부 (Perception ↔ State ↔ AI ↔ UI)

동일 프로세스 내 in-memory 이벤트 버스. 프로세스 경계가 필요할 경우(예: 별도 워커 프로세스에서 ML 실행) 로컬 IPC (UNIX socket 등) 사용.

## 8. 기술 스택 후보와 트레이드오프

일부 결정은 확정되었고(README 의 [Resolved Decisions](./README.md#확정된-결정들-resolved-decisions) 참고), 남은 후보만 여기서 논의한다.

### 8.1 앱 — ✅ 결정: Flutter (D1)

**결정 근거**:

- 단일 코드베이스로 Android / iOS 동시 지원.
- 카메라·미디어·플랫폼 채널 생태계가 성숙 (`camera`, `camerawesome`, `flutter_zxing`, `mobile_scanner` 등).
- Dart 는 UI 렌더링과 앱 로직에 적합. 무거운 CV/ML 은 별도 인프라(TFLite/ONNX) 로 오프로드.
- 팀 결정 (D1).

**대안 기록** (선택되지 않았지만 향후 재검토 가능): Kotlin Multiplatform + Compose (네이티브 ML 통합에 유리), 각각 네이티브 (성능 최적 시).

**Flutter 채택에 따른 파생 결정**:

- ML 추론은 `tflite_flutter` / `onnxruntime`(FFI) 등을 통해 네이티브로 실행.
- 성능 임계 코어(예: MCTS) 는 필요 시 Dart 순수 구현 → Rust/C++ FFI 순서로 이관 검토.
- 모노레포는 Melos 로 관리 ([10 §1](./10-development.md#1-저장소-구조-초기-제안-melos-기반-모노레포)).

### 8.2 비전 — ✅ 결정: 온-디바이스 우선, 원격 대체 가능 (D2)

**정책**:

- 기본 배포는 **온-디바이스** (TFLite / ONNX Runtime Mobile).
- **인터페이스로 격리**: 비전 파이프라인의 detect/recognize/track 각각을 `Inference` 인터페이스 뒤에 두고, 온-디바이스 구현체와 원격 구현체를 스왑 가능하게 한다. (NFR-073)
- 원격 구현체는 다음 상황에 대비하기 위한 옵션: (1) 저사양 디바이스에서 성능 부족, (2) 대형 모델 실험, (3) 실시간 성능 모니터링에서 임계 미만.

**인터페이스 스케치**:

```
interface InferenceService {
  detect(frame: Image): Detection[]
  recognize(image: Image, hint: RecognizerHint): RecognitionResult
}

// 구현체 1: OnDeviceInference (TFLite/ONNX)
// 구현체 2: RemoteInference (HTTPS or WebSocket to server)
```

앱은 InferenceService 팩토리를 통해 런타임에 선택 (설정 or 자동 fallback).

### 8.3 AI — ✅ 결정: MCTS 기본, 성격·난이도별 튜닝, 서버 폴백 옵션 (D3)

**정책**:

- 기본 알고리즘: **MCTS** — 도메인에 무관하게 잘 동작, 예산으로 강도 조정 가능.
- **성격 축**: 평가 함수 가중치 + 사전 확률(prior) 편향으로 표현.
- **난이도 축**: MCTS iteration 수 상한, 탐색 상수(c_puct), 롤아웃 정책의 랜덤성 등을 파라미터로 조정.
- **서버 폴백**: 온-디바이스 예산 초과 or 사용자가 명시적으로 "강한 상대" 선택 시 원격 AI 로 위임. AIPlayer 인터페이스는 동일 유지 ([05](./05-ai-player.md)).

**초급 난이도**: 순수 휴리스틱(빠른 응답, 설명 가능성) 유지.
**미래**: 학습된 정책/가치 네트워크를 MCTS 에 결합하여 강도 극대화.

### 8.4 통신 (Device Bridge) — 초기 권장: WebSocket + mDNS

이 결정은 아직 열려있다 (README Q4).

| 옵션 | 장점 | 단점 |
|---|---|---|
| **WebSocket (LAN, TLS)** | 구현 단순, 라이브러리 풍부 | 저지연이지만 WebRTC 만큼은 아님 |
| **WebRTC (P2P)** | 최저 지연, NAT 통과 | 복잡성, 시그널링 필요 |
| **mDNS + 자체 프로토콜** | 페어링 자동화 | 구현 부담 |

**초기 권장**: **WebSocket + mDNS 로 서로 발견** → MVP. WebRTC 는 성능 병목 시 도입.

## 9. 아키텍처 원칙 (Cross-cutting)

1. **경계 명확화.** Perception / Rules / AI / UI 는 서로 인터페이스로만 소통. 다른 계층 내부 구조에 의존 금지.
2. **인식 실패 = 안전 정지.** 확신할 수 없을 때 시스템은 사용자에게 재확인을 요청하고 자체 판단으로 상태를 변경하지 않는다.
3. **재현 가능성.** 이벤트 저널만으로 세션을 100% 재현할 수 있어야 한다.
4. **테스트 우선 계층.** Rules 는 순수 함수로만 작성해 무한 테스트 가능하게. Perception 은 리플레이 프레임 시퀀스로 테스트. AI 는 시뮬레이터로 대량 자가 대전.
5. **점진적 온라인화.** 로컬 오프라인이 항상 기본 경로. 클라우드는 opt-in 강화.
6. **지속성 우선.** 세션 상태는 매 확정 이벤트마다 즉시 로컬에 저장되어 앱 중단 시에도 손실되지 않는다. (FR-060)

## 10. 게임별 3계층 격리 (D5)

각 게임은 다음 3계층을 자기 서브프로젝트 내부에 갖는다.

```
games/<game_id>/
  perception/     # 이 게임 전용 비전 어댑터 (04 의 게임별 부분)
  decision/       # 이 게임 전용 규칙 + AI 어댑터 (05 · 08 의 게임별 부분)
  interaction/    # 이 게임 전용 UI 위젯 및 안내 (06 · 08 의 게임별 부분)
  contract/       # 이 게임의 GameState / Move 타입 정의
  test/           # 3계층에 대한 단위/통합 테스트
  demo/           # 코어 앱 없이 3계층을 실기기에서 검증하는 하네스
```

**격리 규약**:

- 게임 서브프로젝트는 오직 **코어가 공개한 인터페이스(계약)** 에만 의존한다. 다른 게임의 코드에 의존해서는 안 된다.
- 코어 계층은 특정 게임에 대한 지식을 가져서는 안 된다. 게임 목록도 매니페스트를 통해 동적으로 발견한다 ([08](./08-game-framework.md#5-로딩-방식)).
- 게임 하나를 추가/제거할 때 다른 게임의 빌드/테스트/실행이 영향을 받아서는 안 된다.

**단독 실행 하네스(demo)** 의 목적:

- 실기기에서 이 게임의 Perception 파이프라인만 돌려 카메라 뷰 + 인식 결과를 확인 (앱 UI 없이).
- Decision 계층에 시나리오 상태를 던져 AI 응답을 확인.
- Interaction 계층의 화면을 스토리북식으로 확인.
- 스플랜더의 경우 이 하네스가 [12. 카드 비전 스파이크](./12-splendor-card-vision-spike.md) 의 실행 셸이 된다.

## 11. 약결합과 서브프로젝트 원칙 (D4)

- **패키지 경계 = 강제 경계.** 언어 수준의 접근 제어(Dart 의 `library`/`part`, 패키지 export whitelist) 로 의존성을 물리적으로 차단.
- **순환 의존 금지 (NFR-074).** 정적 분석 도구로 CI 에서 감시.
- **핵심 계약(contracts) 은 별도 패키지.** 예: `core/contracts` 는 인터페이스와 값 객체만 담고, 다른 코어 패키지에도 의존하지 않는다. 게임 서브프로젝트는 이 패키지에만 의존.
- **구현 스왑성 강제.** 온-디바이스 vs 원격 AI, 온-디바이스 vs 원격 비전 같은 스왑을 인터페이스로 강제 (NFR-073). 테스트에는 페이크 구현체를 사용.

세부 저장소 구조는 [10. 개발 워크플로우](./10-development.md#1-저장소-구조-초기-제안-melos-기반-모노레포) 참고.

## 12. 열려있는 결정 (Open Decisions)

| ID | 결정할 것 | 관련 |
|---|---|---|
| ~~AD-001~~ | ~~앱 스택~~ → **결정: Flutter (D1)** | §8.1 |
| ~~AD-002~~ | ~~비전 처리 위치~~ → **결정: 온-디바이스 우선 + 원격 스왑 (D2)** | §8.2 |
| ~~AD-003~~ | ~~AI 알고리즘~~ → **결정: MCTS + 성격/난이도 튜닝 + 서버 폴백 (D3)** | §8.3 |
| ~~AD-007~~ | ~~세션 지속성 백엔드~~ → **결정: 로컬 SQLite(`drift` 권장) 기본. 원격 옵션은 PostgreSQL (D7)** | §9, [14](./14-session-server.md) |
| ~~AD-008~~ | ~~원격 AI 서버 스택~~ → **결정: FastAPI 기반 별도 서브프로젝트, 셀프 호스팅 LLM 또는 OpenAI API 어댑터 (D8)** | [13](./13-ai-server.md) |
| AD-004 | 통신 프로토콜 (WebSocket vs WebRTC) | §8.4, [07](./07-multi-device.md) |
| AD-005 | Session Orchestrator 위치 (앱 폰 vs 별도 프로세스) | §4 |
| AD-006 | 원격 AI 서버의 배포 형태 (셀프 호스팅 vs 유지관리자 제공 vs 없음) | §8.3, [13](./13-ai-server.md) |
| AD-009 | 세션 서버 도입 시점과 대상 (커뮤니티 대회, 리플레이 공유 등의 유즈케이스가 확인된 이후) | [14](./14-session-server.md) |

---

**이전** ← [02. 요구사항](./02-requirements.md) · **다음** → [04. 컴퓨터 비전](./04-computer-vision.md)
