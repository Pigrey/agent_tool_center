#!/bin/bash

# MCP Server 启动脚本
# 支持 calculator 和 ies_agent 两种服务
#
# 用法:
#   ./app.sh                    # 默认启动 calculator (端口 3000)
#   ./app.sh calculator         # 启动计算器服务
#   ./app.sh ies_agent          # 启动 IES Agent 服务
#   ./app.sh all                # 启动所有服务
#   ./app.sh stop               # 停止所有服务
#   ./app.sh restart            # 重启所有服务
#   ./app.sh status             # 查看服务状态
#   ./app.sh <service> <port>   # 指定端口启动
#   ./app.sh run <service>      # 前台运行 (用于调试/Docker)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"
PID_DIR="${SCRIPT_DIR}/pids"

# 创建目录
mkdir -p "${LOG_DIR}"
mkdir -p "${PID_DIR}"

# 激活虚拟环境（如果存在）
activate_venv() {
    if [ -f "${SCRIPT_DIR}/venv/bin/activate" ]; then
        source "${SCRIPT_DIR}/venv/bin/activate"
    elif [ -f "${SCRIPT_DIR}/venv/Scripts/activate" ]; then
        # Windows Git Bash
        source "${SCRIPT_DIR}/venv/Scripts/activate"
    fi
    # 添加项目根目录到 PYTHONPATH，使 ies 模块可被导入
    export PYTHONPATH="${SCRIPT_DIR}:${PYTHONPATH}"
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
        # Windows Git Bash 兼容：ps -W 检查 Windows 进程
        if ps -p $pid > /dev/null 2>&1 || ps -W | grep -q "^ *$pid"; then
            echo "${name} MCP Server 已在运行 (PID: ${pid}, 端口：${port})"
            return 0
        fi
        rm -f "${pid_file}"
    fi

    activate_venv

    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 启动 ${name} MCP Server (端口：${port})..." >> "${log_file}"

    cd "${SCRIPT_DIR}"
    # Windows 兼容：使用 pythonw 避免弹出控制台窗口（可选）
    python -c "
from ${module} import mcp
import uvicorn
app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
" >> "${log_file}" 2>&1 &

    echo $! > "${pid_file}"
    echo "${name} MCP Server 已启动 (PID: $!, 端口：${port})"
    echo "日志文件：${log_file}"
}

stop_service() {
    local name=$1
    local pid_file="${PID_DIR}/${name}.pid"

    if [ -f "${pid_file}" ]; then
        local pid=$(cat "${pid_file}")
        if ps -p $pid > /dev/null 2>&1; then
            kill $pid 2>/dev/null
            sleep 1
            if ps -p $pid > /dev/null 2>&1; then
                kill -9 $pid 2>/dev/null
            fi
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] 停止 ${name} MCP Server (PID: ${pid})" >> "${LOG_DIR}/app.log"
            rm -f "${pid_file}"
            echo "${name} MCP Server 已停止"
        else
            rm -f "${pid_file}"
            echo "${name} MCP Server 未运行 (清理 stale PID 文件)"
        fi
    else
        echo "${name} MCP Server 未运行"
    fi
}

status_service() {
    local name=$1
    local pid_file="${PID_DIR}/${name}.pid"

    if [ -f "${pid_file}" ]; then
        local pid=$(cat "${pid_file}")
        if ps -p $pid > /dev/null 2>&1; then
            echo "${name}: 运行中 (PID: ${pid})"
            return 0
        else
            echo "${name}: 未运行 (stale PID 文件)"
            return 1
        fi
    else
        echo "${name}: 未运行"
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
    echo "前台运行 ${name} MCP Server (端口：${port}), 按 Ctrl+C 停止..."

    cd "${SCRIPT_DIR}"
    exec python -c "
from ${module} import mcp
import uvicorn
app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
"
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
        stop_service "calculator"
        stop_service "ies_agent"
        ;;
    restart)
        stop_service "calculator"
        stop_service "ies_agent"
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
        echo "=== MCP Server 状态 ==="
        status_service "ies_agent"
        status_service "calculator"
        ;;
    help|--help|-h)
        echo "MCP Server 启动脚本"
        echo ""
        echo "用法: $0 [command] [options]"
        echo ""
        echo "命令:"
        echo "  calculator [port]  启动计算器服务 (默认端口：3000)"
        echo "  ies_agent [port]   启动 IES Agent 服务 (默认端口：3000)"
        echo "  all                启动所有服务 (ies_agent:3000, calculator:3001)"
        echo "  stop               停止所有服务"
        echo "  restart [port]     重启所有服务"
        echo "  status             查看服务状态"
        echo "  run <service>      前台运行服务 (用于调试/Docker)"
        echo "  help               显示帮助信息"
        echo ""
        echo "示例:"
        echo "  $0                 # 启动 calculator (端口 3000)"
        echo "  $0 calculator 8080 # 启动 calculator (端口 8080)"
        echo "  $0 run calculator  # 前台运行 calculator"
        ;;
    *)
        echo "未知命令：${SERVICE}"
        echo "使用 '$0 help' 查看帮助"
        exit 1
        ;;
esac

# 后台模式时记录日志
if [ "${SERVICE}" != "run" ] && [ "${SERVICE}" != "status" ] && [ "${SERVICE}" != "help" ] && [ "${SERVICE}" != "--help" ] && [ "${SERVICE}" != "-h" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 操作完成: ${SERVICE}" >> "${LOG_DIR}/app.log"
fi
