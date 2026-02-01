#!/bin/bash

################################################################################
# Fail2ban OpenResty 配置更新脚本
# 功能：在通过1Panel安装OpenResty后，更新Fail2ban以监控OpenResty日志
# 使用方法: sudo bash fail2ban-update-openresty.sh
################################################################################

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Fail2ban OpenResty 配置更新${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# 检查root权限
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}错误: 此脚本必须以root权限运行${NC}"
    echo "请使用: sudo $0"
    exit 1
fi

# 检测1Panel OpenResty日志路径
echo -e "${YELLOW}[检测]${NC} 正在检测1Panel OpenResty日志路径..."

OPENRESTY_LOG_PATHS=""

# 1Panel OpenResty 常见日志路径
declare -a possible_paths=(
    "/opt/1panel/apps/openresty/openresty/nginx/logs/error.log"
    "/opt/1panel/apps/openresty/openresty/logs/error.log"
    "/opt/1panel/apps/openresty/*/nginx/logs/error.log"
    "/usr/local/openresty/nginx/logs/error.log"
    "/var/log/nginx/error.log"
)

for path_pattern in "${possible_paths[@]}"; do
    # 支持通配符
    for path in $path_pattern; do
        if [ -f "$path" ]; then
            if [ -z "$OPENRESTY_LOG_PATHS" ]; then
                OPENRESTY_LOG_PATHS="$path"
            else
                OPENRESTY_LOG_PATHS="$OPENRESTY_LOG_PATHS
        $path"
            fi
            echo -e "${GREEN}[找到]${NC} $path"
        fi
    done
done

if [ -z "$OPENRESTY_LOG_PATHS" ]; then
    echo -e "${YELLOW}[警告]${NC} 未检测到OpenResty日志文件"
    echo "请确认已在1Panel中安装OpenResty"
    echo ""
    echo "是否继续配置默认路径？(y/n)"
    read -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 0
    fi
    OPENRESTY_LOG_PATHS="/opt/1panel/apps/openresty/openresty/nginx/logs/error.log"
fi

echo ""
echo -e "${YELLOW}[配置]${NC} 更新Fail2ban配置..."

# 备份原配置
if [ -f /etc/fail2ban/jail.local ]; then
    cp /etc/fail2ban/jail.local /etc/fail2ban/jail.local.backup.$(date +%Y%m%d_%H%M%S)
    echo -e "${GREEN}[备份]${NC} 已备份原配置"
fi

# 更新或创建过滤器配置
cat > /etc/fail2ban/filter.d/nginx-openresty.conf <<'EOF'
[Definition]
failregex = ^<HOST> -.*"(GET|POST|HEAD).*HTTP.*"(401|403|404)
            ^<HOST> -.*"(GET|POST|HEAD).*HTTP.*"(400|499)
            ^<HOST> - \- \- \[.*\] ".*" (4[0-9]{2}|5[0-9]{2}) .*$
            limiting requests, excess:.* by zone.*client: <HOST>
            *http forbidden request.*client: <HOST>
            directory index of.*is forbidden.*client: <HOST>
ignoreregex =
EOF

# 更新jail.local中的OpenResty配置
cat > /etc/fail2ban/jail.d/openresty.conf <<EOF
# Fail2ban OpenResty配置（由脚本自动生成）
# 生成时间: $(date)

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 5
bantime = 3600

# OpenResty HTTP认证失败
[nginx-http-auth]
enabled = true
port = http,https
filter = nginx-http-auth
logpath = ${OPENRESTY_LOG_PATHS}
maxretry = 5
bantime = 3600

# OpenResty 限制请求
[nginx-limit-req]
enabled = true
port = http,https
filter = nginx-limit-req
logpath = ${OPENRESTY_LOG_PATHS}
maxretry = 10
bantime = 600

# OpenResty 禁止访问
[nginx-forbidden]
enabled = true
port = http,https
filter = nginx-forbidden
logpath = ${OPENRESTY_LOG_PATHS}
maxretry = 5
bantime = 3600

# OpenResty 恶意爬虫
[nginx-badbots]
enabled = true
port = http,https
filter = nginx-badbots
logpath = ${OPENRESTY_LOG_PATHS}
maxretry = 3
bantime = 86400

# OpenResty 慢速攻击
[nginx-slowattack]
enabled = true
port = http,https
filter = nginx-slowattack
logpath = ${OPENRESTY_LOG_PATHS}
maxretry = 10
findtime = 120
bantime = 3600
EOF

echo -e "${GREEN}[完成]${NC} Fail2ban配置已更新"

# 重启fail2ban
echo ""
echo -e "${YELLOW}[重启]${NC} 重启Fail2ban服务..."
systemctl restart fail2ban

# 等待服务启动
sleep 2

# 显示状态
echo ""
echo -e "${GREEN}[状态]${NC} Fail2ban已启用以下监控:"
fail2ban-client status

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  配置更新完成！${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "监控的日志文件:"
echo "${OPENRESTY_LOG_PATHS}"
echo ""
echo "常用命令:"
echo "  查看状态: sudo fail2ban-client status"
echo "  查看被封IP: sudo fail2ban-client status nginx-http-auth"
echo "  解封IP: sudo fail2ban-client set nginx-http-auth unbanip <IP>"
echo ""
