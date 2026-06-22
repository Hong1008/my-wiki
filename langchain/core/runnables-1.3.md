---
tech: langchain-core
parent: langchain
volatility: fast
applies_to_version: "1.3"
synthesized: true
coverage: partial
source: context7:/websites/langchain_oss
last_verified: 2026-06-22
verified_by: claude-code
---

# langchain-core: Runnables (1.3)

> 종합본(synthesized). 프로젝트가 실제로 쓰는 것 중심으로 추렸으며 전체 API를 미러링하지 않는다. 버전 특정·세부 시그니처는 원문(context7) 확인.
>
> **버전 메모(8단계 관찰):** `1.3`은 **langchain 메타 패키지 기준**으로 박은 마이너다. `langchain_core` 패키지 자체 버전은 메타와 별개로 굴러가며, context7 문서도 "langchain v1" 릴리스 축으로 정리돼 있다. 아래 Runnable 메서드 집합은 v1.x에서 안정적이지만, fast 도메인 특성상 패치 단위 차이가 있을 수 있으니 동작이 미묘하면 핀 패치(`1.3.10`)의 원문을 확인할 것.

## Runnable이란

`langchain_core.runnables.Runnable`은 LangChain 컴포넌트(프롬프트, 챗 모델, 출력 파서, 리트리버 등)가 공유하는 **통일 실행 인터페이스**다. 같은 메서드 집합을 모두가 구현하므로 `|`로 합성할 수 있다.

## 핵심 메서드

| 메서드 | 용도 |
|---|---|
| `invoke(input, config?)` | 단건 동기 실행 |
| `ainvoke(input, config?)` | 단건 비동기 실행 |
| `stream(input, config?)` | 동기 스트리밍 (청크 이터레이터) |
| `astream(input, config?)` | 비동기 스트리밍 |
| `batch(inputs, config?)` | 다건 동기 실행 |
| `abatch(inputs, config?)` | 다건 비동기 실행 |

```python
response = chat.invoke(messages)
for chunk in chat.stream(messages):
    print(chunk.content, end="")
ai_msg = await chat.ainvoke(messages)
results = chat.batch([msgs_a, msgs_b])
```

## LCEL 합성 (`|` 파이프)

`|` 연산자로 Runnable들을 이어 `RunnableSequence`를 만든다. 앞 단계 출력이 뒤 단계 입력으로 흐른다.

```python
from langchain_core.output_parsers import StrOutputParser
from langchain_core.prompts import PromptTemplate

prompt = PromptTemplate.from_template("Tell me a joke about {topic}")
chain = prompt | llm | StrOutputParser()

chain.invoke({"topic": "bears"})          # 합성 결과도 Runnable → 동일 메서드 사용
await chain.ainvoke({"topic": "robots"})  # invoke/stream/batch 그대로 전파
```

- **`RunnableParallel`** — 여러 Runnable을 동시 실행해 dict로 묶음.
- **`RunnableLambda`** — 일반 함수를 Runnable로 감쌈.

## RunnableConfig

두 번째 인자 `config`로 실행 단위 설정(콜백, 태그, `run_id`, 동시성 등)을 전달한다. Python < 3.11 비동기 노드에서는 컨텍스트 전파를 위해 `config`를 **명시적으로 넘겨야** 한다.

```python
async def call_model(state, config):
    return await model.ainvoke([...], config)   # config 명시 전달
```

## 합성 헬퍼 (자주 쓰는 것만)

- `with_config(...)` — 기본 config 고정.
- `with_retry(...)` — 실패 시 재시도 래핑.
- `with_fallbacks([...])` — 실패 시 대체 Runnable로 폴백.

## 누락(coverage: partial)

다음은 의도적으로 제외했다 — 필요 시 원문 확인: 커스텀 Runnable 구현(`RunnableSerializable`/스키마), `astream_events`/`astream_log` 이벤트 스트리밍, `configurable_fields`/`configurable_alternatives`, 입출력 스키마(`input_schema`/`output_schema`) 상세.
