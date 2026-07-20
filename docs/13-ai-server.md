# 13. AI 서버 (선택)

```yaml
상태: Draft
버전: 0.1
최종 수정: 2026-07-20
```

이 문서는 **선택적** AI 원격 실행을 위한 FastAPI 기반 서브프로젝트의 스펙이다. 결정 근거는 [Resolved Decisions D8](./README.md#확정된-결정들-resolved-decisions).

---

## 1. 왜 선택적인가

프로젝트의 기본은 **온-디바이스 AI** 다 (D2, D3). 서버는 다음과 같은 특정 시나리오에서만 유용하다.

- **강한 AI**: 온-디바이스 예산을 크게 초과하는 학습된 모델(대형 정책 네트워크, LLM 기반 실험).
- **저사양 폰 대응**: 온-디바이스가 시간 예산을 반복 초과하는 사용자에게 fallback.
- **실험 채널**: 새 모델/전략을 앱 재빌드 없이 서버에서 테스트.
- **LLM 활용**: AI 의 판단 근거를 자연어로 설명(explainability), 튜토리얼 문구 생성, 개인화된 코칭 등 LLM 이 잘하는 영역.

**필수가 아니라는 점을 항상 기억한다.** 서버가 없어도 앱은 완전히 동작한다.

## 2. 위치

```
services/
  ai_server/
    pyproject.toml
    app/
      main.py                 # FastAPI 앱 진입점
      routes/
        select_move.py        # POST /v1/select_move
        health.py             # GET /healthz
        version.py            # GET /version
      adapters/
        onpolicy_mcts.py      # 서버 자체 MCTS 강화 구현
        openai_llm.py         # OpenAI API 어댑터 (설명/성격 실험)
        selfhost_llm.py       # 셀프 호스팅 LLM 어댑터 (Ollama, vLLM 등)
      games/                  # 게임별 서버 사이드 어댑터
        splendor/
          state_schema.py
          scoring.py
      contracts/              # JSON Schema, OpenAPI 스펙
    tests/
    Dockerfile
    README.md
```

**격리 원칙**:

- Dart 앱 코드에 의존하지 않는다. 통신은 HTTPS/WSS 로만.
- 게임 규칙 검증은 서버도 자체적으로 수행하되, 앱의 Rules 모듈과 계약(스키마) 을 공유한다.
- LLM 계열은 별도 어댑터로 격리해 교체 가능하게 한다 (OpenAI ↔ 셀프 호스팅).

## 3. API 계약 (초안)

### 3.1 `POST /v1/select_move`

앱의 `RemoteAIPlayer` 가 호출.

**Request**:

```json
{
  "session_id": "uuid",
  "game": "splendor",
  "game_version": "0.1.0",
  "state": { /* GameState JSON (게임별 스키마) */ },
  "seat": "N",
  "personality": "aggressive",
  "difficulty": "expert",
  "deadline_ms": 5000,
  "options": {
    "explain": true,
    "seed": 42
  }
}
```

**Response**:

```json
{
  "move": { /* Move JSON */ },
  "explain": {
    "top_alternatives": [ /* ... */ ],
    "reason_text": "이 카드를 구매하면 다음 노블 조건을 만족합니다"
  },
  "elapsed_ms": 3821,
  "iterations": 24000,
  "server_version": "0.1.0"
}
```

**보장 사항**:

- `move` 는 `Rules.legalMoves(state, seat)` 에 포함되는 유효 move 여야 한다. (서버 자체 검증)
- `deadline_ms` 를 준수. 초과 시에도 시점의 최선을 반환.

### 3.2 `GET /healthz`, `GET /version`

표준 상태/버전 엔드포인트.

## 4. 인증과 프라이버시

- **인증**: API 키(단순) → OIDC(사용자 계정 도입 시). MVP 는 API 키.
- **프라이버시** (NFR-040 확장):
  - 사용자 명시 동의 없이 서버로 데이터를 보내지 않는다.
  - 앱은 서버 사용 여부를 항상 상태에 표시.
  - 서버는 요청 로그를 최대 N 일 후 자동 삭제 (기본 30일). 개인 식별 정보는 저장하지 않는다.
- **암호화**: HTTPS 필수. WSS 지원.

## 5. LLM 활용 (실험적, D8)

LLM 은 다음 두 축에서 실험한다. **게임 플레이 결정 자체는 여전히 MCTS 가 담당** 하며, LLM 은 보조 역할.

### 5.1 설명 생성 (Explainability)

MCTS 선택 결과와 상태 요약을 LLM 에 전달하여 자연스러운 안내 문구 생성.

- 입력: `{state_summary, chosen_move, top_alternatives, personality}`
- 출력: 1~2문장의 안내. 예: "지금 초록 카드를 사는 게 좋아요. 다음 노블 조건에 필요한 색이에요."

### 5.2 성격/코칭 문구 개인화

같은 성격이라도 사용자 학습 수준에 맞춰 어투/설명 깊이를 조정.

### 5.3 향후 검토 (Non-goal for MVP)

LLM 이 직접 move 를 선택하는 것은 지금 목표가 아니다 (정확성/설명 가능성/일관성 우려). 하드-엔지니어링된 MCTS 를 신뢰한다.

## 6. 배포 형태 (AD-006 관련)

세 가지 시나리오를 지원 가능하게 설계.

| 시나리오 | 대상 | 설명 |
|---|---|---|
| **셀프 호스팅** | 파워 유저, 개발자 | Docker 이미지 제공. 사용자가 자기 서버에 띄우고 앱에서 엔드포인트 지정. |
| **프로젝트 호스팅** | (검토) | 유지관리자가 커뮤니티에 제공하는 무료/유료 호스팅. 운영 부담 유의. |
| **없음** | 기본 사용자 | 서버 사용 안 함. 온-디바이스만 사용. |

MVP 는 셀프 호스팅만 지원. 프로젝트 호스팅은 커뮤니티 규모 확인 후 결정.

## 7. 배포와 운영

- **컨테이너**: Dockerfile 제공. `docker compose up` 으로 로컬 실행 가능.
- **모델 관리**: 모델 가중치는 컨테이너에 포함하지 않고 볼륨 마운트. 크기/라이선스 관리 용이.
- **모니터링**: Prometheus 메트릭 (요청 수, 지연, 에러율).
- **로그**: JSON 구조 로그. 개인정보 자동 마스킹.

## 8. 앱과의 통합

- 앱 설정에 "원격 AI 서버" 섹션.
  - 사용/미사용 토글 (기본 OFF).
  - 엔드포인트 URL.
  - API 키.
  - fallback 정책 (자동 스왑 조건).
- 원격 사용 중임을 InGame 화면에 아이콘으로 표시.

## 9. 테스트 전략

- **단위 테스트**: 각 어댑터 (MCTS, OpenAI, 셀프 호스팅).
- **계약 테스트**: OpenAPI 스펙 vs 실제 응답 검증.
- **부하 테스트**: 초당 요청 처리량, p95 지연.
- **엔드-투-엔드**: 앱의 `RemoteAIPlayer` 가 실제 서버에 붙어 동작 확인.

## 10. 열려있는 결정

| ID | 결정할 것 |
|---|---|
| AS-001 | 프로덕션 배포 스택 (셀프 호스팅용 권장 K8s vs Docker Compose vs bare) |
| AS-002 | LLM 어댑터의 기본 제공 (Ollama 등 로컬 우선 vs OpenAI 우선) |
| AS-003 | 실시간 스트리밍 응답 지원 여부 (LLM 설명 생성 시 유용) |
| AS-004 | 모델 가중치 배포 채널 (HuggingFace, self-host, GitHub Releases) |
| AS-005 | 요청 로그 자동 삭제 기본 기간 (30일이 적절한지) |

---

**관련** → [05. AI 플레이어](./05-ai-player.md#82-원격-구현-선택-fastapi--llmopenai-d8) · [03. 아키텍처 T4](./03-system-architecture.md#34-t4-분산-서버-배포-선택-커뮤니티-호스팅셀프-호스팅용) · [14. 세션 서버](./14-session-server.md)
