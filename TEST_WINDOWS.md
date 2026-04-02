# Windows 测试指南

## 🚀 快速测试

### 1. 确保服务已启动

```powershell
# 激活虚拟环境
.\venv\Scripts\Activate.ps1

# 启动 IES Agent 服务
.\app.ps1 ies_agent

# 或者启动 Calculator 服务
.\app.ps1 calculator

# 启动所有服务
.\app.ps1 all
```

### 2. 测试连接

**推荐使用简化版（Windows 友好）:**

```powershell
# 测试 IES Agent (端口 3000)
python test_simple.py

# 测试 Calculator (端口 3001)
python test_simple.py --port 3001

# 指定主机和端口
python test_simple.py --host localhost --port 3000
```

**或使用完整版:**

```powershell
python test_client.py --host localhost --port 3000
```

---

## 🔧 常见问题排查

### 问题 1: `ModuleNotFoundError: No module named 'httpx'`

**原因**: 缺少依赖

**解决**:
```powershell
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

### 问题 2: `连接失败：无法连接到服务器`

**可能原因**:

1. **服务未启动**
   ```powershell
   # 检查服务状态
   .\app.ps1 status
   
   # 启动服务
   .\app.ps1 ies_agent
   ```

2. **端口不正确**
   ```powershell
   # 查看服务运行的端口
   netstat -ano | findstr "3000"
   netstat -ano | findstr "3001"
   
   # 使用正确的端口测试
   python test_simple.py --port 3001
   ```

3. **防火墙阻止**
   - 打开 Windows 防火墙设置
   - 允许 Python 通过防火墙
   - 或临时关闭防火墙测试

4. **服务绑定地址问题**
   ```powershell
   # 检查服务绑定地址
   netstat -ano | findstr "3000"
   
   # 应该看到 0.0.0.0:3000 或 127.0.0.1:3000
   # 如果是 127.0.0.1 只能本地访问
   ```

### 问题 3: `asyncio 事件循环错误`

**原因**: Windows 上的 asyncio 限制

**解决**: 使用简化版测试脚本
```powershell
python test_simple.py
```

或安装 nest-asyncio:
```powershell
pip install nest-asyncio
```

### 问题 4: `请求超时`

**可能原因**:
- 服务器响应慢
- 网络问题
- 服务卡住

**解决**:
```powershell
# 重启服务
.\app.ps1 stop
.\app.ps1 ies_agent

# 查看日志
Get-Content logs\ies_agent.log -Tail 50
```

### 问题 5: `HTTP 错误 404`

**原因**: 路径不正确

**解决**:
```powershell
# 使用正确的路径
python test_simple.py --path /mcp
```

---

## 📊 测试示例输出

### 成功示例

```
==================================================
MCP 服务连通性测试（简化版）
==================================================
目标：http://localhost:3000/mcp

1. 初始化会话...
   Session ID: 3187f89f9bec4052a8e3285dc8d9ca24
   服务器信息：{'name': 'ies_agent_tool', 'version': '1.0.0'}
   ✓ 会话已初始化

2. 获取工具列表...
   可用工具：3 个
      - health_check
      - get_server_info
      - echo

3. 测试工具调用...
   测试工具：health_check
   结果：{'content': [{'type': 'text', 'text': 'Service is healthy'}]}

4. 关闭会话...
   ✓ 会话已关闭

==================================================
✓ 连接测试成功!
==================================================
```

### 失败示例

```
==================================================
MCP 服务连通性测试（简化版）
==================================================
目标：http://localhost:3000/mcp

1. 初始化会话...
✗ 连接失败：无法连接到服务器
   错误：Connection refused

可能的原因:
  1. MCP 服务未启动
     解决：运行 .\app.ps1 ies_agent
  2. 端口号不正确
     解决：确认服务运行的端口
  3. 防火墙阻止连接
     解决：检查 Windows 防火墙设置
  4. 服务绑定地址不对
     解决：确保服务绑定到 0.0.0.0 而不是 127.0.0.1
```

---

## 🔍 高级调试

### 查看服务日志

```powershell
# 实时查看日志
Get-Content logs\ies_agent.log -Wait -Tail 20

# 查看最近 100 行
Get-Content logs\ies_agent.log -Tail 100
```

### 检查端口占用

```powershell
# 查看 3000 端口
netstat -ano | findstr "3000"

# 查看进程信息
Get-Process -Id <PID>
```

### 使用 curl 测试 (如果已安装)

```powershell
# 初始化
curl -X POST http://localhost:3000/mcp `
  -H "Content-Type: application/json" `
  -H "Accept: application/json, text/event-stream" `
  -d "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"protocolVersion\":\"2024-11-05\",\"capabilities\":{},\"clientInfo\":{\"name\":\"test\",\"version\":\"1.0\"}}}"

# 列出工具
curl -X POST http://localhost:3000/mcp `
  -H "Content-Type: application/json" `
  -H "Accept: application/json, text/event-stream" `
  -d "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/list\",\"params\":{}}"
```

---

## 📝 检查清单

测试前确认:

- [ ] 虚拟环境已激活
- [ ] 依赖已安装 (`pip install -r requirements.txt`)
- [ ] 服务已启动 (`.\app.ps1 status`)
- [ ] 端口正确 (IES Agent: 3000, Calculator: 3001)
- [ ] 防火墙已配置
- [ ] 使用正确的测试脚本 (`test_simple.py` 推荐)

---

## 🆘 仍然无法解决？

1. **查看完整日志**:
   ```powershell
   Get-Content logs\app.log
   Get-Content logs\ies_agent.log
   ```

2. **重启服务**:
   ```powershell
   .\app.ps1 stop
   .\app.ps1 ies_agent
   ```

3. **重新安装依赖**:
   ```powershell
   pip uninstall -y httpx mcp fastmcp uvicorn
   pip install -r requirements.txt
   ```

4. **检查 Python 版本**:
   ```powershell
   python --version
   # 需要 Python 3.10+
   ```

---

**最后更新**: 2026-04-02  
**适用版本**: Windows 10/11 + PowerShell
