# MCP Server - 跨平台部署指南

基于 FastMCP 框架的 MCP 服务器项目，提供数值计算和 Agent 工具服务。

## 📁 项目结构

```
mcp_server/
├── ies/
│   └── agent/
│       └── tool/
│           └── center/
│               └── service/
│                   └── calculator_mcp/
│                       └── server.py          # 计算器 MCP 服务
├── server.py                                   # IES Agent MCP 服务
├── app.sh                                      # macOS/Linux 启动脚本
├── app-linux.sh                                # Linux 专用启动脚本
├── app.ps1                                     # Windows PowerShell 启动脚本
├── test_client.py                              # 测试客户端
├── requirements.txt                            # Python 依赖
├── README_CROSS_PLATFORM.md                    # 跨平台总结
├── README_LINUX.md                             # Linux 部署指南
└── systemd/                                    # systemd 服务模板
```

## 🚀 快速开始

### 1. 安装依赖

```bash
python3 -m venv venv
source venv/bin/activate  # Windows: .\venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

### 2. 启动服务

**macOS:**
```bash
./app.sh ies_agent
```

**Linux:**
```bash
chmod +x app-linux.sh
./app-linux.sh ies_agent
```

**Windows (PowerShell):**
```powershell
.\app.ps1 ies_agent
```

### 3. 测试连接

```bash
python test_client.py --host localhost --port 3000
```

## 📚 详细文档

- **跨平台指南**: [README_CROSS_PLATFORM.md](README_CROSS_PLATFORM.md)
- **Linux 部署**: [README_LINUX.md](README_LINUX.md)
- **平台对比**: [README_PLATFORM.md](README_PLATFORM.md)

## 🔧 常用命令

```bash
# 查看状态
./app.sh status              # macOS
./app-linux.sh status        # Linux
.\app.ps1 status             # Windows

# 启动所有服务
./app.sh all                 # macOS
./app-linux.sh all           # Linux
.\app.ps1 all                # Windows

# 前台调试 (日志直接打印)
./app.sh run ies_agent       # macOS
./app-linux.sh run ies_agent # Linux
.\app.ps1 run ies_agent      # Windows

# 停止服务
./app.sh stop                # macOS
./app-linux.sh stop          # Linux
.\app.ps1 stop               # Windows
```

## 🛠️ 直接运行 server.py

```bash
source venv/bin/activate
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"

# 默认端口 3000
python server.py

# 指定端口
python server.py 8080

# 使用环境变量
MCP_PORT=9000 python server.py
```

## 📡 API 测试

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```

## 🌐 提供的工具

### IES Agent 服务 (端口 3000)

- `health_check()` - 健康检查
- `get_server_info()` - 获取服务器信息
- `echo(message)` - 回显测试

### Calculator 服务 (端口 3001)

- `add(a, b)` - 加法
- `subtract(a, b)` - 减法
- `multiply(a, b)` - 乘法
- `divide(a, b)` - 除法
- `power(base, exponent)` - 幂运算
- `square_root(x)` - 平方根
- `modulo(a, b)` - 取模
- `average(*numbers)` - 平均值
- `factorial(n)` - 阶乘
- `is_prime(n)` - 质数判断
- `gcd(a, b)` - 最大公约数
- `lcm(a, b)` - 最小公倍数
- `calculate(expression)` - 表达式计算

## 🔐 生产环境部署

### Linux systemd 服务

```bash
# 自动安装
./app-linux.sh install

# 手动启用
sudo systemctl enable mcp-ies_agent
sudo systemctl start mcp-ies_agent
sudo systemctl status mcp-ies_agent
```

详细步骤参考 [README_LINUX.md](README_LINUX.md)

## 🐛 常见问题

### ModuleNotFoundError: No module named 'ies'

确保设置了 PYTHONPATH：

```bash
# macOS/Linux
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"

# Windows PowerShell
$env:PYTHONPATH="C:\path\to\mcp_server;$env:PYTHONPATH"
```

### 端口被占用

```bash
# 查看占用
lsof -ti:3000

# 停止占用进程
kill -9 $(lsof -ti:3000)
```

## 📝 开发说明

### 添加新的 MCP 服务

1. 在 `ies/agent/tool/center/service/` 下创建新目录
2. 创建 `server.py` 并使用 `@mcp.tool()` 装饰器定义工具
3. 在启动脚本中添加新服务的启动命令

### 修改端口

```bash
# 临时修改
./app.sh ies_agent 8080

# 环境变量
MCP_PORT=8080 python server.py
```

## 📄 License

MIT
