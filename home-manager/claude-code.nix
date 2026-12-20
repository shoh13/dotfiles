# Claude Code CLI（Anthropic の公式ネイティブ版）。
# nixpkgs にも `pkgs.claude-code` はあるが、ラッパーで自動更新が無効化されるため
# `flake.lock` を頻繁に更新しないとすぐ古くなる。
# Orca（orca.nix）と同様に、Nix は「未導入時だけ公式インストーラで入れる」ことを保証し、
# 以降のバージョン更新は Claude Code 自身の自動更新に任せる方針とする。
# PATH（~/.local/bin）は shell.nix の home.sessionPath で設定済み。
{
  config,
  pkgs,
  lib,
  ...
}:
let
  installClaudeCode = pkgs.writeShellScript "install-claude-code" ''
    set -u
    bin="$HOME/.local/bin/claude"
    url="https://claude.ai/install.sh"

    warn() { echo "warning: installClaudeCode: $*" >&2; }

    [ -x "$bin" ] && exit 0

    tmp=$(mktemp -d "''${TMPDIR:-/tmp}/install-claude-code.XXXXXX") || {
      warn "一時ディレクトリを作れなかった。Claude Code のインストールを飛ばす"
      exit 0
    }
    cleanup() {
      rm -rf "$tmp"
    }
    trap cleanup EXIT

    echo "Claude Code が $bin に無いので公式インストーラから入れる"
    if ! /usr/bin/curl -fsSL --retry 2 --connect-timeout 30 --max-time 300 -o "$tmp/install.sh" "$url"; then
      warn "インストーラのダウンロードに失敗した（''${url}）。Claude Code のインストールを飛ばす"
      exit 0
    fi

    # 公式スクリプトは curl / shasum 等に加え、あれば jq・zstd を使って高速展開する
    if ! PATH="${
      lib.makeBinPath [
        pkgs.jq
        pkgs.zstd
      ]
    }:/usr/bin:/bin:$PATH" /bin/bash "$tmp/install.sh"; then
      warn "公式インストーラの実行に失敗した。Claude Code のインストールを飛ばす"
      exit 0
    fi

    echo "Claude Code を $bin に入れた"
  '';
in
{
  # Nix はインストール済みかどうかだけを保証し、バージョンは固定しない。
  home.activation.installClaudeCode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${installClaudeCode} || echo "warning: installClaudeCode が失敗したが続行する" >&2
  '';

  # PreToolUse(Bash) の curl ガードフック。
  # 手元から直接編集できるように mkOutOfStoreSymlink で ~/dotfiles 配下の実ファイルへ
  # 接続し、実行権限（0755）は git 追跡される実ファイル側で維持する。
  home.file.".claude/hooks/curl-guard.sh".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/home-manager/claude/hooks/curl-guard.sh";
}
