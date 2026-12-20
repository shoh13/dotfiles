# 自前 MCP サービス（mcp-auth-proxy / desktop-commander-bridge）の LaunchAgents を宣言する。
#
# 実体コード（~/services/mcp-auth-proxy, ~/services/mcp-bridge）および認証情報
# （~/.config/mcp-auth-proxy/ 配下）はここには含めず、パス参照のみを記述する。
# Label を既存 plist と同一に指定することで、home-manager が
# ~/Library/LaunchAgents/com.mcp.*.plist として管理・再読み込みする。
{ config, username, ... }:
let
  homeDir = config.home.homeDirectory;
  userBin = "/etc/profiles/per-user/${username}/bin";
in
{
  launchd.agents.mcp-auth-proxy = {
    enable = true;
    config = {
      Label = "com.mcp.auth-proxy";
      ProgramArguments = [
        "${userBin}/python3"
        "${homeDir}/services/mcp-auth-proxy/server.py"
      ];
      EnvironmentVariables = {
        PYTHONUNBUFFERED = "1";
        MCP_PROXY_PORT = "8020";
        MCP_UPSTREAM_PORT = "8010";
        MCP_PROXY_CONF = "${homeDir}/.config/mcp-auth-proxy";
        MCP_PUBLIC_HOST = "shounomacbook-air.tail381f0e.ts.net";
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
