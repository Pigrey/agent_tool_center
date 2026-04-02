# Windows 常见问题解决

## ❌ 错误：`IndexError: list index out of range`

### 问题现象

在 Windows 上执行时出现以下错误：

```
IndexError: list index out of range
```

### 原因分析

这个错误通常发生在以下情况：

1. **直接双击 `server.py` 文件执行**
   - Windows 双击执行时，`sys.argv` 可能为空或包含意外值
   - 代码尝试访问 `sys.argv[1]` 导致越界

2. **PowerShell 执行方式问题**
   - 某些 PowerShell 命令格式可能导致参数传递异常

3. **命令行参数解析问题**
   - 原始代码：`sys.argv[1] if len(sys.argv) > 1 else 3000`
   - 在 Windows 上可能因为路径、引号等原因导致 `sys.argv[1]` 为空字符串

### ✅ 解决方案（已修复）

**最新版本已修复此问题！**

修复后的代码逻辑：

```python
# 1. 优先从环境变量读取
port = int(os.environ.get("MCP_PORT", 3000))

# 2. 如果环境变量未设置，安全地尝试命令行参数
if "MCP_PORT" not in os.environ:
    try:
        if len(sys.argv) > 1 and sys.argv[1]:
            port = int(sys.argv[1])
    except (ValueError, IndexError):
        port = 3000  # 默认端口
```

### 📥 更新到最新版本

```powershell
# 进入项目目录
cd C:\path\to\mcp_server

# 拉取最新代码
git pull origin main

# 确保依赖已安装
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

---

## 🔧 其他 Windows 常见问题

### 问题 2: `ModuleNotFoundError: No module named 'xxx'`

**原因**: 虚拟环境未激活或依赖未安装

**解决**:
```powershell
# 激活虚拟环境
.\venv\Scripts\Activate.ps1

# 安装依赖
pip install -r requirements.txt
```

### 问题 3: `无法加载文件，因为在此系统上禁止运行脚本`

**原因**: PowerShell 执行策略限制

**解决**:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### 问题 4: `端口 3000 已被占用`

**原因**: 之前的服务未正确关闭

**解决**:
```powershell
# 停止所有服务
.\app.ps1 stop

# 查找占用端口的进程
Get-NetTCPConnection -LocalPort 3000 -ErrorAction SilentlyContinue

# 强制停止进程
Stop-Process -Id <PID> -Force

# 或使用脚本
.\app.ps1 stop
.\app.ps1 calculator
```

### 问题 5: `python 不是内部或外部命令`

**原因**: Python 未安装或未添加到 PATH

**解决**:
1. 安装 Python 3.10+
2. 安装时勾选 "Add Python to PATH"
3. 或使用虚拟环境的 Python：
   ```powershell
   .\venv\Scripts\python.exe server.py
   ```

---

## 🚀 Windows 正确启动方式

### 推荐：使用启动脚本

```powershell
# 激活虚拟环境
.\venv\Scripts\Activate.ps1

# 启动 IES Agent 服务
.\app.ps1 ies_agent

# 启动 Calculator 服务
.\app.ps1 calculator

# 启动所有服务
.\app.ps1 all
```

### 不推荐：直接双击 server.py

❌ 避免直接双击 `server.py` 文件，可能导致：
- 环境变量未设置
- 工作目录不正确
- 虚拟环境未激活
- 参数传递问题

### 如果必须直接运行

```powershell
# 使用完整路径和虚拟环境 Python
C:\path\to\mcp_server\venv\Scripts\python.exe `
  C:\path\to\mcp_server\server.py

# 或设置环境变量后运行
$env:MCP_PORT=3000
C:\path\to\mcp_server\venv\Scripts\python.exe `
  C:\path\to\mcp_server\server.py
```

---

## 📝 检查清单

遇到问题时，按顺序检查：

- [ ] Python 3.10+ 已安装
- [ ] 虚拟环境已创建 (`venv\`)
- [ ] 虚拟环境已激活
- [ ] 依赖已安装 (`pip install -r requirements.txt`)
- [ ] 使用 `.\app.ps1` 而不是直接双击
- [ ] 代码已更新到最新版本 (`git pull`)
- [ ] 端口未被占用
- [ ] 防火墙允许 Python 访问网络

---

## 🆘 仍然无法解决？

1. **查看日志**:
   ```powershell
   Get-Content logs\app.log
   Get-Content logs\ies_agent.log -Tail 50
   ```

2. **完整错误信息**:
   ```powershell
   # 运行并捕获完整错误
   .\venv\Scripts\Activate.ps1
   python server.py 2>&1 | Out-File error.log
   Get-Content error.log
   ```

3. **重新安装**:
   ```powershell
   # 删除虚拟环境
   Remove-Item -Recurse -Force venv
   
   # 重新创建
   python -m venv venv
   .\venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

---

**最后更新**: 2026-04-02  
**修复版本**: 88c8b75  
**适用系统**: Windows 10/11
