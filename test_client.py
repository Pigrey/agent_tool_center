"""
MCP Client - 用于测试通过域名访问的 MCP 服务连通性

使用方法:
    # 本地测试
    python test_client.py --host localhost --port 3000

    # 域名测试 (部署后)
    python test_client.py --host kwesit.huawei.cn --port 443 --secure

Windows 用户注意:
    PowerShell: python test_client.py --host localhost --port 3000
    CMD:        python test_client.py --host localhost --port 3000
"""

import asyncio
import argparse
import sys

# 检查依赖
try:
    import httpx
except ImportError:
    print("错误：缺少 httpx 依赖")
    print("请运行：pip install httpx")
    sys.exit(1)

from typing import Optional


class MCPClient:
    """MCP 客户端 - 使用 Streamable HTTP 协议"""

    def __init__(self, base_url: str):
        self.base_url = base_url
        self.session_id: Optional[str] = None
        self.client = httpx.AsyncClient(timeout=30.0)

    async def initialize(self) -> dict:
        """初始化 MCP 会话"""
        headers = {
            "Content-Type": "application/json",
            "Accept": "application/json, text/event-stream"
        }

        response = await self.client.post(
            f"{self.base_url}",
            headers=headers,
            json={
                "jsonrpc": "2.0",
                "id": 1,
                "method": "initialize",
                "params": {
                    "protocolVersion": "2024-11-05",
                    "capabilities": {},
                    "clientInfo": {"name": "test-client", "version": "1.0"}
                }
            }
        )

        self.session_id = response.headers.get("mcp-session-id")
        print(f"   Session ID: {self.session_id}")

        # 解析 SSE 响应
        content = response.text
        print(f"   Response: {content[:200]}...")
        if "data:" in content:
            import json
            data_lines = [l for l in content.split('\n') if l.startswith('data:')]
            if data_lines:  # 确保列表不为空
                data = json.loads(data_lines[0][5:])
                return data.get("result", {})
            else:
                print("   警告：响应中没有 data: 行")
            data = json.loads(data_line[5:])
            return data.get("result", {})
        return {}

    async def list_tools(self) -> list:
        """列出可用工具"""
        if not self.session_id:
            raise RuntimeError("Session not initialized")

        headers = {
            "Content-Type": "application/json",
            "Accept": "application/json, text/event-stream",
            "mcp-session-id": self.session_id
        }

        response = await self.client.post(
            f"{self.base_url}",
            headers=headers,
            json={
                "jsonrpc": "2.0",
                "id": 2,
                "method": "tools/list",
                "params": {}
            }
        )

        content = response.text
        if "data:" in content:
            import json
            data_lines = [l for l in content.split('\n') if l.startswith('data:')]
            if data_lines:  # 确保列表不为空
                data = json.loads(data_lines[0][5:])
                return data.get("result", {}).get("tools", [])
            else:
                print("   警告：响应中没有 data: 行")
                return []
        return []

    async def call_tool(self, name: str, arguments: dict = None) -> dict:
        """调用工具"""
        if not self.session_id:
            raise RuntimeError("Session not initialized")

        headers = {
            "Content-Type": "application/json",
            "Accept": "application/json, text/event-stream",
            "mcp-session-id": self.session_id
        }

        response = await self.client.post(
            f"{self.base_url}",
            headers=headers,
            json={
                "jsonrpc": "2.0",
                "id": 3,
                "method": "tools/call",
                "params": {
                    "name": name,
                    "arguments": arguments or {}
                }
            }
        )

        content = response.text
        if "data:" in content:
            import json
            data_lines = [l for l in content.split('\n') if l.startswith('data:')]
            if data_lines:  # 确保列表不为空
                data = json.loads(data_lines[0][5:])
                return data.get("result", {})
            else:
                print("   警告：响应中没有 data: 行")
                return {}
        return {}

    async def close(self):
        """关闭会话"""
        if self.session_id:
            headers = {
                "mcp-session-id": self.session_id
            }
            await self.client.delete(f"{self.base_url}/mcp", headers=headers)
        await self.client.aclose()


async def test_connection(host: str, port: int, secure: bool = False, path: str = "/mcp"):
    """测试 MCP 服务连接"""

    protocol = "https" if secure else "http"
    base_url = f"{protocol}://{host}:{port}{path}"

    print(f"正在连接至：{base_url}")
    print()

    client = MCPClient(base_url)

    try:
        # 初始化
        print("1. 初始化会话...")
        result = await client.initialize()
        print(f"   服务器信息：{result.get('serverInfo', {})}")
        print("   ✓ 会话已初始化")
        print()

        # 列出工具
        print("2. 获取工具列表...")
        tools = await client.list_tools()
        print(f"   可用工具：{len(tools)} 个")
        for tool in tools:
            print(f"      - {tool['name']}")
        print()

        # 测试工具调用
        if tools:
            print("3. 测试工具调用...")
            # 测试第一个工具
            test_tool = tools[0]['name']
            print(f"   测试工具：{test_tool}")

            # 根据工具类型构造参数
            if test_tool == "add":
                result = await client.call_tool("add", {"a": 10, "b": 20})
            elif test_tool == "multiply":
                result = await client.call_tool("multiply", {"a": 6, "b": 7})
            elif test_tool == "calculate":
                result = await client.call_tool("calculate", {"expression": "2 + 3 * 4"})
            else:
                result = await client.call_tool(test_tool)

            print(f"   结果：{result}")
            print()

        print("=" * 50)
        print("✓ 连接测试成功!")
        return True

    except httpx.ConnectError as e:
        print(f"✗ 连接失败：无法连接到服务器")
        print(f"   错误：{e}")
        print()
        print("可能的原因:")
        print("  1. MCP 服务未启动")
        print("  2. 端口号不正确")
        print("  3. 防火墙阻止连接")
        print("  4. Windows: 检查是否允许 Python 通过防火墙")
        return False
    except httpx.ReadTimeout as e:
        print(f"✗ 请求超时")
        print(f"   错误：{e}")
        print()
        print("可能的原因:")
        print("  1. 服务器响应太慢")
        print("  2. 网络连接不稳定")
        return False
    except httpx.HTTPStatusError as e:
        print(f"✗ HTTP 错误：{e.response.status_code}")
        print(f"   错误：{e}")
        return False
    except Exception as e:
        print(f"✗ 测试失败：{type(e).__name__}: {e}")
        import traceback
        print()
        print("详细错误信息:")
        traceback.print_exc()
        return False
    finally:
        await client.close()


def main_sync():
    """同步主函数（Windows 兼容）"""
    parser = argparse.ArgumentParser(description="MCP 服务连通性测试客户端")
    parser.add_argument("--host", default="localhost", help="MCP 服务主机名")
    parser.add_argument("--port", type=int, default=3000, help="MCP 服务端口")
    parser.add_argument("--secure", action="store_true", help="使用 HTTPS 连接")
    parser.add_argument("--path", default="/mcp", help="MCP 服务路径")
    parser.add_argument("--simple", action="store_true", help="简单模式（仅测试连接）")

    args = parser.parse_args()

    print("=" * 50)
    print("MCP 服务连通性测试客户端")
    print(f"目标：{args.host}:{args.port}")
    print(f"路径：{args.path}")
    print("=" * 50)
    print()

    # Windows 兼容：使用 asyncio.run()
    try:
        asyncio.run(test_connection(args.host, args.port, args.secure, args.path))
    except RuntimeError as e:
        # 处理 Windows 上的 asyncio 事件循环问题
        if "asyncio" in str(e).lower() or "event loop" in str(e).lower():
            print("注意：检测到 asyncio 事件循环问题")
            print("尝试使用兼容模式...")
            import nest_asyncio
            try:
                nest_asyncio.apply()
                asyncio.run(test_connection(args.host, args.port, args.secure, args.path))
            except ImportError:
                print("请安装 nest_asyncio: pip install nest_asyncio")
                sys.exit(1)
        else:
            raise


async def main():
    """异步主函数"""
    parser = argparse.ArgumentParser(description="MCP 服务连通性测试客户端")
    parser.add_argument("--host", default="localhost", help="MCP 服务主机名")
    parser.add_argument("--port", type=int, default=3000, help="MCP 服务端口")
    parser.add_argument("--secure", action="store_true", help="使用 HTTPS 连接")
    parser.add_argument("--path", default="/mcp", help="MCP 服务路径")
    parser.add_argument("--simple", action="store_true", help="简单模式（仅测试连接）")

    args = parser.parse_args()

    print("=" * 50)
    print("MCP 服务连通性测试客户端")
    print(f"目标：{args.host}:{args.port}")
    print(f"路径：{args.path}")
    print("=" * 50)
    print()

    await test_connection(args.host, args.port, args.secure, args.path)


if __name__ == "__main__":
    # Windows 兼容：使用同步包装器
    main_sync()
