# MCP Server Project

基于 FastMCP 框架的 MCP 服务器项目，提供数值计算等工具服务。

## 项目结构

```
mcp_server/
├── ies/
│   └── agent/
│       └── tool/
│           └── center/
│               └── service/
│                   └── calculator_mcp/
│                       ├── __init__.py
│                       └── server.py          # 计算器 MCP 服务
├── app.sh                                      # 启动脚本
├── server.py                                   # IES Agent MCP 服务
├── test_client.py                              # 测试客户端
└── requirements.txt                            # 依赖
```

## 快速开始

### 1. 安装依赖

```bash
pip install -r requirements.txt
```

### 2. 启动服务

```bash
# 启动计算器服务 (默认端口 3000)
./app.sh calculator

# 启动 IES Agent 服务
./app.sh ies_agent

# 启动所有服务
./app.sh all

# 停止所有服务
./app.sh stop
```

### 3. 测试连接

```bash
# 本地测试
python test_client.py --host localhost --port 3000 --path /mcp

# 域名测试 (部署后)
python test_client.py --host kwesit.huawei.cn --port 443 --secure --path /mcp
```

## 服务说明

### Calculator MCP (`calculator_mcp`)

提供数值计算工具，包含 14 个计算函数：

| 工具 | 说明 |
|------|------|
| `add` | 加法 |
| `subtract` | 减法 |
| `multiply` | 乘法 |
| `divide` | 除法 |
| `power` | 幂运算 |
| `square_root` | 平方根 |
| `modulo` | 取模 |
| `average` | 平均值 |
| `sum_range` | 范围和 |
| `factorial` | 阶乘 |
| `is_prime` | 质数判断 |
| `gcd` | 最大公约数 |
| `lcm` | 最小公倍数 |
| `calculate` | 表达式计算 |

**上下文根**: `/ies_agent_tool/calculator`

### IES Agent MCP (`server.py`)

基础 MCP 服务，提供健康检查等工具。

**上下文根**: `/ies_agent_tool`

## 部署说明

### 容器部署

服务设计为可通过域名访问，部署时配置：

- **域名**: kwesit.huawei.cn
- **端口**: 443 (HTTPS)
- **路径**: `/ies_agent_tool` 或 `/ies_agent_tool/calculator`

### 日志

服务日志位于 `logs/` 目录：
- `calculator.log` - 计算器服务日志
- `ies_agent.log` - IES Agent 服务日志
- `app.log` - 应用总日志
