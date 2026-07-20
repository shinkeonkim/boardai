# 10. 개발 워크플로우

```yaml
상태: Draft
버전: 0.1
최종 수정: 2026-07-20
```

이 문서는 컨트리뷰터가 BoardAI 에 기여할 때 지켜야 할 프로세스를 정의한다. 기획안 L18–L20 의 원칙 ("작은 커밋, 코드 리뷰, 테스트, 정기 문서화") 을 구체화한다.

---

## 1. 저장소 구조 (초기 제안, Melos 기반 모노레포)

Flutter/Dart 계열은 **Melos** 로 관리하는 모노레포로 구성한다. Python 서버(선택적) 는 최상위에 별도 폴더로 배치하되 동일 저장소에 유지한다.

```
boardai/
  README.md
  기획안.md                    # 원본 비전 문서
  docs/                        # 이 문서 세트

  melos.yaml                   # Melos 설정 (Dart 패키지들의 워크스페이스)
  pubspec.yaml                 # 루트 (Melos 관리용)

  # ── Flutter/Dart 계열 (Melos workspaces) ────────────────────
  apps/
    mobile/                    # 모바일 앱 (Flutter, D1)
  packages/
    boardai_contracts/         # 코어 계약(인터페이스, 값 객체). 다른 패키지에 의존 없음.
    boardai_orchestrator/      # Session Orchestrator
    boardai_perception/        # 비전 파이프라인 공통 부분 (게임 무관)
    boardai_ai/                # AI 공통 프레임워크 (MCTS 커널, 성격 로더 등)
    boardai_protocol/          # 디바이스 브릿지 프로토콜
    boardai_persistence/       # 로컬 SQLite (drift) 지속성 계층 (D7)
    boardai_tools/             # CLI, 시뮬레이터, 리플레이 재생기
  games/
    splendor/                  # [09] 스펙에 따른 구현 (자기 완결형 Dart 패키지)
      example/                 # 데모 하네스 ([08 §7.1])

  # ── Python 서버 계열 (선택, 별도 서브프로젝트) ─────────────
  services/
    ai_server/                 # FastAPI 기반 AI 서버 (D8, [13])
      pyproject.toml
      app/
      tests/
      Dockerfile
    session_server/            # FastAPI + PostgreSQL 세션 서버 (선택, [14])
      pyproject.toml
      app/
      tests/
      Dockerfile

  # ── 실험/스파이크 서브프로젝트 (독립 개발 가능) ──────────────
  spikes/
    splendor_card_vision/      # [12] 카드 정보 인식 검증 스파이크

  # ── 공통 ────────────────────────────────────────────────
  tests/                       # 크로스-컴포넌트 통합 테스트
  scripts/                     # 개발 스크립트 (setup, bench 등)
  .github/
    workflows/                 # CI (Dart, Python 각각)
```

**핵심 원칙 (D4, D5, NFR-074)**:

- **`boardai_contracts` 만이 다른 패키지에 노출된다.** 다른 코어 패키지는 서로 필요한 것만 최소한으로 의존.
- **게임 패키지는 오직 `boardai_contracts` 에만 의존한다.** 다른 게임/코어 구현 패키지에 의존 금지.
- **Python 서버는 Dart 코드에 의존하지 않는다.** 통신은 HTTPS/WSS 로만. 계약(스키마) 은 공유 정의(예: JSON Schema, OpenAPI) 로 관리.
- **스파이크는 완전 독립.** 스파이크가 어긋난 방향으로 흘러가도 코어를 오염시키지 않는다. 검증 후 채택된 결과만 코어로 반영.

### 1.1 Melos 명령 예시 (참고)

```bash
melos bootstrap                    # 모든 Dart 패키지 pub get + 링크
melos run test                     # 전체 패키지 테스트
melos run test --scope="splendor*" # 스플랜더 패키지만 테스트
melos run analyze                  # 정적 분석
melos run demo:splendor            # 스플랜더 데모 하네스 실행
```

### 1.2 서버 서브프로젝트 명령 예시

```bash
cd services/ai_server
uv sync
uv run pytest
uv run fastapi dev app/main.py
```

## 2. 브랜치 전략

- **`main`** — 항상 배포 가능한 상태 유지.
- **`<user>/<topic>`** — 개인/기능 브랜치. 예: `shinkeonkim/docs-plan-and-tech`.
- **`release/x.y`** — 릴리스 안정화 브랜치 (필요 시).

머지는 PR + 최소 1인 리뷰 + CI 통과.

## 3. 커밋 규칙

기획안 L19 대응: **작은 단위로 자주 커밋. 각 커밋에 명확한 설명.**

- **Conventional Commits** 채택.
- 형식: `<type>(<scope>): <subject>`
- 예시:
  ```
  feat(splendor/rules): implement legalMoves for take3
  fix(vision): stabilize token count under low light
  docs(architecture): clarify Orchestrator state machine
  test(splendor/ai): add self-play regression baseline
  refactor(protocol): extract handshake to separate module
  chore(ci): add lint step
  ```
- **한 커밋 = 한 논리 변경**. 리팩터와 기능 추가를 섞지 않는다.
- 이슈/요구사항 ID (`FR-021`, `NFR-001` 등) 를 본문에 참조.

## 4. PR 규칙

- **작게, 자주**: PR 1개는 리뷰어가 30분 안에 검토 가능한 크기를 목표.
- **템플릿 포함 내용**:
  - 요약 (무엇을 왜)
  - 관련 요구사항 ID
  - 스크린샷 / 리플레이 (UI/비전 변경 시)
  - 테스트 결과
  - 후속 작업 링크
- **머지 조건**: CI 통과 + 최소 1인 approval + 리뷰 코멘트 해결.

## 5. 코드 리뷰 원칙

- **친절하고 구체적으로.** 문제만 지적하지 말고 근거나 대안을 제시.
- **작은 것을 지적한다 = 큰 것을 놓칠 수 있다.** 큰 설계 이슈부터 다룬 뒤 스타일 이슈.
- **테스트가 없다 = "왜 없는가" 를 먼저 묻는다.** 정당한 이유가 있으면 수용, 없으면 요청.
- **결정을 기록한다.** 논쟁이 오간 리뷰는 결론을 커밋 메시지 또는 docs 에 남긴다.

## 6. 테스트 원칙

- **Rules 모듈**: 순수 함수 → 커버리지 90% 이상 (NFR-070).
- **Vision**: 골든 프레임 + 리플레이 회귀.
- **AI**: 자가 대전으로 illegal 0, 성격 분포 통계.
- **앱**: 위젯 테스트 + 통합 시나리오 몇 개.
- **CI 필수 단계**: lint, unit, static analysis, build.

## 7. 저장소 스키마 초안 (Local SQLite via `drift`, D7)

앱 지속성 계층의 초기 스키마. 세부 조정은 구현 단계에서.

```sql
-- 세션 메타
CREATE TABLE sessions (
  id                TEXT PRIMARY KEY,             -- UUID
  game_id           TEXT NOT NULL,                -- 'splendor' 등
  game_version      TEXT NOT NULL,
  created_at        INTEGER NOT NULL,             -- epoch ms
  updated_at        INTEGER NOT NULL,
  status            TEXT NOT NULL,                -- 'active' | 'paused' | 'ended' | 'abandoned'
  config_json       TEXT NOT NULL                 -- 자리 배치, AI 성격/난이도 등 초기 설정
);

-- 세션의 이벤트 저널 (append-only)
CREATE TABLE session_events (
  session_id        TEXT NOT NULL,
  seq               INTEGER NOT NULL,             -- 세션 내 순번
  ts                INTEGER NOT NULL,
  type              TEXT NOT NULL,                -- 'MoveApplied' | 'Observation' | 'Warning' | ...
  payload_json      TEXT NOT NULL,
  state_hash        TEXT NOT NULL,
  PRIMARY KEY (session_id, seq),
  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
);

-- 세션의 마지막 확정 상태 스냅샷 (재개 시 빠른 로드)
CREATE TABLE session_snapshots (
  session_id        TEXT PRIMARY KEY,
  seq               INTEGER NOT NULL,             -- 이 스냅샷이 반영한 마지막 seq
  state_json        TEXT NOT NULL,
  updated_at        INTEGER NOT NULL,
  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
);

CREATE INDEX idx_sessions_status_updated ON sessions(status, updated_at DESC);
CREATE INDEX idx_events_session_seq ON session_events(session_id, seq DESC);
```

**원격 미러 (선택, [14. 세션 서버](./14-session-server.md))** 는 동일 스키마를 PostgreSQL 로 옮긴 것에 사용자/공유 메타데이터를 얹은 형태.

## 8. 정적 분석과 포맷터

- 언어별 표준 도구 사용 (예: Flutter → `dart format`, `flutter analyze`).
- 커밋 전 pre-commit hook 로 자동 실행 권장.

## 9. 문서 기여 규칙

기획안 L20 대응: **프로젝트 진행 상황을 정기적으로 문서화.**

- 새 문서를 추가할 때 [README](./README.md) 인덱스에 등록.
- 기존 문서를 크게 변경할 때 상단 메타데이터의 `버전`, `최종 수정` 갱신.
- 결정 사항이 바뀌면 관련 "Open Decisions" 섹션도 함께 정리 (제거 또는 "Resolved" 표시).
- 문서 이름은 `NN-slug.md` 형식 유지 (정렬 안정성).
- 언어: 한글 우선, 영문 기술 용어 병기. 이후 영문 번역은 별도 이슈로 관리.

## 10. 이슈 관리

- **라벨**: `type/*` (feat, bug, docs, chore), `area/*` (vision, ai, app, protocol, rules), `game/*` (splendor 등), `priority/*` (p0, p1, p2).
- **템플릿**: bug, feature request, question 별로 준비.
- **로드맵 링크**: 마일스톤을 이슈에 연결하여 [11. 로드맵](./11-roadmap.md) 과 동기화.

## 11. 릴리스와 버전

- 시맨틱 버저닝 (`MAJOR.MINOR.PATCH`).
- 각 게임 매니페스트에 별도 버전을 가진다. (앱 버전과 독립)
- 릴리스 노트는 `CHANGELOG.md` 에 기록.

## 12. 라이선스와 서명

- 코드: OSI 승인 라이선스 (예: MIT 또는 Apache-2.0). 최종 결정 필요.
- 자산: 게임 저작권 존중. 배포 가능한 것과 불가한 것 명시.
- 컨트리뷰터 DCO 서명 여부는 초기 소규모에서는 생략, 커뮤니티 확대 시 재검토.

## 13. 커뮤니티

- **Code of Conduct**: Contributor Covenant 기반 도입.
- **논의 채널**: GitHub Discussions (기본), 필요 시 Discord/Slack 확장.
- **컨트리뷰션 가이드**: `CONTRIBUTING.md` 에 이 문서의 요약을 두고 상세 링크로 유지.

## 14. 개발 환경

- **필수**: git, Flutter SDK(최신 안정), Dart SDK, Melos (`dart pub global activate melos`).
- **선택** (서버 개발 시): Python 3.11+, uv (또는 poetry), Docker.
- **선택** (ML 학습): Python + PyTorch/TensorFlow, JupyterLab.
- 개발 환경 자동 세팅 스크립트 (`scripts/bootstrap.sh`) 제공을 목표로 한다.

## 15. 서브프로젝트 독립성 게이트 (CI)

각 서브프로젝트는 자신만의 CI 잡을 갖는다. 다른 서브프로젝트가 변경되어도 자신의 테스트는 통과해야 한다.

- `apps/mobile` → 위젯 테스트, 골든 이미지 테스트, `flutter analyze`
- `packages/*` → 단위 테스트, `dart analyze`, 순환 의존 검사
- `games/*` → 3계층 테스트, demo harness 빌드, 자가 대전 회귀
- `services/ai_server` → pytest, mypy, ruff
- `services/session_server` → pytest, mypy, ruff, DB 마이그레이션 검사
- `spikes/*` → 자체 CI (스파이크는 실패해도 릴리스를 막지 않음, 리포팅용)

## 16. 열려있는 결정

| ID | 결정할 것 |
|---|---|
| DD-001 | 최종 오픈소스 라이선스 (MIT vs Apache-2.0) |
| DD-002 | 필수 CI 실행 시간 상한 (개발자 대기 시간과 커버리지 트레이드오프) |
| DD-003 | 릴리스 주기 (지속적 vs 정기 스프린트) |
| DD-004 | Python 서버 패키지 관리자 (uv vs poetry vs pip-tools) |
| DD-005 | Melos 모노레포에서 게임 패키지도 pub.dev 에 개별 발행할지, 앱 번들에만 포함할지 |

---

**이전** ← [09. 스플랜더 MVP](./09-splendor-mvp.md) · **다음** → [11. 로드맵](./11-roadmap.md)
