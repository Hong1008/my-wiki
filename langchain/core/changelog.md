# langchain-core changelog

> 버전 섹션은 마이너 단위로 끊는다. 버전은 langchain 메타 기준. 시간순(최신이 위), 불변 누적.

## [1.3]
- **Runnables:** Runnable 통일 인터페이스(`invoke`/`ainvoke`/`stream`/`astream`/`batch`/`abatch`) + LCEL `|` 합성(`RunnableSequence`/`RunnableParallel`/`RunnableLambda`)을 종합. langchain v1 축에서 안정.
- **Messages:** `SystemMessage`/`HumanMessage`/`AIMessage`/`ToolMessage` + v1 표준 `content_blocks`(provider 차이 흡수, `type` 분기), `AIMessage.tool_calls`/`.text` 종합.
- v1에서 `messages`·`tools` 등 다수 심볼이 `langchain.*`로 re-export됨(원천은 여전히 `langchain_core`). (관찰 메모: langchain_core 패키지 버전은 메타 1.3.x와 별개로 진행 — 패치 단위 차이 가능.)
