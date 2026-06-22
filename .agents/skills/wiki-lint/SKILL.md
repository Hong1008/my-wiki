---
name: wiki-lint
description: 사용자가 위키 health-check/정합성 점검/lint를 요청했을 때 발동. 트리거 - "위키 점검해줘", "lint 돌려줘", "orphan/stale 페이지 찾아줘", "버전 정합성 확인". 페이지의 volatility(stable|fast|interaction)에 따라 검사를 분기한다(stable=구조/orphan, fast=stale, interaction=모순/cross-ref). 문제를 보고·제안하되 사람 확인 없이 대규모 변경은 하지 않는다.
---

# wiki-lint — lint skill (검사 + 제안)

위키의 정합성을 검사하는 skill. 페이지의 `volatility`를 읽어 **검사 종류를 분기**한다 (AGENTS.md §4.3).

**원칙:** 문제를 **보고하고 수정/추가를 제안**한다. 사람 확인 없이 대규모 변경을 하지 않는다 (AGENTS.md §7).

**lint는 위키 내부에서 판단 가능한 신호만 본다.** 외부 원문/upstream을 직접 조회하지 않으며, 그것이 필요한 검증은 재수집 제안으로 넘긴다 (수집은 사용자 명시 요청 시 `wiki-ingest`가 수행, AGENTS.md §2.1). 이로써 lint가 수집 게이트를 우회하지 않는다.

## 위키 루트 해석 (모든 위키 접근 전 1회)
위키 데이터 위치를 다음 우선순위로 해석해 `{WIKI}`로 둔다 (AGENTS.md §8):
1. `~/.config/my-wiki/root` 파일이 있으면 그 내용(절대경로)을 `{WIKI}`로 쓴다 (install.sh가 설치 시 기록).
2. 없으면 기본값 `~/my-wiki`를 시도한다 (`~/my-wiki/index.md` 존재 확인).
3. 둘 다 실패하면 사용자에게 위키 경로를 묻는다.

이후 이 스킬의 모든 위키 경로(`{WIKI}/index.md`, `{WIKI}/<기술>/<기능>/...`)는 `{WIKI}` 기준 절대경로로 해석한다.

## 분기: volatility별 검사

각 페이지의 frontmatter에서 `volatility`를 읽고 해당 검사를 적용한다.

### volatility == stable (저빈도 실행)
spring, db 엔진 등 — 핀 버전 후 거의 불변. **구조 검증** 중심:
- `coverage: partial`이면서 `last_verified`가 오래된 페이지 → **재검증을 제안**한다. 누락 여부를 원문 대조로 판단하지 않는다 (외부 조회 금지). 위키 내부 신호만 본다.
- **orphan 페이지** 탐지 — 소속 `{WIKI}/<기술>/<기능>/overview.md`의 링크 목록에 등록되지 않은 하위기능 md (`<하위기능>-<마이너>.md`). 막연한 inbound 링크가 아니라 **overview 등록 여부**로 판정한다 (이 링크 규칙은 `wiki-ingest` 5단계가 유지한다).
- overview의 `tracked_versions` ↔ 실제 changelog의 `## [버전]` 섹션 **정합성**. (tracked인데 changelog 섹션 없음, 또는 그 반대)
- `{WIKI}/index.md`에 등록됐는지.

### volatility == fast (고빈도 실행)
langchain 생태계 등 — 핀해도 생태계가 빠르게 재편. **stale 탐지** 중심:
- `last_verified` 경과 기간 체크. fast는 허용 기간을 짧게 본다.
- 경과가 길면 사용자에게 재검증/재수집을 **제안**한다 (자동 수집 금지, AGENTS.md §2.1). **upstream을 직접 조회하지 않는다** — 실제 upstream 확인·deprecated 패턴 판정·재수집은 사용자가 `wiki-ingest`를 호출할 때 일어난다. lint는 `last_verified` 경과라는 위키 내부 신호만 본다.

### volatility == interaction (콘텐츠 추가 시마다 실행)
k8s, db 튜닝 등 — 버전보다 설정 간 맞물림이 핵심. **모순/cross-ref** 중심. 이 검사는 페이지별 루프가 아니라, **같은 기술 폴더 내 페이지들을 모아 쌍으로 비교하는 별도 패스**다:
- 페이지 간 **모순 가능성** 탐지 (예: 메모리 설정 페이지 vs GC 튜닝 페이지가 상충하는 권고). 발견 시 "모순 발견"이 아니라 **"모순 가능성 — 사람 확인 필요"**로 보고한다. LLM 의미 판단은 위양성이 잦으므로 확신도를 낮춰 표현하고, 절대 자동 수정하지 않는다.
- **cross-reference 누락** 점검 — 서로 맞물리는 설정인데 상호 링크가 없는 경우.

## 공통 검사 (volatility 무관)
- frontmatter 키/포맷이 AGENTS.md §4 스펙과 일치하는지 (키 이름, 날짜 ISO 8601, `synthesized: true` 등).
- `applies_to_version`이 단수인지 (버전 범위 표현 금지).

## 출력
- 발견한 문제를 **카테고리별로 보고**한다 (어느 파일, 어떤 종류).
- lint 실행 시, `last_verified`가 오래 경과한 fast 페이지들을 **가장 먼저, 우선순위로 보고**한다. 사용자가 가끔 호출해도 가장 stale한 것이 먼저 눈에 띄도록 한다.
- 각 문제에 대해 **제안**을 제시한다.
- 사용자 확인 후에만 수정을 적용한다. 대규모 변경은 절대 자동 실행하지 않는다.

## 실행 빈도 권고
lint는 사용자 요청 시 발동하므로 아래는 강제가 아니라 **권고**다 (호출됐을 때 우선순위는 위 출력 규칙이 잡는다):
- stable: 저빈도를 권한다 (구조가 안정적이라 자주 볼 필요 없음).
- fast: 고빈도를 권한다 (stale이 빨리 쌓임).
- interaction: 콘텐츠 추가 시마다를 권한다 (새 설정이 기존과 맞물릴 수 있음).
