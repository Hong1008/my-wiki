# Tech-Spec Wiki — 카탈로그

전체 기술/기능 카탈로그. 검색 skill(`wiki-search`)이 **페이지 발견**에 쓰는 1차 진입점이다 (Phase 1 백엔드, AGENTS.md §9).

운영 규칙은 [AGENTS.md](AGENTS.md)가 정본이다. 이 카탈로그는 **수집된 것만** 나열한다 — 목록이 sparse한 것이 정상이며, 없는 항목은 "아직 수집이 불필요했던 것"을 뜻한다 (수집 게이트, AGENTS.md §2.1).

> 표기: `기술/기능` — 한 줄 설명 · `volatility` · tracked: [버전들]

---

## stable — 핀 버전 후 거의 불변 (spring, db 엔진 등)

_(아직 수집된 페이지 없음)_

## fast — 핀해도 생태계가 빠르게 재편 (langchain 생태계 등)

- [langchain](langchain/overview.md) — LLM 앱/에이전트 프레임워크 · `fast` · tracked: [1.3]
  - [core](langchain/core/overview.md) — 핵심 추상화(langchain-core) · tracked: [1.3]
    - [runnables](langchain/core/runnables-1.3.md) — Runnable 인터페이스 + LCEL 합성 · `1.3`
    - [messages](langchain/core/messages-1.3.md) — 메시지 타입 + content_blocks · `1.3`

## interaction — 버전보다 설정 간 맞물림이 핵심 (k8s, db 튜닝 등)

_(아직 수집된 페이지 없음)_
