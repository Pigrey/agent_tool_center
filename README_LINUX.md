# MCP Server - Linux 部署指南

## 📋 目录

- [快速开始](#快速开始)
- [手动启动](#手动启动)
- [systemd 服务 (推荐)](#systemd-服务-推荐)
- [故障排查](#故障排查)
- [API 测试](#api-测试)

---

## 🚀 快速开始

### 1. 环境要求

- Python 3.10+
- Linux (Ubuntu/Debian/CentOS/RHEL 等)
- 网络连接 (用于安装依赖)

### 2. 安装依赖

```bash
cd /path/to/mcp_server

# 创建虚拟环境
python3 -m venv venv

# 激活虚拟环境
source venv/bin/activate

# 安装依赖
pip install -r requirements.txt
```

### 3. 启动服务

```bash
# 赋予执行权限
chmod +x app-linux.sh

# 启动 IES Agent 服务 (端口 3000)
./app-linux.sh ies_agent

# 启动 Calculator 服务 (端口 3001)
./app-linux.sh calculator

# 启动所有服务
./app-linux.sh all
```

---

## 📖 手动启动

### 前台运行 (调试用)

```bash
# 直接运行 server.py
source venv/bin/activate
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"
python server.py

# 或指定端口
python server.py 8080
```

### 使用启动脚本

```bash
# 查看状态
./app-linux.sh status

# 启动服务
./app-linux.sh ies_agent 3000

# 前台运行 (日志直接打印)
./app-linux.sh run ies_agent

# 停止服务
./app-linux.sh stop

# 重启服务
./app-linux.sh restart
```

### 查看日志

```bash
# 实时查看日志
tail -f logs/ies_agent.log
tail -f logs/calculator.log

# 查看最近 50 行
tail -50 logs/ies_agent.log
```

---

## 🔧 systemd 服务 (推荐生产环境)

### 自动安装

```bash
# 使用脚本自动安装
./app-linux.sh install
```

这会创建两个 systemd 服务文件：
- `/etc/systemd/system/mcp-ies_agent.service`
- `/etc/systemd/system/mcp-calculator.service`

### 手动安装

1. **编辑服务文件** (替换占位符)

```bash
# 复制模板
cd /path/to/mcp_server

# 编辑服务文件，替换以下占位符:
# %USER% -> 当前用户名
# %GROUP% -> 当前用户组
# %SCRIPT_DIR% -> 脚本目录绝对路径
# %VENV_PATH% -> 虚拟环境 bin 目录
# %VENV_PYTHON% -> 虚拟环境 Python 路径

# 示例 (替换实际路径):
sudo cp systemd/mcp-ies_agent.service.template /etc/systemd/system/mcp-ies_agent.service
sudo nano /etc/systemd/system/mcp-ies_agent.service
```

2. **启用并启动服务**

```bash
# 重新加载 systemd
sudo systemctl daemon-reload

# 启用服务 (开机自启)
sudo systemctl enable mcp-ies_agent
sudo systemctl enable mcp-calculator

# 启动服务
sudo systemctl start mcp-ies_agent
sudo systemctl start mcp-calculator

# 查看状态
sudo systemctl status mcp-ies_agent
sudo systemctl status mcp-calculator
```

3. **服务管理命令**

```bash
# 停止服务
sudo systemctl stop mcp-ies_agent

# 重启服务
sudo systemctl restart mcp-ies_agent

# 查看日志
sudo journalctl -u mcp-ies_agent -f

# 禁用服务
sudo systemctl disable mcp-ies_agent
```

---

## 🐛 故障排查

### 1. 权限问题

```bash
# 确保脚本有执行权限
chmod +x app-linux.sh

# 确保日志目录可写
chmod 755 logs/
chmod 755 pids/
```

### 2. 端口被占用

```bash
# 查看端口占用
sudo ss -tuln | grep 3000
sudo lsof -i:3000

# 停止占用进程
sudo kill -9 $(sudo lsof -ti:3000)

# 或使用脚本
./app-linux.sh stop
```

### 3. 模块导入错误

```bash
# 测试模块导入
source venv/bin/activate
export PYTHONPATH="/path/to/mcp_server:$PYTHONPATH"
python -c "from server import mcp; print('OK')"
python -c "from ies.agent.tool.center.service.calculator_mcp.server import mcp; print('OK')"
```

### 4. 虚拟环境问题

```bash
# 重新创建虚拟环境
rm -rf venv
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

### 5. systemd 服务启动失败

```bash
# 查看详细错误
sudo systemctl status mcp-ies_agent
sudo journalctl -u mcp-ies_agent -n 50

# 手动测试启动命令
source venv/bin/activate
python -c "from server import mcp; import uvicorn; app = mcp.streamable_http_app(); uvicorn.run(app, host='0.0.0.0', port=3000, log_level='info')"
```

### 6. 依赖缺失

```bash
# 确保在虚拟环境中
source venv/bin/activate

# 重新安装依赖
pip install --upgrade pip
pip install -r requirements.txt

# 验证安装
pip list | grep -E "mcp|uvicorn|fastmcp"
```

---

## 📡 API 测试

### 使用 curl 测试

```bash
# 健康检查
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'

# 调用工具
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"health_check","arguments":{}}}'

# 计算器服务 (端口 3001)
curl -X POST http://localhost:3001/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"add","arguments":{"a":10,"b":20}}}'
```

### 使用 Python 测试

```python
import requests

# 列出所有工具
response = requests.post(
    "http://localhost:3000/mcp",
    json={"jsonrpc": "2.0", "id": 1, "method": "tools/list", "params": {}},
    headers={"Content-Type": "application/json"}
)
print(response.json())

# 调用工具
response = requests.post(
    "http://localhost:3000/mcp",
    json={"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "echo", "arguments": {"message": "Hello"}}},
    headers={"Content-Type": "application/json"}
)
print(response.json())
```

---

## 📊 监控和维护

### 查看进程

```bash
# 查看运行中的服务
ps aux | grep "uvicorn"

# 查看端口监听
sudo ss -tuln | grep -E "3000|3001"
```

### 资源监控

```bash
# 查看内存使用
ps -o pid,ppid,cmd,%mem,%cpu --sort=-%mem | grep python

# 查看打开的文件
sudo lsof -p $(cat pids/ies_agent.pid)
```

### 日志轮转 (可选)

创建 `/etc/logrotate.d/mcp-server`:

```
/path/to/mcp_server/logs/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 0644 user user
}
```

---

## 🔐 安全建议

1. **防火墙配置**

```bash
# 只允许本地访问 (默认)
# 如果需要远程访问，限制特定 IP
sudo ufw allow from 192.168.1.0/24 to any port 3000
sudo ufw allow from 192.168.1.0/24 to any port 3001
```

2. **使用反向代理 (生产环境)**

```nginx
# Nginx 配置示例
server {
    listen 80;
    server_name mcp.example.com;
    
    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

3. **启用 HTTPS**

```bash
# 使用 Let's Encrypt
sudo certbot --nginx -d mcp.example.com
```

---

## 📞 需要帮助？

```bash
# 显示帮助信息
./app-linux.sh help

# 查看版本
python -c "import mcp; print(mcp.__version__)"
```

---

## 📝 文件结构

```
mcp_server/
├── app-linux.sh              # Linux 启动脚本
├── server.py                 # IES Agent MCP 服务
├── requirements.txt          # Python 依赖
├── logs/                     # 日志目录
│   ├── ies_agent.log
│   └── calculator.log
├── pids/                     # PID 文件目录
├── systemd/                  # systemd 服务模板
│   ├── mcp-ies_agent.service.template
│   └── mcp-calculator.service.template
└── ies/
    └── agent/
        └── tool/
            └── center/
                └── service/
                    └── calculator_mcp/
                        └── server.py  # Calculator MCP 服务
```

---

**最后更新**: 2026-04-02
**适用版本**: Linux (Ubuntu/Debian/CentOS/RHEL)
