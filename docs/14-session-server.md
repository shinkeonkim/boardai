# 14. 세션 서버 (선택)

```yaml
상태: Draft
버전: 0.1
최종 수정: 2026-07-20
```

이 문서는 **선택적** 세션 관리 서버(FastAPI + PostgreSQL) 의 스펙이다. 결정 근거는 [Resolved Decisions D7](./README.md#확정된-결정들-resolved-decisions).

---

## 1. 왜 선택적인가

세션의 **원본(source of truth) 은 항상 로컬 SQLite** (D7). 앱은 서버 없이도 세션을 저장/재개/삭제할 수 있다. 서버는 다음 시나리오에서만 유용하다.

- **다중 디바이스**: 같은 사용자가 여러 폰에서 세션을 이어보고 싶을 때.
- **백업**: 폰을 잃어도 세션이 남아있도록.
- **커뮤니티 공유**: 리플레이를 URL 로 공유, 대회 진행.
- **분석**: opt-in 익명 통계 (예: 게임별 평균 완주 시간, AI 성격별 승률).

**필수가 아니라는 점을 항상 기억한다.** 서버가 다운되어도 앱은 로컬 세션으로 문제없이 동작한다.

## 2. 위치

```
services/
  session_server/
    pyproject.toml
    app/
      main.py
      routes/
        sessions.py           # CRUD
        events.py             # 이벤트 저널 sync
        replays.py            # 리플레이 공유
        health.py
      db/
        models.py             # SQLAlchemy 모델
        migrations/           # Alembic
      auth/                   # OIDC 등
    tests/
    Dockerfile
    docker-compose.yml        # postgres 포함
    README.md
```

## 3. 데이터 모델 (PostgreSQL)

로컬 SQLite 스키마 ([10 §7](./10-development.md#7-저장소-스키마-초안-local-sqlite-via-drift-d7)) 를 기반으로 사용자/공유 메타데이터를 얹은 형태.

```sql
CREATE TABLE users (
  id              UUID PRIMARY KEY,
  email           TEXT UNIQUE,
  display_name    TEXT NOT NULL,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE sessions (
  id              UUID PRIMARY KEY,                -- 로컬과 동일 UUID
  owner_user_id   UUID NOT NULL REFERENCES users(id),
  game_id         TEXT NOT NULL,
  game_version    TEXT NOT NULL,
  created_at      TIMESTAMPTZ NOT NULL,
  updated_at      TIMESTAMPTZ NOT NULL,
  status          TEXT NOT NULL,
  config          JSONB NOT NULL,
  visibility      TEXT NOT NULL DEFAULT 'private'  -- 'private' | 'link' | 'public'
);

CREATE TABLE session_events (
  session_id      UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  seq             BIGINT NOT NULL,
  ts              TIMESTAMPTZ NOT NULL,
  type            TEXT NOT NULL,
  payload         JSONB NOT NULL,
  state_hash      TEXT NOT NULL,
  PRIMARY KEY (session_id, seq)
);

CREATE TABLE session_snapshots (
  session_id      UUID PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE,
  seq             BIGINT NOT NULL,
  state           JSONB NOT NULL,
  updated_at      TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_sessions_owner_updated ON sessions(owner_user_id, updated_at DESC);
CREATE INDEX idx_events_session_seq ON session_events(session_id, seq);
```

## 4. API 계약 (초안)

### 4.1 세션 CRUD

```
POST   /v1/sessions               # 세션 생성 (앱이 로컬 새 세션 시작 시 옵션 sync)
GET    /v1/sessions               # 내 세션 목록
GET    /v1/sessions/{id}          # 단일 세션 (스냅샷 포함)
PATCH  /v1/sessions/{id}          # 상태/제목/visibility 갱신
DELETE /v1/sessions/{id}          # 삭제
```

### 4.2 이벤트 저널 sync (append-only)

```
POST   /v1/sessions/{id}/events
    Body: [ ...events ]           # 서버는 seq 순 검증 후 append
GET    /v1/sessions/{id}/events?from_seq=N
```

**동기화 정책**:

- 로컬은 계속 원본. 서버는 미러.
- 앱은 온라인일 때 최근 이벤트를 push. 오프라인 시 축적 후 재연결에 push.
- 충돌 방지: `session_id + seq` 는 유일. 서버는 중복 seq 를 거부.

### 4.3 리플레이 공유

```
POST   /v1/sessions/{id}/share     # visibility 'link' 로 변경, share URL 반환
GET    /r/{share_token}            # 공개 리플레이 열람 (인증 불필요)
```

## 5. 인증

- **MVP**: API 키 기반 사용자 식별. 간단한 이메일+패스워드 로그인.
- **이후**: OIDC (Google/Apple) 도입, 앱에 로그인 화면 추가.
- 앱은 로그인 없이도 로컬 저장으로 작동. 서버 사용은 opt-in.

## 6. 프라이버시

- **명시 동의 후 동기화**: 첫 서버 연결 시 무엇이 전송되는지 명확히 고지.
- **데이터 최소화**: 카메라 프레임은 절대 전송하지 않는다. 게임 상태와 이벤트만.
- **삭제권**: 사용자가 계정과 모든 데이터를 삭제 요청할 수 있어야 한다 (GDPR 스타일).
- **암호화**: 전송 HTTPS. 저장은 표준 DB 암호화(선택). 민감 데이터(이메일) 는 최소화.

## 7. 배포 형태 (AD-009)

세 시나리오:

| 시나리오 | 대상 | 설명 |
|---|---|---|
| **셀프 호스팅** | 파워 유저, 커뮤니티 서브그룹 | Docker Compose 로 postgres + 서버 함께 실행. |
| **프로젝트 호스팅** | (검토) | 유지관리자가 커뮤니티에 무료/유료 제공. 규모/비용 검토 필요. |
| **없음** | 기본 사용자 | 로컬 SQLite 로만 동작. |

MVP 는 셀프 호스팅. 프로젝트 호스팅은 M5.5 이후 검토.

## 8. 앱 통합

- 앱 설정에 "세션 서버" 섹션.
  - 서버 URL, 로그인 상태.
  - 동기화 정책 (자동 vs 수동).
  - 초기 온보딩에서는 서버 없이 시작. 나중에 로그인 유도.

## 9. 관측성

- **지표**: 활성 세션 수, 하루 이벤트 수, sync 실패율.
- **로그**: 구조화 JSON 로그. 개인정보 자동 마스킹.
- **알림**: 에러율 임계 초과 시 관리자 알림.

## 10. 테스트 전략

- **단위**: 리포지토리/서비스 계층.
- **통합**: postgres testcontainers 로 DB 스키마·마이그레이션 검증.
- **계약**: 앱 sync 로직과 서버 API 간 계약 테스트.
- **부하**: 대용량 세션 sync 시나리오.

## 11. 열려있는 결정

| ID | 결정할 것 |
|---|---|
| SS-001 | 인증 방식 (자체 이메일/패스 vs OIDC first) |
| SS-002 | 무료 호스팅 대상 사용자 수 (경제성) |
| SS-003 | 리플레이 공유 URL 의 유효 기간 정책 |
| SS-004 | 다중 디바이스에서 동일 세션을 동시 편집할 때의 정책 (append-only 로 자연 해결 여부) |
| SS-005 | 익명 통계 opt-in 의 기본 스코프 (플레이 시간만 vs 게임 결과 vs 전략 데이터) |

---

**관련** → [03. 아키텍처 T4](./03-system-architecture.md#34-t4-분산-서버-배포-선택-커뮤니티-호스팅셀프-호스팅용) · [10. 개발 §7 로컬 스키마](./10-development.md#7-저장소-스키마-초안-local-sqlite-via-drift-d7) · [13. AI 서버](./13-ai-server.md)
