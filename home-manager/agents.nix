# 複数 AI エージェントで共有するグローバル指示ファイル、Claude 専用ルール、
# oboro スキル設定を管理する。
#
# ★すべて out-of-store symlink にする★
# AGENTS.md や oboro/config.toml（setup-oboro が更新）は dotfiles 外から直接編集される
# ことがあるため、読み取り専用の /nix/store への symlink ではなく、emacs.nix / nvim.nix と
# 同様に mkOutOfStoreSymlink で ~/dotfiles 配下の実ファイルへ接続する。
#
# ★初回切り替え時の注意★
# 既存の ~/.agents/AGENTS.md・~/.claude/CLAUDE.md・~/.claude/rules/claude-rules.md・
# ~/.codex/AGENTS.md・~/.gemini/config/AGENTS.md・~/.config/oboro/config.toml が残っていると衝突するため、
# 事前に退避してから switch する。
{ config, ... }:
let
  dotfilesDir = "${config.home.homeDirectory}/dotfiles";
  agentsMd = "${config.home.homeDirectory}/.agents/AGENTS.md";
in
{
  home.file.".agents/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/home-manager/agents/AGENTS.md";

  home.file.".claude/CLAUDE.md".source = config.lib.file.mkOutOfStoreSymlink agentsMd;
  home.file.".claude/rules/claude-rules.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/home-manager/agents/claude-rules.md";
  home.file.".codex/AGENTS.md".source = config.lib.file.mkOutOfStoreSymlink agentsMd;
  home.file.".gemini/config/AGENTS.md".source = config.lib.file.mkOutOfStoreSymlink agentsMd;

  xdg.configFile."oboro/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/home-manager/oboro/config.toml";
}
