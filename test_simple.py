"""
MCP Client - 简化版测试脚本（Windows 兼容）

使用方法:
    # 本地测试
    python test_simple.py

    # 指定端口
    python test_simple.py --port 3001

    # 指定主机和端口
    python test_simple.py --host localhost --port 3000
"""

import sys

# 检查依赖
try:
    import httpx
except ImportError:
    print("错误：缺少 httpx 依赖")
    print("请运行：pip install httpx")
    sys.exit(1)


def test_connection(host="localhost", port=3000, path="/mcp"):
    """测试 MCP 服务连接（同步版本）"""
    
    base_url = f"http://{host}:{port}{path}"
    
    print("=" * 50)
    print("MCP 服务连通性测试（简化版）")
    print("=" * 50)
    print(f"目标：{base_url}")
    print()
    
    try:
        # 使用同步客户端
        with httpx.Client(timeout=30.0) as client:
            # 1. 初始化
            print("1. 初始化会话...")
            headers = {
                "Content-Type": "application/json",
                "Accept": "application/json, text/event-stream"
            }
            
            response = client.post(
                base_url,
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
            
            session_id = response.headers.get("mcp-session-id")
            print(f"   Session ID: {session_id}")
            
            # 解析响应
            content = response.text
            if "data:" in content:
                import json
                data_line = [l for l in content.split('\n') if l.startswith('data:')][0]
                data = json.loads(data_line[5:])
                result = data.get("result", {})
                print(f"   服务器信息：{result.get('serverInfo', {})}")
                print("   ✓ 会话已初始化")
            print()
            
            # 2. 列出工具
            print("2. 获取工具列表...")
            headers["mcp-session-id"] = session_id
            
            response = client.post(
                base_url,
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
                    tools = data.get("result", {}).get("tools", [])
                    print(f"   可用工具：{len(tools)} 个")
                    for tool in tools:
                        print(f"      - {tool['name']}")
                else:
                    print("   警告：响应中没有 data: 行")
            print()
            
            # 3. 测试工具调用
            if tools:
                print("3. 测试工具调用...")
                test_tool = tools[0]['name']
                print(f"   测试工具：{test_tool}")
                
                # 根据工具类型构造参数
                if test_tool == "add":
                    result = client.post(
                        base_url,
                        headers=headers,
                        json={
                            "jsonrpc": "2.0",
                            "id": 3,
                            "method": "tools/call",
                            "params": {"name": "add", "arguments": {"a": 10, "b": 20}}
                        }
                    ).text
                elif test_tool == "health_check":
                    result = client.post(
                        base_url,
                        headers=headers,
                        json={
                            "jsonrpc": "2.0",
                            "id": 3,
                            "method": "tools/call",
                            "params": {"name": "health_check", "arguments": {}}
                        }
                    ).text
                else:
                    result = client.post(
                        base_url,
                        headers=headers,
                        json={
                            "jsonrpc": "2.0",
                            "id": 3,
                            "method": "tools/call",
                            "params": {"name": test_tool, "arguments": {}}
                        }
                    ).text
                
                if "data:" in result:
                    import json
                    data_line = [l for l in result.split('\n') if l.startswith('data:')][0]
                    data = json.loads(data_line[5:])
                    print(f"   结果：{data.get('result', {})}")
                print()
            
            # 4. 关闭会话
            print("4. 关闭会话...")
            client.delete(f"{base_url}/mcp", headers={"mcp-session-id": session_id})
            print("   ✓ 会话已关闭")
            print()
            
            print("=" * 50)
            print("✓ 连接测试成功!")
            print("=" * 50)
            return True
            
    except httpx.ConnectError as e:
        print(f"✗ 连接失败：无法连接到服务器")
        print(f"   错误：{e}")
        print()
        print("可能的原因:")
        print("  1. MCP 服务未启动")
        print("     解决：运行 .\\app.ps1 ies_agent")
        print("  2. 端口号不正确")
        print("     解决：确认服务运行的端口")
        print("  3. 防火墙阻止连接")
        print("     解决：检查 Windows 防火墙设置")
        print("  4. 服务绑定地址不对")
        print("     解决：确保服务绑定到 0.0.0.0 而不是 127.0.0.1")
        return False
        
    except httpx.ReadTimeout as e:
        print(f"✗ 请求超时")
        print(f"   错误：{e}")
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


if __name__ == "__main__":
    import argparse
    
    parser = argparse.ArgumentParser(description="MCP 服务连通性测试客户端（简化版）")
    parser.add_argument("--host", default="localhost", help="MCP 服务主机名")
    parser.add_argument("--port", type=int, default=3000, help="MCP 服务端口")
    parser.add_argument("--path", default="/mcp", help="MCP 服务路径")
    
    args = parser.parse_args()
    
    test_connection(args.host, args.port, args.path)
