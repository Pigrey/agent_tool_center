"""
MCP Server - FastMCP implementation for ies_agent_tool
"""

from mcp.server.fastmcp import FastMCP

# 创建 FastMCP 实例，指定上下文根为 /ies_agent_tool
mcp = FastMCP(
    "ies_agent_tool",
    mount_path="/ies_agent_tool"
)


@mcp.tool()
def health_check() -> str:
    """检查服务健康状态"""
    return "Service is healthy"


@mcp.tool()
def get_server_info() -> dict:
    """获取服务器基本信息"""
    return {
        "name": "ies_agent_tool",
        "version": "1.0.0",
        "context_root": "/ies_agent_tool"
    }


@mcp.tool()
def echo(message: str) -> str:
    """回显消息，用于测试连通性"""
    return f"Echo: {message}"


if __name__ == "__main__":
    # 启动 MCP 服务器
    mcp.run()
