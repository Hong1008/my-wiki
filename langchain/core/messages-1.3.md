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

# langchain-core: Messages (1.3)

> 종합본(synthesized). 프로젝트가 실제로 쓰는 것 중심. 전체 API 미러링 아님. 세부는 원문(context7) 확인.
>
> **버전 메모(8단계 관찰):** `1.3`은 langchain 메타 기준. `content_blocks`는 **langchain v1에서 표준화**된 축이라 v0과 동작이 다르다(아래 마이그레이션 항목) — 패치보다 메이저(v0→v1) 경계가 큰 변화이므로, v0 코드와 섞일 때 특히 주의.

## 메시지 타입

`langchain_core.messages`의 핵심 타입(=v1에서 `langchain.messages`로 re-export):

| 타입 | 역할 |
|---|---|
| `SystemMessage` | 시스템 지시 |
| `HumanMessage` | 사용자 입력 |
| `AIMessage` | 모델 응답 |
| `ToolMessage` | 툴 실행 결과 |

```python
from langchain.messages import SystemMessage, HumanMessage   # 원천은 langchain_core.messages

messages = [
    SystemMessage(content="You are a helpful AI assistant."),
    HumanMessage(content="What is LCEL?"),
]
ai_msg = model.invoke(messages)   # AIMessage 반환
```

## content vs content_blocks (v1 표준화)

- `content` — 문자열 또는 provider-native 구조(예전 방식, provider마다 형태 다름).
- **`content_blocks`** — v1에서 도입된 **표준 블록 배열**. provider 차이를 흡수해 `type`으로 분기한다(`text`, `image`, `reasoning` 등).

```python
# v1: 표준 content_blocks 로 멀티모달 구성
msg = HumanMessage(content_blocks=[
    {"type": "text",  "text": "Describe this image."},
    {"type": "image", "url": "https://example.com/image.jpg"},
])

# 응답 읽기: 표준 블록으로 분기 (provider 무관)
for block in ai_msg.content_blocks:
    if block["type"] == "text":
        print(block["text"])
    elif block["type"] == "reasoning":
        print(block["reasoning"])
```

## AIMessage 자주 쓰는 필드

- `.text` — 텍스트만 빠르게 꺼낼 때.
- `.content_blocks` — 표준 블록 순회.
- `.tool_calls` — 모델이 요청한 툴 호출 목록(있으면). 에이전트/툴 루프의 핵심.

## 누락(coverage: partial)

의도적 제외 — 필요 시 원문 확인: `trim_messages`/`filter_messages`/`merge_message_runs` 유틸, `AIMessageChunk` 스트리밍 누적, `usage_metadata`/`response_metadata`, 프롬프트 템플릿과의 결합 상세, provider-native `content` 변환 규칙 전체.
