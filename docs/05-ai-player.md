# 05. AI 플레이어 엔진

```yaml
상태: Draft
버전: 0.1
최종 수정: 2026-07-20
```

이 문서는 [03. 시스템 아키텍처](./03-system-architecture.md) 의 **AI Player (C5)** 를 상세화한다. 게임 상태를 입력으로 받아 규칙상 유효한 행동을 선택하는 엔진의 설계를 정의한다.

---

## 1. 목표

- **정확성**: 항상 규칙상 유효한 행동만 선택 (FR-030, NFR-013).
- **다양성**: 성격(personality) 과 난이도(difficulty) 축으로 다양한 스타일 제공 (FR-031, FR-032).
- **실시간성**: 난이도별 시간 상한 내 응답 (FR-033).
- **오프라인 가능**: 최소 "중" 난이도까지 인터넷 없이 동작 (FR-034).
- **게임 무관 프레임워크 + 게임별 어댑터** 로 구성 (FR-041, [08](./08-game-framework.md)).

## 2. 인터페이스

```
interface AIPlayer<TState, TMove> {
  /** 게임 시작 시 1회. seat, personality, difficulty 를 초기화 */
  init(config: {
    seat: SeatId,
    personality: Personality,
    difficulty: Difficulty,
    game: GameId,
  }): void

  /** 상태를 받아 하나의 유효한 move 를 반환. 시간 상한 존중 */
  selectMove(state: TState, deadline: TimeMs): TMove

  /** 선택적: 상대 행동 관찰 시 내부 상태 업데이트 (학습형에서 사용) */
  observe?(prevState: TState, move: TMove, nextState: TState): void
}
```

- **결정성 요구**: 동일 seed + 동일 입력이면 동일 출력. (테스트 재현성)
- **시간 상한**: 초과 시 시점의 최선(best-so-far) 을 반환. 상한 초과는 버그로 간주.

## 3. 난이도 모델

### 3.1 계층 구조

| 난이도 | 알고리즘 | 시간 예산 | MCTS iteration 상한 (권장 기본값) | 실행 위치 |
|---|---|---|---|---|
| **초 (Easy)** | 휴리스틱 정책 (규칙 기반 스코어링) | ≤ 1s | N/A | 온-디바이스 |
| **중 (Medium)** | MCTS with heuristic rollout | ≤ 3s | 3,000 | 온-디바이스 |
| **고 (Hard)** | MCTS with heuristic rollout, 더 깊은 탐색 | ≤ 5s | 8,000 | 온-디바이스 |
| **초고 (Expert, 옵션)** | MCTS + 학습된 policy/value | ≤ 5s (원격 시) | 20,000+ | 원격 AI 서버 ([13](./13-ai-server.md)) |

**iteration 상한은 파라미터**:

- 각 난이도의 iteration 상한은 성격/디바이스/사용자 설정으로 조정 가능. `AIPlayer.init(config)` 에 전달.
- 저사양 폰에서 시간 예산이 iteration 예산보다 먼저 소진되면 anytime 방식으로 시점의 최선을 반환.
- 서버 폴백은 두 조건에서 트리거: (a) 사용자가 "Expert" 를 선택, (b) 온-디바이스가 3회 연속 시간 예산 초과.

### 3.2 왜 이 조합인가

- **휴리스틱**: 즉시 응답. 초심자 상대. 설명 가능(explainable) → 디버깅과 튜토리얼에 활용 가능.
- **MCTS**: 도메인 지식이 적어도 강력. 대부분의 카드/전략 보드게임에 잘 맞음. 예산에 비례해 강도 조절 가능.
- **하이브리드(고급)**: MCTS 의 rollout/priors 에 학습된 policy network 를 결합해 강도 극대화. 스플랜더 등에서는 사후 도입.

**기획안 L17("최신 딥러닝")** 에 대한 응답: MVP 는 휴리스틱 + MCTS 로 시작하고, "딥러닝" 은 로드맵의 고 난이도 학습 정책에서 실현. 초기에 학습 모델을 강제하지 않아 개발 속도와 재현성을 확보.

## 4. 성격 (Personality) 모델

성격은 다음 **네 축** 의 조합으로 표현한다. 최소 3종 프리셋 제공, 데이터(JSON/YAML) 로 관리하여 코드 수정 없이 조정 가능.

| 축 | 설명 | 예시 조정 |
|---|---|---|
| `EvalWeights` | 상태 평가 함수의 특징 가중치 | 프레스티지 강조, 자원 축적 강조 |
| `MoveBias` | move 카테고리별 log-prior (탐색 편향) | `buy` vs `reserve` 선호도 |
| `MCTSTuning` | 탐색 파라미터: `c_puct`, iteration 상한, rollout policy 랜덤성 | 공격형은 iteration 감소, exploit 강조 |
| `RiskProfile` | 불확실 정보에 대한 태도 | 보수적 성격은 확률 낮은 노블 견제를 회피 |

**메커니즘**:

```yaml
# personalities/splendor/aggressive.yaml
eval_weights:
  prestige: 1.3
  noble_proximity: 1.2
  card_efficiency: 1.0
  tokens_held_penalty: 0.9
move_bias:
  buy: +0.4
  reserve: -0.3
  take2: -0.1
mcts_tuning:
  c_puct: 1.6           # exploit > explore
  iteration_scale: 0.9  # 상대적으로 짧은 사고 (공격적 진행감)
risk_profile:
  reveal_threshold: 0.75  # 이 신뢰도 미만의 관측 정보는 자기 결정에 반영하지 않음
```

기본 3종 프리셋: **Aggressive / Balanced / Economic**. 이후 커뮤니티 프리셋 추가 가능.

**성격 × 난이도 결합**:

- 성격은 "어떻게 두는가", 난이도는 "얼마나 잘 두는가" 를 조절.
- 난이도가 iteration 상한을 정하면, 성격의 `mcts_tuning.iteration_scale` 이 상대 배율로 적용.
- 최종 iteration = `min(base_iteration_by_difficulty × personality_scale, hard_cap)`.

## 5. Explainability (설명 가능성)

AI 가 선택한 이유를 앱이 사용자에게 짧게 안내할 수 있어야 한다.

- 휴리스틱: 가장 기여도 높은 스코어 항목을 표시. (예: "이 카드가 다음 노블 조건을 채워요")
- MCTS: 선택된 자식 노드의 방문 횟수 상위 근거를 요약.

이 설명은 **선택적 UI 요소** 이며, 기본은 간결한 안내만 노출.

## 6. 시뮬레이터와 자가 대전

품질 확보의 핵심 도구.

- **헤드리스 시뮬레이터**: 인식/앱 없이 규칙 + AI 만으로 대전.
- **자가 대전 자동화**: 성격/난이도 조합으로 N 만회 대전 → 승률/평균 점수/평균 턴 수 통계 수집.
- **회귀 테스트**: 코드 변경 후 이전 baseline 과의 유의미한 성능 차이 감시.

## 7. 성능 예산

각 난이도의 실행 예산은 §3 참고. 세부 배분(중 난이도 3s 기준 예시):

| 항목 | 예산 (ms) |
|---|---|
| 상태 파싱 & 초기화 | 20 |
| MCTS 반복 (예: 5,000 iter) | 2,800 |
| 결과 추출 & 반환 | 20 |
| 여유 | 160 |

실측 후 조정. MCTS 반복 수는 실행 예산에 맞춰 동적으로 조절(anytime).

## 8. 실행 환경

### 8.1 온-디바이스 구현 (기본, D3)

- 언어: 순수 Dart 로 시작. 성능 미달 시 Rust/C++ FFI 로 커널 이관 검토.
- 학습된 정책/가치 네트워크가 있는 경우 TFLite/ONNX Runtime Mobile 로 실행.
- 스레드/isolate 활용해 UI 스레드와 격리.

### 8.2 원격 구현 (선택, FastAPI + LLM/OpenAI, D8)

- 상세: [13. AI 서버](./13-ai-server.md).
- 동일 `AIPlayer` 인터페이스를 만족하는 `RemoteAIPlayer` 구현체로 스왑.
- 사용 조건:
  - 사용자가 명시적으로 "Expert" 난이도 선택
  - 온-디바이스 예산 반복 초과 시 자동 fallback (설정 가능)
  - 실험적 성격/전략 프리셋 테스트
- 프라이버시: 원격 사용 시 사용자 명시 동의 필수. 상태의 최소 정보(현재 GameState + 성격/난이도) 만 전송하며, 사용자 식별 정보는 포함하지 않음.

### 8.3 스왑 인터페이스

```
class AIPlayerFactory {
  AIPlayer create(config) {
    if (config.difficulty == Expert || shouldFallbackToRemote()) {
      return RemoteAIPlayer(config, serverEndpoint);
    }
    return OnDeviceAIPlayer(config);
  }
}
```

두 구현체 모두 결정성/시간 상한/legal move 보장 계약을 동일하게 지킨다.

## 9. 안전성

- **Illegal move 방지**: 모든 후보 move 는 `Rules.legalMoves(state)` 결과와 교집합만 사용.
- **무한 루프 방지**: 시간 상한, 상태 depth 상한 강제.
- **상태 오염 방지**: AI 는 read-only 로 state 를 받고 move 만 반환. 상태 변경은 Orchestrator 만 수행.

## 10. 프라이버시와 텔레메트리

- 플레이 로그(익명화 세션) 는 사용자 opt-in 에서만 수집.
- 학습된 모델은 공개 데이터 + opt-in 로그로만 학습. 개인 식별 정보는 학습에 사용하지 않음.

## 11. 열려있는 결정

| ID | 결정할 것 |
|---|---|
| AID-001 | MCTS 구현체 (Dart 자체 구현 vs Rust/C++ FFI 커널) |
| AID-002 | 학습 정책 네트워크의 아키텍처 & 학습 파이프라인 (사후 도입) |
| AID-003 | 성격 정의를 얼마나 세밀하게 조정 가능하게 할지 (프리셋 vs 슬라이더) |
| AID-004 | Explainability 표시를 기본 ON 으로 할지 OFF 로 할지 |
| AID-005 | 원격 fallback 자동 트리거 임계 (몇 번 예산 초과 시, 얼마나 대기) |
| AID-006 | LLM 기반 성격/설명 생성을 원격 AI 서버에서 실험할지 여부 (예: 안내 문구를 LLM 이 생성) — [13](./13-ai-server.md) |

---

**이전** ← [04. 컴퓨터 비전](./04-computer-vision.md) · **다음** → [06. 모바일 앱](./06-mobile-app.md)
