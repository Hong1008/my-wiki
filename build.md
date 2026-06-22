# Tech-Spec Wiki — 구현 계획 (Claude Code용)

이 문서는 **개인 기술 명세 위키**를 구축하기 위한 빌드 플랜이다. Claude Code(또는 AGENTS.md를 읽는 다른 에이전트)가 이 문서를 읽고 단계적으로 구현하는 것을 목표로 한다.

> **이 문서의 위치:** 이 계획서는 빌드 지침이다. 구현이 끝나면 이 파일은 보관용이며, 실제 운영 규칙은 `AGENTS.md`에 들어간다.

---

## 0. 배경과 설계 원칙 (왜 이렇게 만드는가)

이 위키는 [LLM Wiki 패턴](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f)을 기술 문서 도메인에 특화한 것이다. 일반적인 RAG처럼 매 쿼리마다 원문을 재검색하는 대신, LLM이 핵심을 추려 **종합한 영속적 위키**를 유지한다.

이 도메인에 패턴을 적용할 때의 핵심 통찰:

- **버전 핀이 패턴을 정당화한다.** 라이브러리 문서는 본래 가변적이지만, 프로덕션에서 특정 버전(예: Spring Boot 3.2)을 핀으로 고정하면 그 버전의 명세는 사실상 불변(immutable)이 된다. 불변 소스에 대한 종합은 캐싱 가치가 있다.
- **이 위키는 원문의 사본이 아니다.** context7/공식 docs를 그대로 복사하면 항상 열등한 사본이 된다. 반드시 **"내 프로젝트가 쓰는 것 중심으로 추린 종합본"**이어야 하며, 이것이 원문에 없는 고유 가치다.
- **진실원천 우선순위:** 프로젝트가 핀 박은 버전에 대해서는 **wiki가 절대 우선**한다. wiki에 없을 때만 라이브 조회(context7/web)한다.
- **도메인마다 변화 양상이 다르다.** 안정 프레임워크/빠른 생태계/상호작용 중심 — 이 차이를 `volatility` 메타데이터로 흡수하고, lint가 도메인별로 다르게 작동한다.

### 명시적으로 제외한 것 (구현하지 말 것)

- **`log.md` 없음.** 작업 이력은 git log + 각 페이지 frontmatter(`last_verified`, `verified_by`)로 대체한다. 별도 로그 파일은 멀티 에이전트 환경에서 append 충돌만 일으킨다.
- **원문 통째 복사 없음.** 하위기능 md는 항상 종합본이며 `coverage: partial`을 명시한다.
- **모든 의존성 미러링 없음.** 수집은 사용자가 요청한 기술/기능에 한해서만 일어난다 (큐레이션 원칙).

---

## 1. 디렉토리 구조

```
tech-wiki/                          # 코드 프로젝트와 분리된 독립 git 레포
  AGENTS.md                         # 수집·검색·lint 워크플로우 정본 (정식 운영 규칙)
  CLAUDE.md                         # @AGENTS.md import만 하는 얇은 포인터
  index.md                          # 전체 기술/기능 카탈로그
  .gitignore
  spring/
    overview.md                     # tracked_versions 명시
    spring-batch/
      overview.md
      changelog.md                  # ## [버전] 헤더로 섹션화 (필수)
      spring-batch-reader.md        # 종합본, applies_to_version 박힘
      spring-batch-writer.md
    spring-ai/
      overview.md
      changelog.md
      ...
  langchain/                        # volatility: fast
    overview.md
    ...
  k8s/                              # volatility: interaction
    overview.md
    ...
  .agents/                          # 벤더 중립 경로 (Claude Code·Codex·Cursor 공통 발견)
    skills/
      wiki-ingest/SKILL.md          # 수집 skill
      wiki-search/SKILL.md          # 검색 skill (읽기 전용)
      wiki-lint/SKILL.md            # lint skill (도메인별 분기)
```

**계층 의미:**
- `기술명/` (spring, langchain, k8s) — 최상위 entity
- `기술명/기능/` (spring-batch, spring-ai) — 하위 entity
- `기술명/기능/overview.md` — 해당 기능의 요약 + 참조
- `기술명/기능/changelog.md` — 버전축 (불변 누적, 시간순)
- `기술명/기능/하위기능.md` — 기능축 (현재 상태 종합, 가변)

---

## 2. Frontmatter 스펙 (엄격히 고정)

멀티 에이전트가 번갈아 써도 일관되도록 **키 이름과 포맷을 아래로 고정**한다. 다른 키 이름이나 날짜 포맷을 쓰지 말 것.

### 2.1 `기술명/overview.md`

```yaml
---
tech: spring
volatility: stable                  # stable | fast | interaction
tracked_versions: ["3.2", "3.4"]    # 내가 추적 중인(=프로젝트가 핀 박은) 버전들
last_verified: 2026-06-22           # ISO 8601 (YYYY-MM-DD)
---
```

### 2.2 하위기능 md (예: `spring-batch-reader.md`)

```yaml
---
tech: spring-batch
parent: spring
volatility: stable                  # 상위 기술의 값을 상속하되 다르면 덮어씀
applies_to_version: "5.1"           # 이 종합이 관찰한 기준 버전 (필수)
synthesized: true                   # 원문 아님, 종합본이라는 명시 (항상 true)
coverage: partial                   # partial | full — 의도적 부분 종합 여부
source: context7:/spring-projects/spring-batch   # 또는 공식 docs URL
last_verified: 2026-06-22
verified_by: claude-code            # 멀티 에이전트 추적: 어느 에이전트가 검증했나
---
```

**`coverage: partial`의 의미:** LLM이 이 페이지를 읽을 때 "완전하지 않을 수 있으니 버전 특정·세부 동작은 원문 확인"이라는 신호. 종합을 택한 이상 누락은 의도된 트레이드오프이며, 그 사실을 페이지가 스스로 선언한다.

### 2.3 `volatility` 값의 의미

| 값 | 도메인 예시 | 변화 양상 | lint 초점 |
|---|---|---|---|
| `stable` | spring, db 엔진 | 핀 버전 후 거의 불변 | 구조 검증 (누락/orphan/정합성), 저빈도 |
| `fast` | langchain 생태계 | 핀해도 생태계가 빠르게 재편 | stale 탐지 (last_verified 경과 + upstream 재확인), 고빈도 |
| `interaction` | k8s, db 튜닝 | 버전보다 설정 간 맞물림이 핵심 | 페이지 간 모순/cross-ref 검사 |

---

## 3. changelog.md 포맷 (필수 규칙)

검색 skill이 핀 버전 섹션만 정확히 떼어 컨텍스트 오염을 막을 수 있도록, **반드시 `## [버전]` 헤더로 섹션화**한다.

```markdown
# spring-batch changelog

## [5.2]
- (이 버전에서 바뀐 핵심만 종합)

## [5.1]
- ...

## [5.0]
- ...
```

이 포맷이면 `grep -A 20 '## \[5.1\]' changelog.md` 같은 방식으로 특정 버전 섹션만 추출 가능하다. **누적 changelog에서 LLM이 엉뚱한 버전 줄을 집어 핀 버전에 잘못 적용하는 사고를 막는 것이 이 규칙의 목적이다.**

---

## 4. 산출물별 구현 지침

### 4.1 AGENTS.md (정본)

수집/검색/lint 운영 규칙을 명문화한다. 반드시 포함할 내용:

1. **위키의 목적과 3-레이어 원칙** (raw 원문 / 종합 wiki / schema)
2. **진실원천 우선순위 규칙** — "프로젝트 핀 버전에 대해서는 wiki 최우선, 없으면 라이브 조회"를 1순위 규칙으로 명시
3. **frontmatter 템플릿** (위 2장 그대로, 코드블록으로 박아 강제)
4. **changelog 포맷 규칙** (위 3장)
5. **수집 시 종합 원칙** — "원문 복사 금지, 프로젝트가 쓰는 것 중심으로 추려서 종합, coverage 명시"
6. **세 skill의 역할 구분** — 수집은 쓰기, 검색은 읽기 전용, lint는 검사+제안
7. **멀티 에이전트 규칙** — 작업 시작 전 `git status`/`git log -5` 확인, frontmatter `verified_by` 갱신

> 도구 의존성은 **능력 단위로** 적을 것. "context7을 써라"가 아니라 "문서 MCP가 있으면 우선, 없으면 web search, 그래도 안 되면 공식 docs fetch" 식으로. 에이전트마다 붙은 MCP가 다르므로.

### 4.2 CLAUDE.md (포인터)

Claude Code는 현재 AGENTS.md를 네이티브로 읽지 않으므로, `@AGENTS.md` import 한 줄 + Claude 전용 규칙(있으면)만 둔다.

```markdown
# Claude Code 지침

이 위키의 운영 규칙은 @AGENTS.md 를 따른다.

(Claude Code 전용 규칙이 있으면 여기에 추가)
```

### 4.3 수집 skill (`wiki-ingest`)

**역할:** 사용자가 특정 기술/버전 수집을 요청하거나 context7 문서를 넘기면, 핵심을 추려 종합하고 적절한 위치에 파일을 쓴다.

플로우:
1. 대상 기술/기능/버전 식별
2. 소스 확보: 사용자가 넘긴 문서 또는 context7/web에서 조회
3. **종합** — 프로젝트가 쓰는 것 중심으로 핵심 추출 (원문 복사 금지)
4. 파일 쓰기/갱신:
   - 하위기능 md (frontmatter 박아서)
   - changelog.md 해당 버전 섹션 추가/갱신
   - 상위 overview.md의 `tracked_versions` 갱신
   - index.md 갱신
5. 사용자에게 무엇을 종합했고 무엇을 누락했는지(coverage) 보고

### 4.4 검색 skill (`wiki-search`) — **읽기 전용**

**역할:** 개발 중 LLM이 기술 명세를 참고할 때 호출. 절대 wiki를 변경하지 않는다.

```
0. fast-path: 질문이 버전 무관한 기초(for문, 표준 어노테이션)인가?
   → wiki 패스, 모델 지식으로 답 (인덱스 읽기 세금 회피)
1. 대상 기술/기능 식별 → 프로젝트 핀 버전 확인 (build.gradle, requirements.txt 등)
2. wiki 조회:
   a. 하위기능 md의 applies_to_version이 핀 버전과 일치 → 사용 (최우선)
   b. changelog.md에서 핀 버전 ## [x.x] 섹션만 추출
3. wiki에 해당 버전 정보 없음:
   → 라이브 조회(context7/web)로 답하고,
   → 사용자에게 "wiki에 없어 라이브로 답함. 수집할까요?" 제안 (직접 쓰지 않음)
```

핵심: **2-b에서 핀 버전 섹션만 추출**할 것. 누적 changelog 전체를 컨텍스트에 넣으면 엉뚱한 버전 적용 사고가 난다.

#### 검색 백엔드는 교체 가능한 레이어 (Phase 1 → Phase 2)

검색 skill의 **로직(위 0~3단계)은 백엔드와 분리**해서 작성한다. "어느 페이지를 봐야 하나"(페이지 발견)와 "그 페이지에서 핀 버전 섹션 추출"을 내부적으로 나누고, 발견 방식만 백엔드로 추상화한다. 그래야 위키가 커졌을 때 skill 로직을 건드리지 않고 백엔드만 교체할 수 있다.

**Phase 1 — index.md + grep (지금, 기본값):**
- 페이지 발견: index.md를 읽어 관련 기술/기능 페이지를 찾는다.
- 섹션 추출: `grep -A N '## \[버전\]'` 같은 결정론적 탐색으로 핀 버전 섹션만 떼온다.
- 수십~수백 페이지 규모에서는 이게 가장 정확하고 인프라 비용이 0이다.

**Phase 2 — qmd 도입 (페이지 수가 수백 개를 넘어 index.md/grep으로 "어느 페이지를 봐야 할지" 찾는 게 부정확해질 때):**
- [qmd](https://github.com/tobi/qmd)를 collection으로 붙인다. Claude Code는 `claude plugin marketplace add tobi/qmd` → `claude plugin install qmd@qmd`로 설치.
- **단, 하이브리드로만 쓴다:** 벡터/의미 검색은 **페이지 발견**에만 사용하고, 발견한 페이지 안에서 **핀 버전 섹션 추출은 여전히 grep**으로 한다.
- 이유: qmd의 의미 검색은 5.1과 5.2 섹션을 "비슷하다"며 둘 다 끌어올려 **버전 오염을 재발**시킬 수 있다. 발견은 의미 검색, 추출은 결정론 — 각자 잘하는 데만 쓴다.
- **한국어 주의:** 위키에 한국어 종합 내용이 섞이면 기본 embeddinggemma-300M(영어 최적화)은 CJK 커버리지가 약하다. `QMD_EMBED_MODEL`을 Qwen3-Embedding 계열로 교체하고 `qmd embed -f`로 재임베딩할 것.

Phase 2 전환은 **구축 시점에 하지 않는다.** 지금은 Phase 1으로 충분하며, 이 단락은 미래 전환 시 같은 논의를 반복하지 않기 위한 기록이다.

### 4.5 lint skill (`wiki-lint`) — **도메인 타입별 분기**

페이지의 `volatility`를 읽어 검사 종류를 분기한다.

```
volatility == stable:
  - coverage: partial인데 핵심 누락 없는지 점검
  - orphan 페이지(inbound 링크 없음) 탐지
  - overview의 tracked_versions ↔ 실제 changelog 섹션 정합성
  → 저빈도 실행

volatility == fast:
  - last_verified 경과 기간 체크 (fast는 허용 기간 짧게)
  - upstream 재확인 → deprecated된 패턴이 페이지에 남아있는지
  → 고빈도 실행

volatility == interaction:
  - 페이지 간 모순 탐지 (예: 메모리 설정 페이지 vs GC 튜닝 페이지가 상충)
  - cross-reference 누락 점검
  → 콘텐츠 추가 시마다 실행
```

lint는 문제를 **보고하고 수정/추가를 제안**하되, 사람 확인 없이 대규모 변경을 하지 않는다.

---

## 5. 구현 순서 (Claude Code 실행 단계)

1. **레포 초기화** — `tech-wiki/` 디렉토리, git init, .gitignore
2. **AGENTS.md 작성** — 위 4.1의 모든 항목 포함. 이게 가장 중요한 산출물.
3. **CLAUDE.md 작성** — @AGENTS.md import 포인터
4. **index.md 골격** — 빈 카탈로그 + 카테고리 헤더
5. **세 skill 작성** — ingest, search, lint (.agents/skills/ 하위, 벤더 중립 경로)
6. **시드 수집 (확정: `langchain/core`)** — 실제 쓰는 기술 하나를 ingest로 처리해 구조가 end-to-end로 도는지 검증.
   - 대상: `langchain` / `core`(=langchain-core), 하나만. `volatility: fast`(§4.3 표).
   - 버전: 핀 `1.3.10` → 마이너 정규화 **`1.3`**. 파일명·`applies_to_version`·changelog 섹션·`tracked_versions` 모두 `1.3`.
   - 소스: **context7**(문서 MCP 우선 경로, §3). `source: context7:/...` 로 기록. *(context7 준비 후 진행 — 준비 전엔 실행하지 않음.)*
   - 하위기능 선정: **context7의 langchain-core 1.3 문서를 먼저 본 뒤 1~2개를 제안하고 확인받고** 진행. ingest 5단계 순서(a→b→c→d, index 마지막, 전부 성공 후 단일 commit) 준수.
   - **단계적 추가로 링크 규칙 검증:** 먼저 하위기능 1개(예: `runnables`)로 시드 → 검증(7번)이 통과하면 → 2번째(예: `messages`)를 추가해 **overview.md 링크 목록이 갱신되는지**까지 확인 (ingest의 overview 링크 규칙을 완전 검증).
7. **검증 (파일 생성에서 멈추지 말 것 — ingest→search→lint 한 바퀴를 실증)**
   - **search 검증:** "langchain-core 1.3에서 \<수집한 하위기능\>이 어떻게 동작해?" 질의로 — (a) 마이너 정규화 조회가 `<하위기능>-1.3.md`를 **직접 히트**하는지, (b) 위키에 있으므로 **fast-path가 적용되지 않고 2단계 조회로** 가는지 확인.
   - **lint 검증:** 방금 만든 페이지에 lint 실행 — (a) **갓 생성한 하위기능 md가 orphan으로 안 잡히는지**(overview.md 링크 목록 기준이 실제 작동하는지 — *핵심 테스트*), (b) fast 페이지 우선순위 보고가 위양성 없이 도는지 확인.
8. **관찰 포인트 (규칙 변경 아님): langchain 패치 단위 거칢** — 마이너 정규화(1.3.10→1.3)는 전역 확정 규칙이라 이번에 바꾸지 않는다. 다만 langchain은 fast 도메인이라 stable(Spring)과 달리 **패치 단위에서도 breaking이 잦을 수 있다**(1.3.2 vs 1.3.10이 다르게 동작하는데 둘 다 `1.3`으로 묶이는 한계). 시드를 돌리며 이 거칢이 실제로 체감되는지 **관찰만** 하고, 종합 중 특정 패치에 묶인 동작이 보이면 **보고에 메모로 남긴다**. (fast 도메인 예외가 필요한지 판단할 근거 수집 목적.)

각 단계 후 사용자에게 결과를 보여주고 확인받은 뒤 다음으로 진행할 것 (한 번에 전부 만들지 말 것).

---

## 6. 확정된 설계 결정 요약 (논쟁 종료된 항목 — 재논의 불필요)

- 버전 핀 도메인에서는 changelog 캐싱이 정당하다 (불변 소스).
- 하위기능 md는 **종합본**이다 (원문 복사 아님). 누락은 의도된 트레이드오프이며 `coverage`로 선언한다.
- 진실원천 충돌: **핀 버전은 wiki 우선, 없으면 라이브**.
- **log.md 제거** — git + frontmatter로 대체.
- **lint 유지·강화** — `volatility`로 도메인별 분기.
- frontmatter 키/포맷은 고정 — 멀티 에이전트 일관성을 위해.
- 수집/검색 skill 분리 — 검색은 읽기 전용으로 못 박아 의도치 않은 변경 방지.
- **검색 백엔드는 단계적** — Phase 1은 index.md + grep(지금), Phase 2는 qmd 하이브리드(페이지 수 임계 도달 시, 발견만 의미검색·추출은 grep 유지). 구축 시점엔 Phase 1만.