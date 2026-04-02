"""
Calculator MCP Server - 数值计算工具

提供基本的数学运算功能，包括加减乘除、幂运算、平方根等
"""

from mcp.server.fastmcp import FastMCP
import math

# 创建 FastMCP 实例，指定上下文根
mcp = FastMCP(
    "calculator_mcp",
    mount_path="/ies_agent_tool/calculator"
)


@mcp.tool()
def add(a: float, b: float) -> float:
    """
    加法运算

    Args:
        a: 第一个操作数
        b: 第二个操作数

    Returns:
        两数之和
    """
    return a + b


@mcp.tool()
def subtract(a: float, b: float) -> float:
    """
    减法运算

    Args:
        a: 被减数
        b: 减数

    Returns:
        两数之差
    """
    return a - b


@mcp.tool()
def multiply(a: float, b: float) -> float:
    """
    乘法运算

    Args:
        a: 第一个操作数
        b: 第二个操作数

    Returns:
        两数之积
    """
    return a * b


@mcp.tool()
def divide(a: float, b: float) -> float:
    """
    除法运算

    Args:
        a: 被除数
        b: 除数

    Returns:
        两数之商

    Raises:
        ValueError: 当除数为 0 时
    """
    if b == 0:
        raise ValueError("除数不能为 0")
    return a / b


@mcp.tool()
def power(base: float, exponent: float) -> float:
    """
    幂运算

    Args:
        base: 底数
        exponent: 指数

    Returns:
        base 的 exponent 次幂
    """
    return math.pow(base, exponent)


@mcp.tool()
def square_root(x: float) -> float:
    """
    平方根运算

    Args:
        x: 非负数

    Returns:
        x 的平方根

    Raises:
        ValueError: 当 x 为负数时
    """
    if x < 0:
        raise ValueError("不能对负数进行平方根运算")
    return math.sqrt(x)


@mcp.tool()
def modulo(a: float, b: float) -> float:
    """
    取模运算

    Args:
        a: 被模数
        b: 模数

    Returns:
        a 除以 b 的余数

    Raises:
        ValueError: 当模数为 0 时
    """
    if b == 0:
        raise ValueError("模数不能为 0")
    return a % b


@mcp.tool()
def average(*numbers: float) -> float:
    """
    计算平均值

    Args:
        numbers: 数值列表

    Returns:
        所有数值的平均值
    """
    if not numbers:
        return 0.0
    return sum(numbers) / len(numbers)


@mcp.tool()
def sum_range(start: int, end: int) -> int:
    """
    计算范围内所有整数的和

    Args:
        start: 起始整数
        end: 结束整数

    Returns:
        从 start 到 end 所有整数的和
    """
    return sum(range(start, end + 1))


@mcp.tool()
def factorial(n: int) -> int:
    """
    计算阶乘

    Args:
        n: 非负整数

    Returns:
        n 的阶乘

    Raises:
        ValueError: 当 n 为负数时
    """
    if n < 0:
        raise ValueError("阶乘仅对非负整数定义")
    return math.factorial(n)


@mcp.tool()
def is_prime(n: int) -> bool:
    """
    判断一个数是否为质数

    Args:
        n: 待判断的整数

    Returns:
        如果 n 是质数返回 True，否则返回 False
    """
    if n < 2:
        return False
    if n == 2:
        return True
    if n % 2 == 0:
        return False
    for i in range(3, int(math.sqrt(n)) + 1, 2):
        if n % i == 0:
            return False
    return True


@mcp.tool()
def gcd(a: int, b: int) -> int:
    """
    计算最大公约数

    Args:
        a: 第一个整数
        b: 第二个整数

    Returns:
        a 和 b 的最大公约数
    """
    return math.gcd(a, b)


@mcp.tool()
def lcm(a: int, b: int) -> int:
    """
    计算最小公倍数

    Args:
        a: 第一个整数
        b: 第二个整数

    Returns:
        a 和 b 的最小公倍数
    """
    return abs(a * b) // math.gcd(a, b)


@mcp.tool()
def calculate(expression: str) -> float:
    """
    计算数学表达式的值

    支持的基本运算：+ - * / ** ()

    Args:
        expression: 数学表达式字符串

    Returns:
        表达式的计算结果
    """
    # 只允许安全的字符
    allowed_chars = set("0123456789.+-*/() ")
    if not all(c in allowed_chars for c in expression):
        raise ValueError("表达式包含不允许的字符")

    try:
        # 使用 eval 但限制在安全的命名空间中
        result = eval(expression, {"__builtins__": {}}, {})
        return float(result)
    except Exception as e:
        raise ValueError(f"无效的表达式：{e}")


if __name__ == "__main__":
    import uvicorn
    import os
    import sys
    
    # 从环境变量读取端口，支持命令行参数和默认值
    # Windows 兼容：安全地获取命令行参数
    port = int(os.environ.get("MCP_PORT", 3000))  # 默认从环境变量读取
    
    # 如果环境变量未设置，尝试从命令行参数读取
    if "MCP_PORT" not in os.environ:
        try:
            if len(sys.argv) > 1 and sys.argv[1]:
                port = int(sys.argv[1])
        except (ValueError, IndexError):
            port = 3000  # 默认端口
    
    host = os.environ.get("MCP_HOST", "0.0.0.0")
    
    print(f"启动 MCP Server (HTTP 模式) - {host}:{port}")
    print(f"服务名称：calculator_mcp")
    print(f"按 Ctrl+C 停止服务")
    print("-" * 50)
    
    # 启动 MCP 服务器（HTTP 模式，用于调试）
    app = mcp.streamable_http_app()
    uvicorn.run(app, host=host, port=port, log_level="info")
