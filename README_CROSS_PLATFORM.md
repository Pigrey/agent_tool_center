# MCP Server - 跨平台部署总结

## 📦 已创建的文件

| 文件 | 用途 | 适用平台 |
|------|------|----------|
| `app-linux.sh` | Linux 启动脚本 | Linux |
| `app.ps1` | PowerShell 启动脚本 | Windows |
| `app.sh` | Bash 启动脚本 | macOS / Git Bash |
| `README_LINUX.md` | Linux 部署文档 | Linux |
| `README_PLATFORM.md` | 跨平台使用指南 | 所有平台 |
| `systemd/*.service.template` | systemd 服务模板 | Linux |

---

## 🚀 各平台快速启动

### 🍎 macOS

```bash
# 1. 激活虚拟环境
source venv/bin/activate

# 2. 启动服务
./app.sh ies_agent

# 3. 前台调试
./app.sh run ies_agent
```

### 🐧 Linux

```bash
# 1. 赋予执行权限
chmod +x app-linux.sh

# 2. 启动服务
./app-linux.sh ies_agent

# 3. 安装 systemd 服务 (生产环境)
./app-linux.sh install
sudo systemctl enable mcp-ies_agent
sudo systemctl start mcp-ies_agent

# 4. 前台调试
./app-linux.sh run ies_agent
```

### 🪟 Windows

**PowerShell:**
```powershell
# 1. 允许执行脚本 (首次)
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# 2. 激活虚拟环境
.\venv\Scripts\Activate.ps1

# 3. 启动服务
.\app.ps1 ies_agent

# 4. 前台调试
.\app.ps1 run ies_agent
```

**Git Bash:**
```bash
./app.sh ies_agent
```

---

## 🔧 server.py 修改

两个 `server.py` 都已更新，支持：
- 命令行参数指定端口
- 环境变量配置 (`MCP_PORT`, `MCP_HOST`)
- HTTP 模式 (uvicorn) 直接运行

### 直接运行 server.py

```bash
# macOS / Linux
source venv/bin/activate
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"
python server.py           # 默认端口 3000
python server.py 8080      # 指定端口

# Windows PowerShell
.\venv\Scripts\Activate.ps1
$env:PYTHONPATH="C:\path\to\mcp_server;$env:PYTHONPATH"
python server.py
```

---

## 📊 平台差异对比

| 功能 | macOS | Linux | Windows |
|------|-------|-------|---------|
| **启动脚本** | `app.sh` | `app-linux.sh` | `app.ps1` |
| **虚拟环境** | `venv/bin/activate` | `venv/bin/activate` | `venv\Scripts\Activate.ps1` |
| **Python** | `venv/bin/python` | `venv/bin/python` | `venv\Scripts\python.exe` |
| **进程管理** | `ps`/`kill` | `ps`/`kill`/`systemd` | `Get-Process`/`Stop-Process` |
| **端口检查** | `lsof` | `ss`/`netstat`/`lsof` | `Get-NetTCPConnection` |
| **后台服务** | LaunchAgent | systemd | Windows Service / 任务计划 |
| **日志查看** | `tail -f` | `tail -f`/`journalctl` | `Get-Content -Wait` |

---

## ✅ 验证清单

### 所有平台通用

- [ ] 虚拟环境已创建并激活
- [ ] 依赖已安装 (`pip install -r requirements.txt`)
- [ ] PYTHONPATH 已正确设置
- [ ] 模块可以正常导入

### macOS 额外检查

- [ ] `app.sh` 有执行权限 (`chmod +x app.sh`)

### Linux 额外检查

- [ ] `app-linux.sh` 有执行权限 (`chmod +x app-linux.sh`)
- [ ] (可选) systemd 服务已安装并启用
- [ ] 防火墙规则已配置 (如需远程访问)

### Windows 额外检查

- [ ] PowerShell 执行策略已允许
- [ ] 使用 PowerShell 或 Git Bash 运行脚本
- [ ] 路径使用反斜杠 `\` 或正斜杠 `/` 均可

---

## 🐛 常见问题快速解决

### ModuleNotFoundError: No module named 'ies'

**所有平台**: 确保 PYTHONPATH 包含项目根目录

```bash
# macOS/Linux
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"

# Windows PowerShell
$env:PYTHONPATH="C:\path\to\mcp_server;$env:PYTHONPATH"
```

### 端口被占用

```bash
# macOS
lsof -ti:3000 | xargs kill -9

# Linux
sudo kill -9 $(sudo lsof -ti:3000)

# Windows PowerShell
Get-NetTCPConnection -LocalPort 3000 -ErrorAction SilentlyContinue | Stop-Process -Force
```

### 脚本无法执行

```bash
# macOS/Linux: 赋予执行权限
chmod +x app-linux.sh

# Windows PowerShell: 允许执行
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

---

## 📡 测试连接

```bash
# 所有平台通用
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```

---

## 📞 获取帮助

```bash
# macOS
./app.sh help

# Linux
./app-linux.sh help

# Windows
.\app.ps1 help
```

---

**创建日期**: 2026-04-02  
**适用版本**: 跨平台 (macOS / Linux / Windows)
