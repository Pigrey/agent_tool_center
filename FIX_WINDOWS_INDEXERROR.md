# Windows IndexError 修复说明

## 🐛 问题描述

在 Windows 上执行 `test_client.py` 或 `test_simple.py` 时报错：

```
IndexError: list index out of range
```

## 🔍 根本原因

代码中有多处直接访问列表索引 `[0]` 的地方，当服务器响应格式不符合预期时，列表为空导致索引越界：

```python
# ❌ 原始代码（会出错）
data_line = [l for l in content.split('\n') if l.startswith('data:')][0]
# 如果列表为空，访问 [0] 会抛出 IndexError
```

### 可能发生场景

1. **服务器返回错误响应** - 没有 `data:` 行
2. **网络连接问题** - 响应不完整
3. **服务器未启动** - 连接被拒绝，返回空响应
4. **端口错误** - 连接到错误的服务
5. **Windows 特有** - 某些网络配置导致响应格式不同

---

## ✅ 修复内容

### 修复文件

- `test_client.py` - 3 处修复
- `test_simple.py` - 3 处修复

### 修复代码

```python
# ✅ 修复后（安全）
data_lines = [l for l in content.split('\n') if l.startswith('data:')]
if data_lines:  # 先检查列表是否为空
    data = json.loads(data_lines[0][5:])
    return data.get("result", {})
else:
    print("   警告：响应中没有 data: 行")
    return {}
```

### 修复位置

| 文件 | 函数 | 修复内容 |
|------|------|----------|
| `test_client.py` | `initialize()` | 初始化响应解析 |
| `test_client.py` | `list_tools()` | 工具列表响应解析 |
| `test_client.py` | `call_tool()` | 工具调用响应解析 |
| `test_simple.py` | `test_connection()` | 初始化响应解析 |
| `test_simple.py` | `test_connection()` | 工具列表响应解析 |
| `test_simple.py` | `test_connection()` | 工具调用响应解析 |

---

## 📥 Windows 用户更新步骤

```powershell
# 1. 进入项目目录
cd C:\path\to\mcp_server

# 2. 拉取最新代码
git pull origin main

# 3. 确保服务已启动
.\app.ps1 ies_agent

# 4. 测试连接
python test_simple.py
```

---

## 🧪 测试场景

### 场景 1: 服务正常运行

```powershell
# 启动服务
.\app.ps1 ies_agent

# 测试
python test_simple.py
```

**预期输出:**
```
==================================================
MCP 服务连通性测试（简化版）
==================================================
目标：http://localhost:3000/mcp

1. 初始化会话...
   Session ID: xxx
   服务器信息：{'name': 'ies_agent_tool', 'version': '1.0.0'}
   ✓ 会话已初始化

2. 获取工具列表...
   可用工具：3 个
      - health_check
      - get_server_info
      - echo

3. 测试工具调用...
   ✓ 连接测试成功!
```

### 场景 2: 服务未启动

```powershell
# 停止服务
.\app.ps1 stop

# 测试
python test_simple.py
```

**预期输出:**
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

### 场景 3: 响应格式异常

如果服务器返回非标准响应，现在会显示警告而不是崩溃：

```
1. 初始化会话...
   Session ID: None
   警告：响应中没有 data: 行
```

---

## 🔧 其他可能的错误

### 错误 1: `JSONDecodeError`

**原因**: 响应不是有效的 JSON

**解决**: 检查服务器日志
```powershell
Get-Content logs\ies_agent.log
```

### 错误 2: `ConnectError`

**原因**: 服务未启动或端口错误

**解决**:
```powershell
# 检查服务状态
.\app.ps1 status

# 启动服务
.\app.ps1 ies_agent

# 检查端口
netstat -ano | findstr "3000"
```

### 错误 3: `ReadTimeout`

**原因**: 服务器响应超时

**解决**:
```powershell
# 重启服务
.\app.ps1 stop
.\app.ps1 ies_agent

# 检查服务器负载
Get-Process | Sort-Object CPU -Descending | Select-Object -First 10
```

---

## 📊 修复前后对比

| 场景 | 修复前 | 修复后 |
|------|--------|--------|
| **正常响应** | ✅ 正常工作 | ✅ 正常工作 |
| **空响应** | ❌ IndexError | ✅ 返回空结果 + 警告 |
| **格式错误** | ❌ IndexError | ✅ 返回空结果 + 警告 |
| **连接失败** | ✅ 错误提示 | ✅ 错误提示（改进） |
| **Windows** | ❌ 经常崩溃 | ✅ 稳定运行 |

---

## 🆘 仍然遇到问题？

### 1. 查看详细错误

```powershell
python test_simple.py 2>&1 | Out-File error.log
Get-Content error.log
```

### 2. 检查服务器日志

```powershell
Get-Content logs\ies_agent.log -Tail 50
```

### 3. 使用 curl 测试

```powershell
# 测试基本连接
curl http://localhost:3000/mcp

# 测试初始化
curl -X POST http://localhost:3000/mcp `
  -H "Content-Type: application/json" `
  -d "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{}}"
```

### 4. 重新安装依赖

```powershell
.\venv\Scripts\Activate.ps1
pip uninstall -y httpx
pip install httpx
```

---

## 📝 技术细节

### SSE (Server-Sent Events) 响应格式

标准的 MCP SSE 响应格式：

```
data: {"jsonrpc":"2.0","id":1,"result":{...}}

data: {"jsonrpc":"2.0","id":2,"result":{"tools":[...]}}
```

代码需要：
1. 按行分割响应
2. 过滤以 `data:` 开头的行
3. 解析 JSON 内容

### 为什么会出现空列表？

1. **服务器返回错误** - HTTP 错误码，没有 `data:` 行
2. **响应被截断** - 网络问题导致响应不完整
3. **Content-Type 不匹配** - 服务器返回 HTML 错误页
4. **代理/防火墙干扰** - 响应被修改

---

**修复版本**: 1611bdc  
**最后更新**: 2026-04-02  
**适用系统**: Windows 10/11, macOS, Linux
