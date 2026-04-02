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
    import uvicorn
    import os
    import sys
    
    # 从环境变量读取端口，支持命令行参数和默认值
    # Windows 兼容：安全地获取命令行参数
    port = int(os.environ.get("MCP_PORT", 3000))  # 默认从环境变量读取
    
    # 如果环境变量未设置，尝试从命令行参数读取
    if "MCP_PORT" not in os.environ:
        try:
            if len(sys.argv) > 1 and sys.argv[1]:
                port = int(sys.argv[1])
        except (ValueError, IndexError):
            port = 3000  # 默认端口
    
    host = os.environ.get("MCP_HOST", "0.0.0.0")
    
    print(f"启动 MCP Server (HTTP 模式) - {host}:{port}")
    print(f"服务名称：ies_agent_tool")
    print(f"按 Ctrl+C 停止服务")
    print("-" * 50)
    
    # 启动 MCP 服务器（HTTP 模式，用于调试）
    app = mcp.streamable_http_app()
    uvicorn.run(app, host=host, port=port, log_level="info")
