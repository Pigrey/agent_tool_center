#!/bin/bash

# MCP Server 启动脚本
# 服务日志将记录到 logs/ 目录下

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"
PID_DIR="${SCRIPT_DIR}/pids"

# 创建目录
mkdir -p "${LOG_DIR}"
mkdir -p "${PID_DIR}"

# 激活虚拟环境（如果存在）
if [ -f "${SCRIPT_DIR}/venv/bin/activate" ]; then
    source "${SCRIPT_DIR}/venv/bin/activate"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 虚拟环境已激活" >> "${LOG_DIR}/app.log"
fi

# 启动参数，默认为 calculator
SERVICE="${1:-calculator}"
PORT="${2:-3000}"

start_service() {
    local name=$1
    local module=$2
    local port=$3
    local log_file="${LOG_DIR}/${name}.log"
    local pid_file="${PID_DIR}/${name}.pid"

    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 启动 ${name} MCP Server (端口：${port})..." >> "${log_file}"

    cd "${SCRIPT_DIR}"
    python -c "
from ${module} import mcp
import uvicorn
app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
" >> "${log_file}" 2>&1 &

    echo $! > "${pid_file}"
    echo "${name} MCP Server 已启动 (PID: $!), 端口：${port}"
    echo "日志文件：${log_file}"
}

stop_service() {
    local name=$1
    local pid_file="${PID_DIR}/${name}.pid"

    if [ -f "${pid_file}" ]; then
        local pid=$(cat "${pid_file}")
        if ps -p $pid > /dev/null 2>&1; then
            kill $pid
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] 停止 ${name} MCP Server (PID: ${pid})" >> "${LOG_DIR}/app.log"
            rm -f "${pid_file}"
            echo "${name} MCP Server 已停止"
        fi
    fi
}

case "${SERVICE}" in
    calculator)
        start_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" "${PORT}"
        ;;
    ies_agent)
        start_service "ies_agent" "server" "${PORT}"
        ;;
    stop)
        stop_service "calculator"
        stop_service "ies_agent"
        ;;
    all)
        start_service "ies_agent" "server" 3000
        sleep 1
        start_service "calculator" "ies.agent.tool.center.service.calculator_mcp.server" 3001
        ;;
    *)
        echo "未知服务：${SERVICE}"
        echo "用法：$0 [calculator|ies_agent|all|stop] [端口]"
        exit 1
        ;;
esac

echo "[$(date '+%Y-%m-%d %H:%M:%S')] 服务启动完成" >> "${LOG_DIR}/app.log"
