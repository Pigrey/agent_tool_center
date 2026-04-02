# MCP Server - 跨平台启动指南

## 📁 目录结构

```
mcp_server/
├── app.sh          # macOS/Linux 启动脚本
├── app.ps1         # Windows PowerShell 启动脚本
├── server.py       # IES Agent MCP 服务
├── ies/            # 模块目录
│   └── agent/
│       └── tool/
│           └── center/
│               └── service/
│                   └── calculator_mcp/
│                       └── server.py  # Calculator MCP 服务
├── venv/           # Python 虚拟环境
├── logs/           # 日志目录
└── pids/           # PID 文件目录
```

---

## 🍎 macOS / Linux

### 前置条件
```bash
# 确保虚拟环境已创建
cd /path/to/mcp_server
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

### 启动方式
```bash
# 赋予执行权限
chmod +x app.sh

# 启动 calculator 服务 (端口 3000)
./app.sh

# 启动 ies_agent 服务 (端口 3000)
./app.sh ies_agent

# 启动所有服务
./app.sh all

# 前台运行 (调试用，日志直接打印)
./app.sh run ies_agent

# 查看状态
./app.sh status

# 停止服务
./app.sh stop
```

---

## 🪟 Windows

### 前置条件
```powershell
# 1. 安装 Python 3.10+
# 2. 创建虚拟环境
cd C:\path\to\mcp_server
python -m venv venv

# 3. 激活虚拟环境并安装依赖
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt

# 4. 允许执行 PowerShell 脚本 (首次需要)
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### 启动方式 (PowerShell)

```powershell
# 启动 calculator 服务 (端口 3000)
.\app.ps1

# 启动 ies_agent 服务 (端口 3000)
.\app.ps1 ies_agent

# 启动所有服务
.\app.ps1 all

# 前台运行 (调试用，日志直接打印)
.\app.ps1 run ies_agent

# 查看状态
.\app.ps1 status

# 停止服务
.\app.ps1 stop
```

### 使用 Git Bash (可选)

如果更喜欢 bash 语法，可以使用 Git Bash：

```bash
# Git Bash 中运行
./app.sh calculator
./app.sh status
```

---

## 🐛 常见问题

### 1. `ModuleNotFoundError: No module named 'ies'`

**原因**: PYTHONPATH 未设置

**解决**:
- macOS: `app.sh` 已自动设置
- Windows: `app.ps1` 已自动设置

手动测试：
```bash
# macOS
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"
python -c "from server import mcp; print('OK')"

# Windows PowerShell
$env:PYTHONPATH="C:\path\to\mcp_server;$env:PYTHONPATH"
python -c "from server import mcp; print('OK')"
```

### 2. 端口被占用 (Address already in use)

**解决**:
```bash
# macOS
lsof -ti:3000 | xargs kill -9

# Windows PowerShell
Get-NetTCPConnection -LocalPort 3000 -ErrorAction SilentlyContinue | Stop-Process -Force

# 或使用脚本停止
./app.sh stop
```

### 3. Windows PowerShell 执行策略错误

**错误**: `cannot be loaded because running scripts is disabled on this system`

**解决**:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### 4. 虚拟环境激活失败

**macOS**:
```bash
source venv/bin/activate
```

**Windows PowerShell**:
```powershell
.\venv\Scripts\Activate.ps1
```

**Windows CMD**:
```cmd
venv\Scripts\activate.bat
```

### 5. 换行符问题 (Windows)

如果 `app.sh` 在 Git Bash 中报错，可能是换行符问题：

```bash
# 转换为 Unix 换行符
dos2unix app.sh

# 或使用 git 配置
git config --global core.autocrlf input
```

---

## 📝 日志位置

- **Calculator 服务**: `logs/calculator.log`
- **IES Agent 服务**: `logs/ies_agent.log`
- **应用日志**: `logs/app.log`

实时查看：
```bash
# macOS
tail -f logs/ies_agent.log

# Windows PowerShell
Get-Content logs/ies_agent.log -Wait -Tail 20
```

---

## 🔧 手动调试

### 直接运行 server.py

```bash
# macOS
cd /path/to/mcp_server
source venv/bin/activate
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"
python server.py

# Windows PowerShell
cd C:\path\to\mcp_server
.\venv\Scripts\Activate.ps1
$env:PYTHONPATH="C:\path\to\mcp_server;$env:PYTHONPATH"
python server.py
```

### 测试模块导入

```bash
# macOS
python -c "from ies.agent.tool.center.service.calculator_mcp.server import mcp; print('OK')"

# Windows PowerShell
python -c "from ies.agent.tool.center.service.calculator_mcp.server import mcp; print('OK')"
```

---

## 📡 API 测试

服务启动后，可以用 curl 测试：

```bash
# 健康检查
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```

---

## 🆘 需要帮助？

```bash
# macOS
./app.sh help

# Windows
.\app.ps1 help
```
