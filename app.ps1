# MCP Server 启动脚本 (Windows PowerShell)
# 支持 calculator 和 ies_agent 两种服务
#
# 用法:
#   .\app.ps1                    # 默认启动 calculator (端口 3000)
#   .\app.ps1 calculator         # 启动计算器服务
#   .\app.ps1 ies_agent          # 启动 IES Agent 服务
#   .\app.ps1 all                # 启动所有服务
#   .\app.ps1 stop               # 停止所有服务
#   .\app.ps1 restart            # 重启所有服务
#   .\app.ps1 status             # 查看服务状态
#   .\app.ps1 <service> <port>   # 指定端口启动
#   .\app.ps1 run <service>      # 前台运行 (用于调试)

$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Path
$LOG_DIR = Join-Path $SCRIPT_DIR "logs"
$PID_DIR = Join-Path $SCRIPT_DIR "pids"

# 创建目录
if (!(Test-Path $LOG_DIR)) { New-Item -ItemType Directory -Path $LOG_DIR | Out-Null }
if (!(Test-Path $PID_DIR)) { New-Item -ItemType Directory -Path $PID_DIR | Out-Null }

# 激活虚拟环境（如果存在）
function Activate-Venv {
    $venvActivate = Join-Path $SCRIPT_DIR "venv\Scripts\Activate.ps1"
    if (Test-Path $venvActivate) {
        & $venvActivate
        Write-Host "虚拟环境已激活"
    }
    # 添加项目根目录到 PYTHONPATH
    $env:PYTHONPATH = "$SCRIPT_DIR;$($env:PYTHONPATH)"
}

function Start-Service {
    param($name, $module, $port)
    
    $logFile = Join-Path $LOG_DIR "${name}.log"
    $pidFile = Join-Path $PID_DIR "${name}.pid"
    
    # 检查是否已在运行
    if (Test-Path $pidFile) {
        $pid = Get-Content $pidFile
        if (Get-Process -Id $pid -ErrorAction SilentlyContinue) {
            Write-Host "${name} MCP Server 已在运行 (PID: ${pid}, 端口：${port})"
            return
        }
        Remove-Item $pidFile
    }
    
    Activate-Venv
    
    $logMessage = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] 启动 ${name} MCP Server (端口：${port})..."
    Add-Content -Path $logFile -Value $logMessage
    
    $pythonCode = @"
from ${module} import mcp
import uvicorn
app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
"@
    
    $process = Start-Process -FilePath "python" -ArgumentList "-c", $pythonCode -PassThru -NoNewWindow
    $process.Id | Out-File -FilePath $pidFile -Encoding utf8
    
    Write-Host "${name} MCP Server 已启动 (PID: $($process.Id), 端口：${port})"
    Write-Host "日志文件：${logFile}"
}

function Stop-Service {
    param($name)
    
    $pidFile = Join-Path $PID_DIR "${name}.pid"
    
    if (Test-Path $pidFile) {
        $pid = Get-Content $pidFile
        $process = Get-Process -Id $pid -ErrorAction SilentlyContinue
        if ($process) {
            Stop-Process -Id $pid -Force
            Start-Sleep -Seconds 1
            $logMessage = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] 停止 ${name} MCP Server (PID: ${pid})"
            Add-Content -Path (Join-Path $LOG_DIR "app.log") -Value $logMessage
            Remove-Item $pidFile
            Write-Host "${name} MCP Server 已停止"
        } else {
            Remove-Item $pidFile
            Write-Host "${name} MCP Server 未运行 (清理 stale PID 文件)"
        }
    } else {
        Write-Host "${name} MCP Server 未运行"
    }
}

function Status-Service {
    param($name)
    
    $pidFile = Join-Path $PID_DIR "${name}.pid"
    
    if (Test-Path $pidFile) {
        $pid = Get-Content $pidFile
        if (Get-Process -Id $pid -ErrorAction SilentlyContinue) {
            Write-Host "${name}: 运行中 (PID: ${pid})"
            return $true
        } else {
            Write-Host "${name}: 未运行 (stale PID 文件)"
            return $false
        }
    } else {
        Write-Host "${name}: 未运行"
        return $false
    }
}

function Run-Service {
    param($name, $module, $port)
    
    $logFile = Join-Path $LOG_DIR "${name}.log"
    
    Activate-Venv
    
    $logMessage = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] 前台启动 ${name} MCP Server (端口：${port})..."
    Add-Content -Path $logFile -Value $logMessage
    
    Write-Host "前台运行 ${name} MCP Server (端口：${port}), 按 Ctrl+C 停止..."
    
    $pythonCode = @"
from ${module} import mcp
import uvicorn
app = mcp.streamable_http_app()
uvicorn.run(app, host='0.0.0.0', port=${port}, log_level='info')
"@
    
    python -c $pythonCode
}

# 主逻辑
$SERVICE = if ($args[0]) { $args[0] } else { "calculator" }
$PORT = if ($args[1]) { $args[1] } else { "3000" }

switch ($SERVICE) {
    "calculator" {
        Start-Service -name "calculator" -module "ies.agent.tool.center.service.calculator_mcp.server" -port $PORT
    }
    "ies_agent" {
        Start-Service -name "ies_agent" -module "server" -port $PORT
    }
    "run" {
        if ($args[1] -eq "calculator") {
            Run-Service -name "calculator" -module "ies.agent.tool.center.service.calculator_mcp.server" -port $args[2]
        } elseif ($args[1] -eq "ies_agent") {
            Run-Service -name "ies_agent" -module "server" -port $args[2]
        } else {
            Run-Service -name "calculator" -module "ies.agent.tool.center.service.calculator_mcp.server" -port $args[1]
        }
    }
    "stop" {
        Stop-Service -name "calculator"
        Stop-Service -name "ies_agent"
    }
    "restart" {
        Stop-Service -name "calculator"
        Stop-Service -name "ies_agent"
        Start-Sleep -Seconds 1
        Start-Service -name "calculator" -module "ies.agent.tool.center.service.calculator_mcp.server" -port $PORT
        Start-Service -name "ies_agent" -module "server" -port $PORT
    }
    "all" {
        Start-Service -name "ies_agent" -module "server" -port 3000
        Start-Sleep -Seconds 1
        Start-Service -name "calculator" -module "ies.agent.tool.center.service.calculator_mcp.server" -port 3001
    }
    "status" {
        Write-Host "=== MCP Server 状态 ==="
        Status-Service -name "ies_agent"
        Status-Service -name "calculator"
    }
    "help" {
        Write-Host "MCP Server 启动脚本 (Windows PowerShell)"
        Write-Host ""
        Write-Host "用法: .\app.ps1 [command] [options]"
        Write-Host ""
        Write-Host "命令:"
        Write-Host "  calculator [port]  启动计算器服务 (默认端口：3000)"
        Write-Host "  ies_agent [port]   启动 IES Agent 服务 (默认端口：3000)"
        Write-Host "  all                启动所有服务 (ies_agent:3000, calculator:3001)"
        Write-Host "  stop               停止所有服务"
        Write-Host "  restart [port]     重启所有服务"
        Write-Host "  status             查看服务状态"
        Write-Host "  run <service>      前台运行服务 (用于调试)"
        Write-Host "  help               显示帮助信息"
    }
    default {
        Write-Host "未知命令：${SERVICE}"
        Write-Host "使用 '.\app.ps1 help' 查看帮助"
        exit 1
    }
}

# 记录日志
if ($SERVICE -notin @("run", "status", "help")) {
    $logMessage = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] 操作完成：${SERVICE}"
    Add-Content -Path (Join-Path $LOG_DIR "app.log") -Value $logMessage
}
