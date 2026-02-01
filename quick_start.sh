#!/bin/bash

################################################################################
# VPS 快速启动脚本
# 用于快速下载和执行VPS初始化脚本
################################################################################

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 脚本URL（根据实际情况修改）
SCRIPT_URL="https://raw.githubusercontent.com/yourusername/yourrepo/main/vps_init.sh"
SCRIPT_NAME="vps_init.sh"

################################################################################
# 打印横幅
################################################################################
print_banner() {
    echo ""
    echo "========================================"
    echo "  VPS Debian 13 快速启动脚本"
    echo "========================================"
    echo ""
}

################################################################################
# 检查root权限
################################################################################
check_root() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "${RED}错误: 此脚本必须以root权限运行${NC}"
        echo "请使用: sudo $0"
        exit 1
    fi
}

################################################################################
# 检查依赖
################################################################################
check_dependencies() {
    echo -e "${BLUE}[检查]${NC} 检查必要工具..."
    
    local missing_tools=()
    
    for tool in curl wget; do
        if ! command -v $tool &> /dev/null; then
            missing_tools+=($tool)
        fi
    done
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        echo -e "${YELLOW}[警告]${NC} 缺少工具: ${missing_tools[*]}"
        echo "正在安装..."
        apt-get update
        apt-get install -y ${missing_tools[*]}
    fi
    
    echo -e "${GREEN}[完成]${NC} 依赖检查完成"
}

################################################################################
# 下载初始化脚本
################################################################################
download_script() {
    echo -e "${BLUE}[下载]${NC} 下载VPS初始化脚本..."
    
    # 尝试使用curl下载
    if command -v curl &> /dev/null; then
        curl -fsSL ${SCRIPT_URL} -o ${SCRIPT_NAME}
    # 尝试使用wget下载
    elif command -v wget &> /dev/null; then
        wget -q ${SCRIPT_URL} -O ${SCRIPT_NAME}
    else
        echo -e "${RED}[错误]${NC} 无法找到curl或wget工具"
        exit 1
    fi
    
    if [ ! -f ${SCRIPT_NAME} ]; then
        echo -e "${RED}[错误]${NC} 脚本下载失败"
        echo "请检查网络连接或手动上传 ${SCRIPT_NAME} 文件"
        exit 1
    fi
    
    echo -e "${GREEN}[完成]${NC} 脚本下载成功"
}

################################################################################
# 添加执行权限
################################################################################
add_execute_permission() {
    echo -e "${BLUE}[权限]${NC} 添加执行权限..."
    chmod +x ${SCRIPT_NAME}
    echo -e "${GREEN}[完成]${NC} 权限设置完成"
}

################################################################################
# 执行初始化脚本
################################################################################
execute_init_script() {
    echo ""
    echo -e "${YELLOW}[开始]${NC} 准备执行VPS初始化..."
    echo ""
    echo -e "${BLUE}提示:${NC} 初始化过程可能需要10-30分钟，请耐心等待"
    echo -e "${BLUE}提示:${NC} 日志将保存在 /var/log/vps_init_*.log"
    echo ""
    read -p "是否继续？(y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "已取消初始化"
        exit 0
    fi
    
    echo ""
    echo -e "${GREEN}[执行]${NC} 开始执行VPS初始化脚本..."
    echo ""
    
    # 执行初始化脚本
    bash ${SCRIPT_NAME}
    
    local exit_code=$?
    
    echo ""
    if [ $exit_code -eq 0 ]; then
        echo -e "${GREEN}[成功]${NC} VPS初始化完成！"
    else
        echo -e "${RED}[失败]${NC} VPS初始化失败，退出码: $exit_code"
        echo "请查看日志文件了解详情"
    fi
}

################################################################################
# 显示后续步骤
################################################################################
show_next_steps() {
    echo ""
    echo "========================================"
    echo "  后续步骤"
    echo "========================================"
    echo ""
    echo "1. 访问1Panel管理面板"
    echo "   查看端口: sudo 1pctl port"
    echo "   查看入口: sudo 1pctl entrance"
    echo ""
    echo "2. 修改密码"
    echo "   系统用户: sudo passwd <username>"
    echo "   1Panel: sudo 1pctl update password"
    echo ""
    echo "3. 配置防火墙（如需要）"
    echo "   sudo ufw status"
    echo ""
    echo "4. 查看服务状态"
    echo "   Docker: sudo systemctl status docker"
    echo "   1Panel: sudo systemctl status 1panel"
    echo "   OpenResty: sudo systemctl status openresty"
    echo "   Fail2ban: sudo systemctl status fail2ban"
    echo ""
    echo "5. 验证Docker和Docker Compose"
    echo "   查看Docker版本: docker --version"
    echo "   查看Compose版本: docker-compose version"
    echo "   查看Compose插件: docker compose version"
    echo ""
    echo "6. 验证BBR3网络优化"
    echo "   查看拥塞控制算法: sysctl net.ipv4.tcp_congestion_control"
    echo "   查看可用算法: cat /proc/sys/net/ipv4/tcp_available_congestion_control"
    echo ""
    echo "7. 如果OpenResty自动安装失败，可手动安装"
    echo "   使用CLI: sudo 1pctl app install openresty"
    echo "   或Web界面: 登录1Panel -> 应用商店 -> 搜索OpenResty"
    echo "   安装后运行: bash fail2ban-update-openresty.sh"
    echo ""
    echo "========================================"
    echo ""
}

################################################################################
# 主函数
################################################################################
main() {
    print_banner
    check_root
    check_dependencies
    
    # 检查脚本是否已存在
    if [ -f ${SCRIPT_NAME} ]; then
        echo -e "${YELLOW}[提示]${NC} 检测到 ${SCRIPT_NAME} 已存在"
        read -p "是否重新下载？(y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            download_script
        fi
    else
        download_script
    fi
    
    add_execute_permission
    execute_init_script
    show_next_steps
}

################################################################################
# 执行主函数
################################################################################
main "$@"
