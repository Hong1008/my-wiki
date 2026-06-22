# #!/usr/bin/env bash
# #
# # install.sh — my-wiki 스킬을 에이전트 스킬 경로에 심볼릭 링크로 설치한다.
# #
# # 정본은 이 위키 레포(<WIKI>/.agents/skills/)에 그대로 두고,
# # 각 에이전트의 스킬 경로에는 링크만 건다. 정본 단일성 유지 + 표준 발견.
# #
# # 사용법:
# #   ./install.sh [-w <위키경로>] [-a <에이전트>] [-u] [-h]
# #
# # 옵션:
# #   -w <경로>     위키 레포 루트 (기본: ~/my-wiki)
# #   -a <에이전트> 설치 대상: claude | antigravity | agent | all (기본: all)
# #   -u            설치 해제 (링크 제거)
# #   -h            도움말
# #
# # 예:
# #   ./install.sh                          # ~/my-wiki 를 claude+antigravity 둘 다에 설치
# #   ./install.sh -w ~/dev/my-wiki         # 위키 경로 지정
# #   ./install.sh -a claude                # claude 경로에만 설치
# #   ./install.sh -u                       # 설치 해제

# set -euo pipefail

# # ----- 기본값 -----
# WIKI_ROOT="${HOME}/my-wiki"
# AGENT="all"
# UNINSTALL=0

# # 설치할 세 스킬
# SKILLS=(wiki-ingest wiki-search wiki-lint)

# # 에이전트별 스킬 디렉토리
# #   claude      → ~/.claude/skills
# #   antigravity → ~/.agent/skills  (벤더 중립 표준 경로를 따름)
# CLAUDE_DIR="${HOME}/.claude/skills"
# ANTIGRAVITY_DIR="${HOME}/.gemini/config/skills"
# AGENTS_DIR="${HOME}/.agent/skills"

# usage() {
#   sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
#   exit "${1:-0}"
# }

# # ----- 옵션 파싱 -----
# while getopts "w:a:uh" opt; do
#   case "$opt" in
#     w) WIKI_ROOT="$OPTARG" ;;
#     a) AGENT="$OPTARG" ;;
#     u) UNINSTALL=1 ;;
#     h) usage 0 ;;
#     *) usage 1 ;;
#   esac
# done

# # ~ 확장 (사용자가 따옴표로 넘긴 경우 대비)
# WIKI_ROOT="${WIKI_ROOT/#\~/$HOME}"

# # ----- 검증 -----
# case "$AGENT" in
#   claude|antigravity|agent|all) ;;
#   *) echo "에러: -a 는 claude | antigravity | agent | all 중 하나여야 합니다 (받은 값: $AGENT)" >&2; exit 1 ;;
# esac

# SKILL_SRC="${WIKI_ROOT}/.agents/skills"

# if [[ "$UNINSTALL" -eq 0 ]]; then
#   # 설치 시에는 정본 스킬이 실제로 있는지 확인
#   if [[ ! -d "$SKILL_SRC" ]]; then
#     echo "에러: 위키 스킬 디렉토리를 찾을 수 없습니다: $SKILL_SRC" >&2
#     echo "      -w 로 올바른 위키 경로를 지정하세요." >&2
#     exit 1
#   fi
#   for s in "${SKILLS[@]}"; do
#     if [[ ! -d "${SKILL_SRC}/${s}" ]]; then
#       echo "에러: 정본 스킬 누락: ${SKILL_SRC}/${s}" >&2
#       exit 1
#     fi
#   done
# fi

# # ----- 대상 경로 목록 구성 -----
# TARGETS=()
# if [[ "$AGENT" == "claude" || "$AGENT" == "all" ]]; then
#   TARGETS+=("$CLAUDE_DIR")
# fi
# if [[ "$AGENT" == "antigravity" || "$AGENT" == "all" ]]; then
#   TARGETS+=("$ANTIGRAVITY_DIR")
# fi
# if [[ "$AGENT" == "agent" || "$AGENT" == "all" ]]; then
#   TARGETS+=("$AGENTS_DIR")
# fi

# # ----- 링크/해제 한 건 처리 (재실행 안전) -----
# link_one() {
#   local src="$1" dst="$2" name="$3"

#   if [[ "$UNINSTALL" -eq 1 ]]; then
#     if [[ -L "$dst" ]]; then
#       rm "$dst"
#       echo "  제거: $dst"
#     elif [[ -e "$dst" ]]; then
#       echo "  건너뜀(심링크 아님, 보존): $dst" >&2
#     fi
#     return
#   fi

#   # 설치
#   if [[ -L "$dst" ]]; then
#     # 이미 심링크 → 갱신 (다른 위키를 가리키고 있을 수 있음)
#     ln -sfn "$src" "$dst"
#     echo "  갱신: $dst -> $src"
#   elif [[ -e "$dst" ]]; then
#     # 실제 파일/디렉토리가 자리를 차지 → 절대 덮지 않음
#     echo "  경고: 실제 파일이 있어 건너뜀(덮지 않음): $dst" >&2
#     echo "        수동으로 정리 후 재실행하세요." >&2
#   else
#     ln -s "$src" "$dst"
#     echo "  설치: $dst -> $src"
#   fi
# }

# # ----- 실행 -----
# ACTION_WORD=$([[ "$UNINSTALL" -eq 1 ]] && echo "설치 해제" || echo "설치")
# echo "[my-wiki 스킬 ${ACTION_WORD}]"
# echo "  위키: $WIKI_ROOT"
# echo "  대상: ${TARGETS[*]}"
# echo

# for dir in "${TARGETS[@]}"; do
#   if [[ "$UNINSTALL" -eq 0 ]]; then
#     mkdir -p "$dir"
#   fi
#   echo "→ $dir"
#   for s in "${SKILLS[@]}"; do
#     link_one "${SKILL_SRC}/${s}" "${dir}/${s}" "$s"
#   done
#   echo
# done

# echo "완료."
# if [[ "$UNINSTALL" -eq 0 ]]; then
#   echo "확인: 에이전트를 재시작하면 wiki-ingest / wiki-search / wiki-lint 가 발견됩니다."
# fi


#!/usr/bin/env bash
#
# install.sh — my-wiki 스킬을 에이전트 스킬 경로에 심볼릭 링크로 설치한다.
#
# 정본은 이 위키 레포(<WIKI>/.agents/skills/)에 그대로 두고,
# 각 에이전트의 스킬 경로에는 링크만 건다. 정본 단일성 유지 + 표준 발견.
#
# 사용법:
#   ./install.sh [-w <위키경로>] [-a <에이전트>] [-u] [-h]
#
# 옵션:
#   -w <경로>     위키 레포 루트 (기본: ~/my-wiki)
#   -a <에이전트> 설치 대상: claude | antigravity | agent | all (기본: all)
#   -u            설치 해제 (링크 제거)
#   -h            도움말
#
# 예:
#   ./install.sh                          # ~/my-wiki 를 claude+antigravity 둘 다에 설치
#   ./install.sh -w ~/dev/my-wiki         # 위키 경로 지정
#   ./install.sh -a claude                # claude 경로에만 설치
#   ./install.sh -u                       # 설치 해제

set -euo pipefail

# ----- 기본값 -----
WIKI_ROOT="${HOME}/my-wiki"
AGENT="all"
UNINSTALL=0

# 설치할 세 스킬
SKILLS=(wiki-ingest wiki-search wiki-lint)

# 에이전트별 스킬 디렉토리
#   claude      → ~/.claude/skills
#   antigravity → ~/.gemini/config/skills
#   agent       → ~/.agent/skills
CLAUDE_DIR="${HOME}/.claude/skills"
ANTIGRAVITY_DIR="${HOME}/.gemini/config/skills"
AGENTS_DIR="${HOME}/.agent/skills"

usage() {
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

# ----- 옵션 파싱 -----
while getopts "w:a:uh" opt; do
  case "$opt" in
    w) WIKI_ROOT="$OPTARG" ;;
    a) AGENT="$OPTARG" ;;
    u) UNINSTALL=1 ;;
    h) usage 0 ;;
    *) usage 1 ;;
  esac
done

# ~ 확장 (사용자가 따옴표로 넘긴 경우 대비)
WIKI_ROOT="${WIKI_ROOT/#\~/$HOME}"

# ----- 검증 -----
case "$AGENT" in
  claude|antigravity|all) ;;
  *) echo "에러: -a 는 claude | antigravity | all 중 하나여야 합니다 (받은 값: $AGENT)" >&2; exit 1 ;;
esac

SKILL_SRC="${WIKI_ROOT}/.agents/skills"

# 스킬이 위키 데이터 위치를 알아내기 위해 읽는 경로 기록 파일.
# 설치 시 위키 루트를 여기에 기록하고, 해제 시 제거한다.
ROOT_CONFIG="${HOME}/.config/my-wiki/root"

if [[ "$UNINSTALL" -eq 0 ]]; then
  # 설치 시에는 정본 스킬이 실제로 있는지 확인
  if [[ ! -d "$SKILL_SRC" ]]; then
    echo "에러: 위키 스킬 디렉토리를 찾을 수 없습니다: $SKILL_SRC" >&2
    echo "      -w 로 올바른 위키 경로를 지정하세요." >&2
    exit 1
  fi
  for s in "${SKILLS[@]}"; do
    if [[ ! -d "${SKILL_SRC}/${s}" ]]; then
      echo "에러: 정본 스킬 누락: ${SKILL_SRC}/${s}" >&2
      exit 1
    fi
  done
fi

# ----- 대상 경로 목록 구성 -----
TARGETS=()
if [[ "$AGENT" == "claude" || "$AGENT" == "all" ]]; then
  TARGETS+=("$CLAUDE_DIR")
fi
if [[ "$AGENT" == "antigravity" || "$AGENT" == "all" ]]; then
  TARGETS+=("$ANTIGRAVITY_DIR")
fi
if [[ "$AGENT" == "agent" || "$AGENT" == "all" ]]; then
  TARGETS+=("$AGENTS_DIR")
fi

# ----- 링크/해제 한 건 처리 (재실행 안전) -----
link_one() {
  local src="$1" dst="$2" name="$3"

  if [[ "$UNINSTALL" -eq 1 ]]; then
    if [[ -L "$dst" ]]; then
      rm "$dst"
      echo "  제거: $dst"
    elif [[ -e "$dst" ]]; then
      echo "  건너뜀(심링크 아님, 보존): $dst" >&2
    fi
    return
  fi

  # 설치
  if [[ -L "$dst" ]]; then
    # 이미 심링크 → 갱신 (다른 위키를 가리키고 있을 수 있음)
    ln -sfn "$src" "$dst"
    echo "  갱신: $dst -> $src"
  elif [[ -e "$dst" ]]; then
    # 실제 파일/디렉토리가 자리를 차지 → 절대 덮지 않음
    echo "  경고: 실제 파일이 있어 건너뜀(덮지 않음): $dst" >&2
    echo "        수동으로 정리 후 재실행하세요." >&2
  else
    ln -s "$src" "$dst"
    echo "  설치: $dst -> $src"
  fi
}

# ----- 실행 -----
ACTION_WORD=$([[ "$UNINSTALL" -eq 1 ]] && echo "설치 해제" || echo "설치")
echo "[my-wiki 스킬 ${ACTION_WORD}]"
echo "  위키: $WIKI_ROOT"
echo "  대상: ${TARGETS[*]}"
echo

for dir in "${TARGETS[@]}"; do
  if [[ "$UNINSTALL" -eq 0 ]]; then
    mkdir -p "$dir"
  fi
  echo "→ $dir"
  for s in "${SKILLS[@]}"; do
    link_one "${SKILL_SRC}/${s}" "${dir}/${s}" "$s"
  done
  echo
done

echo "완료."
if [[ "$UNINSTALL" -eq 0 ]]; then
  # 위키 루트를 기록 → 스킬이 외부 프로젝트에서 이 파일을 읽어 위키 위치를 안다 (절대 경로로 저장)
  ABS_WIKI_ROOT="$(cd "$WIKI_ROOT" && pwd)"
  mkdir -p "$(dirname "$ROOT_CONFIG")"
  printf '%s\n' "$ABS_WIKI_ROOT" > "$ROOT_CONFIG"
  echo "위키 경로 기록: $ROOT_CONFIG -> $ABS_WIKI_ROOT"
  echo "확인: 에이전트를 재시작하면 wiki-ingest / wiki-search / wiki-lint 가 발견됩니다."
else
  # 해제 시 경로 기록 제거 (있으면)
  if [[ -f "$ROOT_CONFIG" ]]; then
    rm "$ROOT_CONFIG"
    echo "위키 경로 기록 제거: $ROOT_CONFIG"
  fi
fi