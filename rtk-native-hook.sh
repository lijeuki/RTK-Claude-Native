#!/usr/bin/env bash
# RTK PreToolUse hook — intercepts Read, Grep, Glob and returns compact RTK output.
# Exit 2 blocks the native tool; stdout becomes what Claude sees instead.

INPUT=$(cat)

read_json() {
  echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get($1,''))"
}

read_input_json() {
  echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin)['tool_input']; print(d.get($1,''))"
}

TOOL_NAME=$(read_json "'tool_name'")

case "$TOOL_NAME" in
  Read)
    FILE_PATH=$(read_input_json "'file_path'")
    [[ -z "$FILE_PATH" ]] && exit 0

    OFFSET=$(read_input_json "'offset'" 2>/dev/null || echo "")
    LIMIT=$(read_input_json "'limit'"  2>/dev/null || echo "")

    if [[ -n "$OFFSET" && "$OFFSET" != "None" && -n "$LIMIT" && "$LIMIT" != "None" ]]; then
      END_LINE=$(( OFFSET + LIMIT ))
      sed -n "${OFFSET},${END_LINE}p" "$FILE_PATH" 2>/dev/null || rtk read "$FILE_PATH"
    else
      rtk read "$FILE_PATH"
    fi
    exit 2
    ;;

  Grep)
    PATTERN=$(read_input_json "'pattern'")
    [[ -z "$PATTERN" ]] && exit 0

    SEARCH_PATH=$(read_input_json "'path'" 2>/dev/null || echo ".")
    [[ -z "$SEARCH_PATH" || "$SEARCH_PATH" == "None" ]] && SEARCH_PATH="."

    GLOB_FILTER=$(read_input_json "'glob'" 2>/dev/null || echo "")

    if [[ -n "$GLOB_FILTER" && "$GLOB_FILTER" != "None" ]]; then
      rtk grep "$PATTERN" "$SEARCH_PATH" --glob "$GLOB_FILTER"
    else
      rtk grep "$PATTERN" "$SEARCH_PATH"
    fi
    exit 2
    ;;

  Glob)
    PATTERN=$(read_input_json "'pattern'")
    [[ -z "$PATTERN" ]] && exit 0

    GLOB_PATH=$(read_input_json "'path'" 2>/dev/null || echo ".")
    [[ -z "$GLOB_PATH" || "$GLOB_PATH" == "None" ]] && GLOB_PATH="."

    # Convert **/*.ext glob → -name *.ext for rtk find
    FILENAME_PART="${PATTERN##**/}"
    if [[ "$FILENAME_PART" == "$PATTERN" ]]; then
      # No **/ prefix — use as-is
      rtk find "$GLOB_PATH" -name "$PATTERN"
    else
      rtk find "$GLOB_PATH" -name "$FILENAME_PART"
    fi
    exit 2
    ;;

  *)
    exit 0
    ;;
esac
