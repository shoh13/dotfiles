#!/bin/bash
# PreToolUse(Bash) フック。curl は、Notion のスキルアップロード用 S3 への PUT だけを通す。
# それ以外の curl は拒否する（以前の deny ルール Bash(curl *) の代わり）。

cmd=$(jq -r '.tool_input.command // ""')
# 行末の \ と改行をつなぐ
flat=$(printf '%s' "$cmd" | perl -0pe 's/\\\n/ /g; s/\n/ ; /g')

# curl を呼んでいなければ何もしない
if ! printf '%s' "$flat" | grep -Eq '(^|[;&|(`]|\$\()[[:space:]]*(sudo[[:space:]]+|command[[:space:]]+|env[[:space:]]+)?curl([[:space:]]|$)'; then
  exit 0
fi

decide() {
  jq -n --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: $d, permissionDecisionReason: $r}}'
  exit 0
}

S3='https://s3\.us-west-2\.amazonaws\.com/temporary\.notion-static\.com/skill-uploads/'
# 単一の curl だけ。オプションの値は '...' か空白を含まない語。最後の引数が S3 の URL。
ALLOWED="^curl( +-[-A-Za-z]+( +'[^']*'| +[^-' ][^ ']*)?)* +'${S3}[^' ]+'$"

if printf '%s' "$flat" | grep -Eq "$ALLOWED" \
  && printf '%s' "$flat" | grep -Eq -- "-X +PUT( |$)" \
  && printf '%s' "$flat" | grep -Eq -- "--data-binary +@[^ ']+\.tar\.gz( |$)" \
  && ! printf '%s' "$flat" | grep -Eq -- "(^| )(-T|--upload-file|-K|--config|-d|--data|-F|--form)( |$)" \
  && [ "$(printf '%s' "$flat" | grep -Eo 'https?://' | wc -l | tr -d ' ')" = 1 ]; then
  decide allow "Notion のスキルアップロード用 S3 への PUT"
fi

decide deny "curl は Notion のスキルアップロード用 S3 への PUT 以外は禁止（~/.claude/hooks/curl-guard.sh）"
