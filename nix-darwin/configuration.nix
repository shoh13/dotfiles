# nix-darwin のトップモジュール。
{
  self,
  username,
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./home_manager.nix
    ./homebrew.nix
    ./defaults.nix
  ];

  nixpkgs.hostPlatform = "aarch64-darwin";

  # symbola（下記フォント）は unfree ライセンスなので、これだけ個別に許可する。
  # allowUnfree = true は広すぎるので使わない。
  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "symbola" ];

  # macOS ではフォントは /Library/Fonts/Nix Fonts に置かれるため ~/Library/Fonts と衝突しない。
  # - symbola: Emacs のフォールバックフォント（doom doctor 警告・特定文字描画対策）
  # - hackgen-nf-font / udev-gothic-nf / noto-fonts / noto-fonts-cjk-sans:
  #   従来 ~/Library/Fonts へ手動配置していた主要開発・日本語フォントを Nix 管理へ移行
  fonts.packages = with pkgs; [
    symbola
    hackgen-nf-font
    udev-gothic-nf
    noto-fonts
    noto-fonts-cjk-sans
  ];

  # 後方非互換なデフォルト変更を条件分岐させるための値。未設定だと評価エラーになる。
  system.stateVersion = 6;

  # 2025-01-30 以降、activation は全て root で実行される。従来「darwin-rebuild を
  # 実行したユーザー」に適用されていたオプション（homebrew / system.defaults 等）は
  # ここで指定したユーザーに適用される。
  system.primaryUser = username;

  users.users.${username}.home = "/Users/${username}";

  # nix-darwin の set-environment は PATH を「上書き」する。既定値は /opt/homebrew/bin を
  # 含まないため、明示しないと brew 製コマンドが軒並み PATH から消える。
  environment.systemPath = [
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
  ];

  # sudo を Touch ID で認証できるようにする。/etc/pam.d/sudo_local を管理するので、
  # macOS アップデートで上書きされても再 switch で復活する。
  security.pam.services.sudo_local.touchIdAuth = true;

  # Determinate Nix と管理を競合させない。
  # /etc/nix/nix.conf は Determinate が自動生成する「編集禁止」ファイルで、
  # nix-darwin にも管理させると衝突する。設定を足すなら /etc/nix/nix.custom.conf。
  nix.enable = false;

  # どの世代がどのコミットから作られたか darwin-rebuild --list-generations で辿れるようにする
  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Tailscale を nix-darwin のサービス（pkgs.tailscale CLI + com.tailscale.tailscaled
  # LaunchDaemon + /etc/resolver/ts.net）で宣言的に管理する。
  # CLI（tailscale up / status / funnel 等）は /run/current-system/sw/bin に配置される。
  # App Store 版 / Homebrew cask 版 GUI アプリとはデーモンが競合するため併用しない。
  services.tailscale.enable = true;

  programs.zsh.enable = true;
}
