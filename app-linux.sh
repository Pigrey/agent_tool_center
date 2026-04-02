#!/bin/bash

# MCP Server 启动脚本 (Linux 专用)
# 支持 calculator 和 ies_agent 两种服务
#
# 用法:
#   ./app-linux.sh                  # 默认启动 calculator (端口 3000)
#   ./app-linux.sh calculator       # 启动计算器服务
#   ./app-linux.sh ies_agent        # 启动 IES Agent 服务
#   ./app-linux.sh all              # 启动所有服务
#   ./app-linux.sh stop             # 停止所有服务
#   ./app-linux.sh restart          # 重启所有服务
#   ./app-linux.sh status           # 查看服务状态
#   ./app-linux.sh <service> <port> # 指定端口启动
#   ./app-linux.sh run <service>    # 前台运行 (用于调试/systemd)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"
PID_DIR="${SCRIPT_DIR}/pids"

# 颜色输出 (检测终端是否支持)
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    NC='\033[0m'
else
    RED=''
    GREEN=''
    YELLOW=''
    NC=''
fi

# 创建目录
mkdir -p "${LOG_DIR}"
mkdir -p "${PID_DIR}"

# 激活虚拟环境（如果存在）
activate_venv() {
    if [ -f "${SCRIPT_DIR}/venv/bin/activate" ]; then
        source "${SCRIPT_DIR}/venv/bin/activate"
        echo -e "${GREEN}[INFO]${NC} 虚拟环境已激活"
    else
        echo -e "${YELLOW}[WARN]${NC} 虚拟环境不存在，使用系统 Python"
    fi
    # 添加项目根目录到 PYTHONPATH，使 ies 模块可被导入
    export PYTHONPATH="${SCRIPT_DIR}:${PYTHONPATH}"
    echo -e "${GREEN}[INFO]${NC} PYTHONPATH 已设置：${SCRIPT_DIR}"
}

# 检查端口是否被占用
check_port() {
    local port=$1
    if command -v ss &> /dev/null; then
        if ss -tuln | grep -q ":${port} "; then
            return 0  # 端口被占用
        fi
    elif command -v netstat &> /dev/null; then
        if netstat -tuln | grep -q ":${port} "; then
            return 0  # 端口被占用
        fi
    fi
    return 1  # 端口可用
}

# 获取占用端口的 PID
get_pid_by_port() {
    local port=$1
    if command -v lsof &> /dev/null; then
        lsof -ti:${port} 2>/dev/null
    elif command -v fuser &> /dev/null; then
        fuser ${port}/tcp 2>/dev/null
    fi
}

# 检查进程是否运行
is_process_running() {
    local pid=$1
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        return 0
    fi
    return 1
}

start_service() {
    local name=$1
    local module=$2
    local port=$3
    local log_file="${LOG_DIR}/${name}.log"
    local pid_file="${PID_DIR}/${name}.pid"

    # 检查是否已在运行
    if [ -f "${pid_file}" ]; then
        local pid=$(cat "${pid_file}")
        if is_process_running "$pid"; then
            echo -e "${GREEN}${name} MCP Server 已在运行${NC} (PID: ${pid}, 端口：${port})"
            return 0
        fi
        rm -f "${pid_file}"
    fi

    # 检查端口是否被占用
    if check_port "$port"; then
        local existing_pid=$(get_pid_by_port "$port")
        if [ -n "$existing_pid" ]; then
            echo -e "${RED}错误：端口 ${port} 已被进程 ${existing_pid} 占用${NC}"
            echo -e "${YELLOW}提示：使用不同端口或先停止占用进程${NC}"
            return 1
        fi
    fi

    activate_venv

    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 启动 ${name} MCP Server (端口：${port})..." >> "${log_file}"

    cd "${SCRIPT_DIR}"
    
    # 后台运行，日志重定向
    nohup python -c "
from ${module} import mcp
import uvicorn
import sys
import os

# 配置日志输出到 stdout
os.environ['UVICORN_LOG_LEVEL'] = 'info'

app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
" >> "${log_file}" 2>&1 &

    local pid=$!
    echo "${pid}" > "${pid_file}"
    
    # 等待进程启动
    sleep 1
    
    if is_process_running "$pid"; then
        echo -e "${GREEN}${name} MCP Server 已启动${NC} (PID: ${pid}, 端口：${port})"
        echo -e "${YELLOW}日志文件：${log_file}${NC}"
        echo -e "查看实时日志：${YELLOW}tail -f ${log_file}${NC}"
    else
        echo -e "${RED}${name} MCP Server 启动失败${NC}"
        echo -e "${YELLOW}查看错误日志：${log_file}${NC}"
        tail -20 "${log_file}"
        return 1
    fi
}

stop_service() {
    local name=$1
    local pid_file="${PID_DIR}/${name}.pid"

    if [ -f "${pid_file}" ]; then
        local pid=$(cat "${pid_file}")
        if is_process_running "$pid"; then
            echo -e "${YELLOW}正在停止 ${name} MCP Server (PID: ${pid})...${NC}"
            kill "$pid" 2>/dev/null
            
            # 等待进程退出
            local count=0
            while is_process_running "$pid" && [ $count -lt 10 ]; do
                sleep 1
                count=$((count + 1))
            done
            
            # 如果还在运行，强制终止
            if is_process_running "$pid"; then
                echo -e "${YELLOW}进程未响应，强制终止...${NC}"
                kill -9 "$pid" 2>/dev/null
            fi
            
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] 停止 ${name} MCP Server (PID: ${pid})" >> "${LOG_DIR}/app.log"
            rm -f "${pid_file}"
            echo -e "${GREEN}${name} MCP Server 已停止${NC}"
        else
            rm -f "${pid_file}"
            echo -e "${YELLOW}${name} MCP Server 未运行${NC} (清理 stale PID 文件)"
        fi
    else
        # 尝试通过端口查找进程
        local port=$2
        if [ -n "$port" ]; then
            local pid=$(get_pid_by_port "$port")
            if [ -n "$pid" ]; then
                echo -e "${YELLOW}发现 ${name} 运行在端口 ${port} (PID: ${pid})，停止中...${NC}"
                kill "$pid" 2>/dev/null
                sleep 1
                if is_process_running "$pid"; then
                    kill -9 "$pid" 2>/dev/null
                fi
                echo -e "${GREEN}${name} MCP Server 已停止${NC}"
                return
            fi
        fi
        echo -e "${YELLOW}${name} MCP Server 未运行${NC}"
    fi
}

status_service() {
    local name=$1
    local pid_file="${PID_DIR}/${name}.pid"

    if [ -f "${pid_file}" ]; then
        local pid=$(cat "${pid_file}")
        if is_process_running "$pid"; then
            echo -e "${GREEN}${name}: 运行中${NC} (PID: ${pid})"
            return 0
        else
            echo -e "${YELLOW}${name}: 未运行${NC} (stale PID 文件)"
            return 1
        fi
    else
        echo -e "${YELLOW}${name}: 未运行${NC}"
        return 1
    fi
}

run_service() {
    local name=$1
    local module=$2
    local port=$3
    local log_file="${LOG_DIR}/${name}.log"

    activate_venv

    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 前台启动 ${name} MCP Server (端口：${port})..." >> "${log_file}"
    echo -e "${GREEN}前台运行 ${name} MCP Server (端口：${port})${NC}"
    echo -e "${YELLOW}按 Ctrl+C 停止${NC}"
    echo ""

    cd "${SCRIPT_DIR}"
    python -c "
from ${module} import mcp
import uvicorn
app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
"
}

# systemd 服务安装
install_systemd() {
    local service_name=$1
    local module=$2
    local port=$3
    
    cat > /etc/systemd/system/mcp-${service_name}.service << EOF
[Unit]
Description=MCP ${service_name} Service
After=network.target

[Service]
Type=simple
User=${USER}
WorkingDirectory=${SCRIPT_DIR}
Environment="PATH=/usr/bin:/usr/local/bin"
Environment="PYTHONPATH=${SCRIPT_DIR}"
ExecStart=${SCRIPT_DIR}/venv/bin/python -c "from ${module} import mcp; import uvicorn; app = mcp.streamable_http_app(); uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')"
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

    echo -e "${GREEN}systemd 服务文件已创建：/etc/systemd/system/mcp-${service_name}.service${NC}"
    echo -e "${YELLOW}启用服务：${NC}sudo systemctl enable mcp-${service_name}"
    echo -e "${YELLOW}启动服务：${NC}sudo systemctl start mcp-${service_name}"
    echo -e "${YELLOW}查看状态：${NC}sudo systemctl status mcp-${service_name}"
}

# 主逻辑
SERVICE="${1:-calculator}"
PORT="${2:-3000}"

case "${SERVICE}" in
    calculator)
        start_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" "${PORT}"
        ;;
    ies_agent)
        start_service "ies_agent" "server" "${PORT}"
        ;;
    run)
        # 前台运行模式
        if [ "$2" = "calculator" ]; then
            run_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" "${3:-3000}"
        elif [ "$2" = "ies_agent" ]; then
            run_service "ies_agent" "server" "${3:-3000}"
        else
            run_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" "${2:-3000}"
        fi
        ;;
    stop)
        stop_service "calculator" "3000"
        stop_service "ies_agent" "3000"
        ;;
    restart)
        stop_service "calculator" "3000"
        stop_service "ies_agent" "3000"
        sleep 1
        start_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" "${PORT}"
        start_service "ies_agent" "server" "${PORT}"
        ;;
    all)
        start_service "ies_agent" "server" 3000
        sleep 1
        start_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" 3001
        ;;
    status)
        echo -e "=== MCP Server 状态 ==="
        status_service "ies_agent"
        status_service "calculator"
        ;;
    install)
        # 安装 systemd 服务
        if [ "$EUID" -eq 0 ]; then
            echo -e "${RED}错误：请不要以 root 用户运行 install 命令${NC}"
            echo -e "${YELLOW}请使用普通用户运行，脚本会自动创建需要 sudo 的服务文件${NC}"
            exit 1
        fi
        install_systemd "calculator" "ies.agent.tool.center.service.calculator_mcp.server" 3000
        install_systemd "ies_agent" "server" 3001
        ;;
    help|--help|-h)
        echo -e "${GREEN}MCP Server 启动脚本 (Linux)${NC}"
        echo ""
        echo -e "${YELLOW}用法:${NC} $0 [command] [options]"
        echo ""
        echo -e "${YELLOW}命令:${NC}"
        echo "  calculator [port]  启动计算器服务 (默认端口：3000)"
        echo "  ies_agent [port]   启动 IES Agent 服务 (默认端口：3000)"
        echo "  all                启动所有服务 (ies_agent:3000, calculator:3001)"
        echo "  stop               停止所有服务"
        echo "  restart [port]     重启所有服务"
        echo "  status             查看服务状态"
        echo "  run <service>      前台运行服务 (用于调试/systemd)"
        echo "  install            安装 systemd 服务 (开机自启)"
        echo "  help               显示帮助信息"
        echo ""
        echo -e "${YELLOW}示例:${NC}"
        echo "  $0                 # 启动 calculator (端口 3000)"
        echo "  $0 calculator 8080 # 启动 calculator (端口 8080)"
        echo "  $0 run ies_agent   # 前台运行 ies_agent"
        echo "  $0 install         # 安装 systemd 服务"
        ;;
    *)
        echo -e "${RED}未知命令：${SERVICE}${NC}"
        echo -e "使用 '${YELLOW}$0 help${NC}' 查看帮助"
        exit 1
        ;;
esac

# 后台模式时记录日志
if [ "${SERVICE}" != "run" ] && [ "${SERVICE}" != "status" ] && [ "${SERVICE}" != "help" ] && [ "${SERVICE}" != "--help" ] && [ "${SERVICE}" != "-h" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 操作完成：${SERVICE}" >> "${LOG_DIR}/app.log"
fi
