# 自前 MCP サービス（mcp-auth-proxy / desktop-commander-bridge）の LaunchAgents を宣言する。
#
# 実体コード（~/services/mcp-auth-proxy, ~/services/mcp-bridge）および認証情報
# （~/.config/mcp-auth-proxy/ 配下）はここには含めず、パス参照のみを記述する。
# 公開リポジトリに Tailscale Funnel ホスト名（*.ts.net）を直書きしないよう、
# MCP_PUBLIC_HOST は起動時に $MCP_PROXY_CONF/public_host または
# `tailscale status --json` の Self.DNSName から解決する。
# Label を既存 plist と同一に指定することで、home-manager が
# ~/Library/LaunchAgents/com.mcp.*.plist として管理・再読み込みする。
{ config, username, ... }:
let
  homeDir = config.home.homeDirectory;
  userBin = "/etc/profiles/per-user/${username}/bin";
  authProxyLaunchScript = ''
    set -eu
    host=""
    if [ -r "$MCP_PROXY_CONF/public_host" ]; then
      host="$(/usr/bin/head -n 1 "$MCP_PROXY_CONF/public_host" | /usr/bin/tr -d ' \t\r\n' | /usr/bin/sed 's/\.$//')"
    fi
    if [ -z "$host" ] && [ -x /run/current-system/sw/bin/tailscale ]; then
      host="$(/run/current-system/sw/bin/tailscale status --json 2>/dev/null | "${userBin}/python3" -c 'import json, sys; print(json.load(sys.stdin).get("Self", {}).get("DNSName", "").rstrip("."))' 2>/dev/null || true)"
    fi
    if [ -z "$host" ]; then
      echo "error: MCP_PUBLIC_HOST を $MCP_PROXY_CONF/public_host または tailscale status --json から取得できなかった" >&2
      exit 1
    fi
    export MCP_PUBLIC_HOST="$host"
    exec "${userBin}/python3" "${homeDir}/services/mcp-auth-proxy/server.py"
  '';
in
{
  launchd.agents.mcp-auth-proxy = {
    enable = true;
    config = {
      Label = "com.mcp.auth-proxy";
      ProgramArguments = [
        "/bin/sh"
        "-c"
        authProxyLaunchScript
      ];
      EnvironmentVariables = {
        PYTHONUNBUFFERED = "1";
        MCP_PROXY_PORT = "8020";
        MCP_UPSTREAM_PORT = "8010";
        MCP_PROXY_CONF = "${homeDir}/.config/mcp-auth-proxy";
      };
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${homeDir}/Library/Logs/mcp-auth-proxy.log";
      StandardErrorPath = "${homeDir}/Library/Logs/mcp-auth-proxy.log";
    };
  };

  launchd.agents.mcp-desktop-commander-bridge = {
    enable = true;
    config = {
      Label = "com.mcp.desktop-commander-bridge";
      ProgramArguments = [
        "${userBin}/node"
        "${homeDir}/services/mcp-bridge/node_modules/supergateway/dist/index.js"
        "--stdio"
        "${userBin}/node ${homeDir}/services/mcp-bridge/node_modules/@wonderwhy-er/desktop-commander/dist/index.js"
        "--outputTransport"
        "streamableHttp"
        "--stateful"
        "--host"
        "127.0.0.1"
        "--port"
        "8010"
        "--streamableHttpPath"
        "/mcp"
      ];
      EnvironmentVariables = {
        PATH = "${userBin}:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      };
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "${homeDir}/Library/Logs/desktop-commander-bridge.log";
      StandardErrorPath = "${homeDir}/Library/Logs/desktop-commander-bridge.log";
    };
  };
}
