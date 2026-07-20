# services/

Optional FastAPI-based server sub-projects. Introduced later in the roadmap
(see [../docs/11-roadmap.md](../docs/11-roadmap.md)) - the app works fully
offline without them.

Planned:

- `ai_server/` — see [../docs/13-ai-server.md](../docs/13-ai-server.md).
  FastAPI endpoint that hosts stronger AI (MCTS with learned policy,
  optional LLM adapters) behind the same `AiPlayer` contract as the
  on-device implementation. Introduced in milestone M4.5.
- `session_server/` — see [../docs/14-session-server.md](../docs/14-session-server.md).
  FastAPI + PostgreSQL mirror of the local SQLite session store,
  enabling multi-device sync and replay sharing. Introduced in
  milestone M5.5.

Neither is required for the mobile app or the games to function.
