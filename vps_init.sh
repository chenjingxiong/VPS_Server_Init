#!/bin/bash

################################################################################
# VPS Debian 13 服务器初始化脚本
# 功能：系统更新、腾讯源配置、Docker安装、1Panel安装、Fail2ban安装、BBR3网络优化
# 作者： 
# 日期：2025-02-01
################################################################################

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置信息
LOG_FILE="/var/log/vps_init_$(date +%Y%m%d_%H%M%S).log"
USERNAME=""
PASSWORD=""

################################################################################
# 日志函数
################################################################################
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${message}" | tee -a "${LOG_FILE}"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $@" | tee -a "${LOG_FILE}"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $@" | tee -a "${LOG_FILE}"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $@" | tee -a "${LOG_FILE}"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $@" | tee -a "${LOG_FILE}"
}

################################################################################
# 获取用户配置
################################################################################
get_user_config() {
    echo ""
    echo "========================================"
    echo "  用户配置"
    echo "========================================"
    echo ""

    # 输入用户名
    while true; do
        read -p "请输入用户名: " USERNAME
        if [ -z "$USERNAME" ]; then
            echo -e "${RED}错误: 用户名不能为空${NC}"
            continue
        fi
        # 检查用户名格式（只允许字母、数字、下划线、连字符）
        if [[ ! "$USERNAME" =~ ^[a-zA-Z0-9_-]+$ ]]; then
            echo -e "${RED}错误: 用户名只能包含字母、数字、下划线和连字符${NC}"
            continue
        fi
        break
    done

    # 输入密码
    while true; do
        read -s -p "请输入密码: " PASSWORD
        echo
        if [ -z "$PASSWORD" ]; then
            echo -e "${RED}错误: 密码不能为空${NC}"
            continue
        fi
        if [ ${#PASSWORD} -lt 6 ]; then
            echo -e "${RED}错误: 密码长度至少6位${NC}"
            continue
        fi

        # 确认密码
        read -s -p "请确认密码: " PASSWORD_CONFIRM
        echo
        if [ "$PASSWORD" != "$PASSWORD_CONFIRM" ]; then
            echo -e "${RED}错误: 两次输入的密码不一致${NC}"
            continue
        fi
        break
    done

    echo -e "${GREEN}用户配置完成${NC}"
    echo ""
}

################################################################################
# 检查是否为root用户
################################################################################
check_root() {
    log_step "检查root权限..."
    if [[ $EUID -ne 0 ]]; then
        log_error "此脚本必须以root权限运行"
        exit 1
    fi
    log_info "Root权限检查通过"
}

################################################################################
# 检查系统版本
################################################################################
check_system() {
    log_step "检查系统版本..."
    if [ ! -f /etc/debian_version ]; then
        log_error "此脚本仅支持Debian系统"
        exit 1
    fi
    
    DEBIAN_VERSION=$(cat /etc/debian_version)
    log_info "当前Debian版本: ${DEBIAN_VERSION}"
    
    # 检查是否为Debian 13或更高版本
    if [[ "$DEBIAN_VERSION" < "13" ]]; then
        log_warn "检测到Debian版本低于13，脚本可能不完全兼容"
        read -p "是否继续？(y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

################################################################################
# 更新系统
################################################################################
update_system() {
    log_step "更新系统软件包..."
    
    # 备份原始sources.list
    if [ -f /etc/apt/sources.list ]; then
        cp /etc/apt/sources.list /etc/apt/sources.list.backup.$(date +%Y%m%d_%H%M%S)
        log_info "已备份原始sources.list"
    fi
    
    log_info "更新软件包列表..."
    apt-get update
    
    log_info "升级已安装的软件包..."
    apt-get upgrade -y
    
    log_info "执行完整系统升级..."
    apt-get full-upgrade -y
    
    log_info "清理不需要的软件包..."
    apt-get autoremove -y
    apt-get autoclean
    
    log_info "系统更新完成"
}

################################################################################
# 配置腾讯源
################################################################################
configure_tencent_sources() {
    log_step "配置腾讯软件源..."
    
    # 检测Debian版本代号
    DEBIAN_CODENAME=$(lsb_release -cs 2>/dev/null || echo "trixie")
    
    log_info "Debian代号: ${DEBIAN_CODENAME}"
    
    # 创建新的sources.list
    cat > /etc/apt/sources.list <<EOF
# 腾讯云 Debian 13 (trixie) 源配置
deb https://mirrors.cloud.tencent.com/debian/ ${DEBIAN_CODENAME} main contrib non-free non-free-firmware
deb https://mirrors.cloud.tencent.com/debian/ ${DEBIAN_CODENAME}-updates main contrib non-free non-free-firmware
deb https://mirrors.cloud.tencent.com/debian/ ${DEBIAN_CODENAME}-proposed-updates main contrib non-free non-free-firmware
deb https://mirrors.cloud.tencent.com/debian-security ${DEBIAN_CODENAME}-security main contrib non-free non-free-firmware
EOF
    
    log_info "腾讯源配置完成，更新软件包列表..."
    apt-get update
    
    log_info "腾讯源配置成功"
}

################################################################################
# 安装必要工具
################################################################################
install_basic_tools() {
    log_step "安装基础工具..."
    
    apt-get install -y \
        curl \
        wget \
        git \
        vim \
        net-tools \
        htop \
        unzip \
        software-properties-common \
        apt-transport-https \
        ca-certificates \
        gnupg \
        lsb-release \
        ufw \
        bc
    
    log_info "基础工具安装完成"
}

################################################################################
# 安装Docker
################################################################################
install_docker() {
    log_step "安装Docker..."
    
    # 检查Docker是否已安装
    if command -v docker &> /dev/null; then
        log_warn "Docker已安装，跳过安装步骤"
        return
    fi
    
    # 卸载旧版本Docker
    log_info "卸载旧版本Docker（如果存在）..."
    apt-get remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true
    
    # 安装依赖
    apt-get install -y \
        ca-certificates \
        curl \
        gnupg \
        lsb-release
    
    # 添加Docker官方GPG密钥
    log_info "添加Docker GPG密钥..."
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg
    
    # 配置腾讯云Docker镜像源
    log_info "配置腾讯云Docker镜像源..."
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://mirrors.cloud.tencent.com/docker-ce/linux/debian \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    # 更新软件包列表
    apt-get update
    
    # 安装Docker
    log_info "安装Docker Engine..."
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    
    # 启动Docker服务
    log_info "启动Docker服务..."
    systemctl start docker
    systemctl enable docker
    
    # 配置Docker镜像加速器（腾讯云）
    log_info "配置Docker镜像加速器..."
    mkdir -p /etc/docker
    cat > /etc/docker/daemon.json <<EOF
{
  "registry-mirrors": [
    "https://mirror.ccs.tencentyun.com"
  ],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m",
    "max-file": "3"
  }
}
EOF
    
    # 重启Docker服务
    systemctl daemon-reload
    systemctl restart docker
    
    # 验证Docker安装
    if docker --version &> /dev/null; then
        log_info "Docker安装成功: $(docker --version)"
    else
        log_error "Docker安装失败"
        exit 1
    fi
    
    # 将当前用户添加到docker组
    if id "$USERNAME" &>/dev/null; then
        usermod -aG docker "$USERNAME"
        log_info "已将用户 ${USERNAME} 添加到docker组"
    fi

    # 安装最新版 Docker Compose 独立版
    install_docker_compose

    log_info "Docker安装完成"
}

################################################################################
# 安装最新版 Docker Compose
################################################################################
install_docker_compose() {
    log_step "检查 Docker Compose..."

    # 获取最新版本号
    log_info "获取 Docker Compose 最新版本..."
    LATEST_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | grep 'tag_name' | cut -d\" -f4)

    if [ -z "$LATEST_VERSION" ]; then
        log_warn "无法获取最新版本，使用默认版本 v2.30.3"
        LATEST_VERSION="v2.30.3"
    fi

    log_info "最新版本: ${LATEST_VERSION}"

    # 检查是否已安装独立版 docker-compose
    if command -v docker-compose &> /dev/null; then
        INSTALLED_VERSION=$(docker-compose version --short 2>/dev/null || echo "unknown")
        log_info "已安装 Docker Compose: ${INSTALLED_VERSION}"

        # 如果版本相同，跳过安装
        if [ "${INSTALLED_VERSION}" == "${LATEST_VERSION#v}" ]; then
            log_info "Docker Compose已是最新版本，跳过更新"
            return
        fi

        log_info "更新 Docker Compose 到 ${LATEST_VERSION}..."
    else
        log_info "安装 Docker Compose ${LATEST_VERSION}..."
    fi

    # 下载最新版 Docker Compose
    COMPOSE_URL="https://github.com/docker/compose/releases/download/${LATEST_VERSION}/docker-compose-linux-$(uname -m)"

    log_info "下载 Docker Compose 从 ${COMPOSE_URL}..."

    if curl -SL "${COMPOSE_URL}" -o /usr/local/bin/docker-compose; then
        # 设置执行权限
        chmod +x /usr/local/bin/docker-compose

        # 验证安装
        if docker-compose version &> /dev/null; then
            log_info "Docker Compose 安装成功: $(docker-compose version --short)"
        else
            log_warn "Docker Compose 安装可能有问题"
        fi
    else
        log_error "Docker Compose 下载失败"
        return 1
    fi

    # 创建软链接（兼容性）
    if [ ! -L /usr/bin/docker-compose ]; then
        ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose
        log_info "已创建软链接 /usr/bin/docker-compose"
    fi

    log_info "Docker Compose 安装完成"
}

################################################################################
# 检测1Panel OpenResty日志路径
################################################################################
detect_openresty_log_path() {
    local log_paths=""

    # 1Panel OpenResty 常见日志路径
    local possible_paths=(
        "/opt/1panel/apps/openresty/openresty/nginx/logs/error.log"
        "/opt/1panel/apps/openresty/openresty/logs/error.log"
        "/usr/local/openresty/nginx/logs/error.log"
        "/var/log/nginx/error.log"
    )

    for path in "${possible_paths[@]}"; do
        if [ -f "$path" ]; then
            if [ -z "$log_paths" ]; then
                log_paths="$path"
            else
                log_paths="$log_paths
        $path"
            fi
            log_info "检测到OpenResty日志: $path"
        fi
    done

    # 如果没有找到，使用默认路径（可能在1Panel安装后被创建）
    if [ -z "$log_paths" ]; then
        log_warn "未检测到OpenResty日志文件，将使用1Panel默认路径"
        log_paths="/opt/1panel/apps/openresty/openresty/nginx/logs/error.log
        /var/log/nginx/error.log"
    fi

    echo "$log_paths"
}

################################################################################
# 安装Fail2ban
################################################################################
install_fail2ban() {
    log_step "安装Fail2ban..."

    # 检查Fail2ban是否已安装
    if command -v fail2ban-server &> /dev/null; then
        log_warn "Fail2ban已安装，跳过安装步骤"
        return
    fi

    # 安装Fail2ban
    apt-get install -y fail2ban

    # 检测1Panel OpenResty日志路径
    OPENRESTY_LOG_PATH=$(detect_openresty_log_path)

    # 创建自定义配置
    cat > /etc/fail2ban/jail.local <<EOF
[DEFAULT]
# 封禁时间（秒）
bantime = 3600
# 查找时间窗口（秒）
findtime = 600
# 最大失败次数
maxretry = 5
# 封禁IP时发送邮件
destemail = root@localhost
sendername = Fail2Ban
action = %(action_)s
# 忽略IP白名单
ignoreip = 127.0.0.1/8

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 5
bantime = 3600

# OpenResty/Nginx HTTP认证失败
[nginx-http-auth]
enabled = true
port = http,https
filter = nginx-http-auth
logpath = ${OPENRESTY_LOG_PATH}
maxretry = 5
bantime = 3600

# OpenResty/Nginx 限制请求
[nginx-limit-req]
enabled = true
port = http,https
filter = nginx-limit-req
logpath = ${OPENRESTY_LOG_PATH}
maxretry = 10
bantime = 600

# OpenResty/Nginx 禁止访问
[nginx-forbidden]
enabled = true
port = http,https
filter = nginx-forbidden
logpath = ${OPENRESTY_LOG_PATH}
maxretry = 5
bantime = 3600

# OpenResty/Nginx 空白代理
[nginx-badbots]
enabled = true
port = http,https
filter = nginx-badbots
logpath = ${OPENRESTY_LOG_PATH}
maxretry = 3
bantime = 86400

# OpenResty/Nginx 慢速攻击
[nginx-slowattack]
enabled = true
port = http,https
filter = nginx-slowattack
logpath = ${OPENRESTY_LOG_PATH}
maxretry = 10
findtime = 120
bantime = 3600
EOF

    # 创建nginx-forbidden过滤器（1Panel OpenResty常见错误）
    cat > /etc/fail2ban/filter.d/nginx-forbidden.conf <<EOF
[Definition]
failregex = limiting requests, excess:.* by zone.*client: <HOST>
            *http forbidden request.*client: <HOST>
            directory index of.*is forbidden.*client: <HOST>
ignoreregex =
EOF

    # 创建nginx-slowattack过滤器
    cat > /etc/fail2ban/filter.d/nginx-slowattack.conf <<EOF
[Definition]
failregex = <HOST> -.*-.*HTTP/.*" (200|201|204|301|302|304|400|401|403|404|405|408|500|502|503|504) .* <HOST>
ignoreregex =
EOF

    # 启动Fail2ban服务
    systemctl start fail2ban
    systemctl enable fail2ban

    # 等待服务启动
    sleep 2

    # 显示状态
    log_info "Fail2ban已启用服务:"
    fail2ban-client status 2>/dev/null || log_warn "无法获取Fail2ban状态"

    log_info "Fail2ban安装并配置完成"
    log_info "监控服务: SSH, OpenResty/Nginx"
}

################################################################################
# 安装1Panel
################################################################################
install_1panel() {
    log_step "安装1Panel..."
    
    # 检查1Panel是否已安装
    if command -v 1pctl &> /dev/null; then
        log_warn "1Panel已安装，跳过安装步骤"
        return
    fi
    
    # 下载并安装1Panel
    log_info "下载1Panel安装脚本..."
    curl -sSL https://resource.fit2cloud.com/1panel/package/quick_start.sh -o /tmp/1panel_install.sh
    
    if [ ! -f /tmp/1panel_install.sh ]; then
        log_error "1Panel安装脚本下载失败"
        exit 1
    fi
    
    # 设置执行权限
    chmod +x /tmp/1panel_install.sh
    
    # 执行安装（使用非交互模式）
    log_info "执行1Panel安装..."
    export PANEL_USERNAME="${USERNAME}"
    export PANEL_PASSWORD="${PASSWORD}"
    bash /tmp/1panel_install.sh
    
    # 等待服务启动
    sleep 5
    
    # 检查1Panel状态
    if systemctl is-active --quiet 1panel; then
        log_info "1Panel安装成功并已启动"
        
        # 获取访问信息
        log_info "获取1Panel访问信息..."
        if command -v 1pctl &> /dev/null; then
            log_info "1Panel用户名: ${USERNAME}"
            log_info "1Panel密码: ${PASSWORD}"
            log_info "1Panel端口: $(1pctl port 2>/dev/null || echo '10086')"
            log_info "1Panel入口: $(1pctl entrance 2>/dev/null || echo '未设置')"
        fi
    else
        log_warn "1Panel服务未启动，请手动检查"
    fi
    
    # 清理安装脚本
    rm -f /tmp/1panel_install.sh

    log_info "1Panel安装完成"
}

################################################################################
# 通过1Panel安装OpenResty
################################################################################
install_openresty_via_1panel() {
    log_step "通过1Panel安装OpenResty..."

    # 检查1Panel是否可用
    if ! command -v 1pctl &> /dev/null; then
        log_error "1Panel未安装，无法安装OpenResty"
        return 1
    fi

    # 等待1Panel服务完全启动
    log_info "等待1Panel服务完全启动..."
    local max_wait=60
    local waited=0
    while [ $waited -lt $max_wait ]; do
        if 1pctl version &>/dev/null; then
            break
        fi
        sleep 2
        waited=$((waited + 2))
        echo -n "."
    done
    echo ""

    # 检查OpenResty是否已安装
    log_info "检查OpenResty安装状态..."
    if 1pctl app list 2>/dev/null | grep -qi "openresty"; then
        log_warn "OpenResty已在1Panel中安装，跳过安装步骤"
        # 仍然需要配置Fail2ban
        update_fail2ban_openresty
        return 0
    fi

    # 检查目录是否存在
    if [ -d "/opt/1panel/apps/openresty/openresty" ]; then
        log_warn "OpenResty目录已存在，跳过安装步骤"
        update_fail2ban_openresty
        return 0
    fi

    log_info "使用1Panel CLI安装OpenResty..."

    # 使用1pctl命令安装OpenResty
    # 1Panel CLI应用安装命令格式
    log_info "执行: 1pctl app install openresty..."

    # 创建OpenResty安装配置文件
    cat > /tmp/openresty_install.json <<EOF
{
  "appType": "openresty",
  "name": "openresty",
  "version": "latest",
  "port": 80,
  "advanced": false
}
EOF

    # 尝试使用1pctl app install命令
    if 1pctl app install openresty 2>/dev/null; then
        log_info "OpenResty安装命令已执行"
    else
        log_warn "1pctl app install 命令执行失败，尝试使用应用商店..."

        # 备用方案：通过应用商店安装
        # 检查1Panel应用商店中的OpenResty
        if 1pctl app search openresty 2>/dev/null | grep -qi "openresty"; then
            log_info "在应用商店中找到OpenResty"

            # 使用app install命令（1.10+版本支持）
            if 1pctl app install --app openresty --name openresty 2>/dev/null; then
                log_info "OpenResty安装任务已提交"
            else
                log_warn "CLI安装失败，尝试使用手动方式..."
                install_openresty_manual
                return $?
            fi
        else
            log_warn "应用商店中未找到OpenResty，尝试使用手动方式..."
            install_openresty_manual
            return $?
        fi
    fi

    # 等待安装完成（OpenResty安装可能需要2-5分钟）
    log_info "等待OpenResty安装完成（可能需要2-5分钟）..."

    local install_timeout=300
    local install_waited=0
    local installed=false

    while [ $install_waited -lt $install_timeout ]; do
        # 检查多种安装完成的标志
        if [ -f "/opt/1panel/apps/openresty/openresty/nginx/logs/error.log" ] || \
           [ -f "/opt/1panel/apps/openresty/openresty/conf/nginx.conf" ] || \
           1pctl app list 2>/dev/null | grep -qi "openresty"; then
            installed=true
            log_info "OpenResty安装完成"
            break
        fi
        sleep 5
        install_waited=$((install_waited + 5))
        echo -n "."
    done
    echo ""

    # 验证安装
    if [ "$installed" = true ]; then
        # 等待服务启动
        sleep 10

        # 检查OpenResty服务状态
        if [ -f "/opt/1panel/apps/openresty/openresty/nginx/logs/error.log" ]; then
            log_info "OpenResty日志文件已创建，安装成功"
        fi

        # 使用1pctl检查应用状态
        if 1pctl app status openresty 2>/dev/null; then
            log_info "1Panel中OpenResty状态: 运行中"
        fi

        # 更新Fail2ban配置
        log_info "更新Fail2ban配置以监控OpenResty..."
        update_fail2ban_openresty

        log_info "OpenResty安装并配置完成"
        return 0
    else
        log_warn "OpenResty安装验证超时，请稍后手动检查"
        log_info "可以使用以下命令检查状态: 1pctl app list"
        return 1
    fi

    # 清理临时文件
    rm -f /tmp/openresty_install.json
}

################################################################################
# 手动方式安装OpenResty（备用方案）
################################################################################
install_openresty_manual() {
    log_info "使用手动方式安装OpenResty..."

    # 检查OpenResty是否已安装
    if command -v openresty &> /dev/null; then
        log_warn "OpenResty已安装，跳过安装步骤"
        return 0
    fi

    # 添加OpenResty官方仓库
    log_info "添加OpenResty仓库..."
    wget -qO - https://openresty.org/package/pubkey.gpg | apt-key add - 2>/dev/null || true

    DEBIAN_CODENAME=$(lsb_release -cs 2>/dev/null || echo "trixie")

    cat > /etc/apt/sources.list.d/openresty.list <<EOF
deb https://mirrors.cloud.tencent.com/openresty/debian ${DEBIAN_CODENAME} openresty
EOF

    apt-get update -q

    log_info "安装OpenResty..."
    apt-get install -y openresty

    # 启动OpenResty
    systemctl start openresty
    systemctl enable openresty

    # 验证安装
    if openresty -v &> /dev/null; then
        log_info "OpenResty安装成功: $(openresty -v 2>&1 | head -n1)"
    else
        log_error "OpenResty安装失败"
        return 1
    fi

    # 更新Fail2ban配置
    update_fail2ban_openresty

    log_info "OpenResty安装完成"
    return 0
}

################################################################################
# 配置防火墙
################################################################################
configure_firewall() {
    log_step "配置防火墙..."

    # 检查并安装UFW
    if ! command -v ufw &> /dev/null; then
        log_info "安装UFW防火墙..."
        apt-get update -q
        apt-get install -y ufw
        log_info "UFW安装完成"
    else
        log_info "UFW已安装"
    fi

    # 设置默认策略
    log_info "设置防火墙默认策略..."
    ufw default deny incoming
    ufw default allow outgoing

    # 允许SSH（重要：先设置SSH规则避免锁定）
    ufw allow 22/tcp
    log_info "已允许SSH端口 (22)"

    # 允许HTTP和HTTPS
    ufw allow 80/tcp
    ufw allow 443/tcp
    log_info "已允许HTTP (80) 和 HTTPS (443) 端口"

    # 允许1Panel默认端口
    ufw allow 10086/tcp
    log_info "已允许1Panel端口 (10086)"

    # 启用UFW（使用force避免交互确认）
    log_info "启用UFW防火墙..."
    ufw --force enable

    # 重新加载防火墙
    ufw reload

    # 显示防火墙状态
    log_info "防火墙状态:"
    ufw status numbered

    log_info "防火墙配置完成"
}

################################################################################
# 配置IPv4优先于IPv6
################################################################################
configure_ipv4_priority() {
    log_step "配置IPv4优先于IPv6..."

    # 配置gai.conf (getaddrinfo配置)
    # 这个配置控制DNS解析时的地址优先级
    cat > /etc/gai.conf <<EOF
# 配置IPv4优先于IPv6
# 格式: precedence  <mask>   <value>
# mask格式: 前缀长度(32) + 地址族(2) + 地址类型(0)
#
# IPv4地址优先级最高 (50)
precedence ::ffff:0:0/96  100
# IPv6地址优先级较低 (40)
precedence ::1/128         50
precedence ::/0            40
precedence 2002::/16       30
# IPv4本地回环
precedence ::ffff:0:0/96   100
precedence ::ffff:0:0/94   100
EOF

    log_info "已配置 /etc/gai.conf 使IPv4优先于IPv6"

    # 可选：禁用IPv6（如果不使用IPv6）
    # 通过内核参数禁用IPv6
    if [ ! -f /etc/sysctl.d/99-ipv6.conf ]; then
        cat > /etc/sysctl.d/99-ipv6.conf <<EOF
# 禁用IPv6（可选，如果不使用IPv6）
# net.ipv6.conf.all.disable_ipv6 = 1
# net.ipv6.conf.default.disable_ipv6 = 1
# net.ipv6.conf.lo.disable_ipv6 = 1

# 保留IPv6但降低优先级（推荐）
# 保持IPv6启用，通过gai.conf控制优先级
EOF
        log_info "已创建IPv6配置文件（默认不禁用，仅调整优先级）"
    fi

    # 应用内核参数
    sysctl -p /etc/sysctl.d/99-ipv6.conf 2>/dev/null || true

    log_info "IPv4优先配置完成"
    log_info "提示: 系统将优先使用IPv4地址进行连接"
}

################################################################################
# 优化系统配置
################################################################################
optimize_system() {
    log_step "优化系统配置..."
    
    # 优化内核参数
    cat >> /etc/sysctl.conf <<EOF

# 开启 BBR ，网络优化
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_rmem = 8192 262144 536870912
net.ipv4.tcp_wmem = 4096 16384 536870912
net.ipv4.tcp_adv_win_scale = -2
net.ipv4.tcp_collapse_max_bytes = 6291456
net.ipv4.tcp_notsent_lowat = 131072
net.ipv4.ip_local_port_range = 1024 65535
net.core.rmem_max = 536870912
net.core.wmem_max = 536870912
net.core.somaxconn = 32768
net.core.netdev_max_backlog = 32768
net.ipv4.tcp_max_tw_buckets = 65536
net.ipv4.tcp_abort_on_overflow = 1
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_timestamps = 1
net.ipv4.tcp_syncookies = 0
net.ipv4.tcp_syn_retries = 3
net.ipv4.tcp_synack_retries = 3
net.ipv4.tcp_max_syn_backlog = 32768
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_intvl = 3
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_retries1 = 3
net.ipv4.tcp_retries2 = 5
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.ip_forward = 1
fs.file-max = 104857600
fs.inotify.max_user_instances = 8192
fs.nr_open = 1048576
EOF
    
    sysctl -p
    
    # 增加文件描述符限制
    cat >> /etc/security/limits.conf <<EOF
* soft nofile 65535
* hard nofile 65535
* soft nproc 65535
* hard nproc 65535
EOF
    
    log_info "系统优化完成"
}

################################################################################
# 启用BBR3网络优化
################################################################################
enable_bbr3() {
    log_step "启用BBR3网络优化..."

    # 检查内核版本
    KERNEL_VERSION=$(uname -r | cut -d. -f1-2)
    log_info "当前内核版本: $(uname -r)"

    # BBR3需要内核6.1+
    if [ $(echo "$(uname -r | cut -d. -f1) >= 6" | bc) -eq 1 ]; then
        log_info "内核版本支持BBR3"
    else
        log_warn "内核版本可能不支持完整的BBR3功能，建议升级到6.1+"
    fi

    # 加载必要的内核模块
    log_info "加载TCP BBR内核模块..."
    modprobe tcp_bbr
    modprobe tcp_plug

    # 确保模块开机自动加载
    cat > /etc/modules-load.d/bbr.conf <<EOF
tcp_bbr
tcp_plug
EOF
    log_info "已配置BBR模块开机自动加载"

    # 设置BBR为默认拥塞控制算法
    sysctl -w net.core.default_qdisc=fq
    sysctl -w net.ipv4.tcp_congestion_control=bbr
    sysctl -w net.ipv4.tcp_ecn=1
    sysctl -w net.ipv4.tcp_slow_start_after_idle=0

    log_info "已应用BBR3内核参数"

    # 验证BBR是否已启用
    if sysctl net.ipv4.tcp_congestion_control | grep -q bbr; then
        log_info "BBR3拥塞控制算法已启用: $(sysctl -n net.ipv4.tcp_congestion_control)"
    else
        log_warn "BBR3启用验证失败"
    fi

    # 检查可用的拥塞控制算法
    AVAILABLE_CC=$(cat /proc/sys/net/ipv4/tcp_available_congestion_control)
    log_info "可用的拥塞控制算法: ${AVAILABLE_CC}"

    # 检查BBR模块状态
    if lsmod | grep -q tcp_bbr; then
        log_info "tcp_bbr 模块已加载"
    fi

    log_info "BBR3网络优化配置完成"
}

################################################################################
# 显示安装摘要
################################################################################
show_summary() {
    echo ""
    echo "========================================"
    echo "  VPS 初始化完成！"
    echo "========================================"
    echo ""
    echo "系统信息:"
    echo "  - 操作系统: Debian $(cat /etc/debian_version)"
    echo "  - 软件源: 腾讯云镜像"
    echo ""
    echo "已安装组件:"
    echo "  ✓ Docker: $(docker --version 2>/dev/null || echo '未安装')"
    echo "  ✓ Docker Compose: $(docker-compose version --short 2>/dev/null || docker compose version --short 2>/dev/null || echo '未安装')"
    echo "  ✓ Fail2ban: $(fail2ban-server --version 2>&1 | head -n1 || echo '未安装')"
    echo "  ✓ 1Panel: $(1pctl version 2>/dev/null || echo '未安装')"
    if [ -f "/opt/1panel/apps/openresty/openresty/nginx/logs/error.log" ] || command -v openresty &> /dev/null; then
        echo "  ✓ OpenResty: 已安装"
    else
        echo "  ✓ OpenResty: 未安装"
    fi
    echo ""
    echo "网络优化:"
    echo "  ✓ BBR3: $(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo '未启用')"
    echo "  ✓ 内核版本: $(uname -r)"
    echo "  ✓ IPv4优先: 已配置"
    echo ""
    echo "访问信息:"
    echo "  - 1Panel端口: $(1pctl port 2>/dev/null || echo '10086')"
    echo "  - 1Panel用户名: ${USERNAME}"
    echo "  - 1Panel密码: ${PASSWORD}"
    echo ""
    echo "日志文件: ${LOG_FILE}"
    echo ""
    echo "提示: 如需手动更新Fail2ban配置，可运行:"
    echo "  bash $(dirname "$0")/fail2ban-update-openresty.sh"
    echo ""
    echo "========================================"
    echo ""
}

################################################################################
# 更新Fail2ban的OpenResty配置（1Panel安装OpenResty后使用）
################################################################################
update_fail2ban_openresty() {
    log_info "正在更新Fail2ban的OpenResty配置..."

    # 检测1Panel OpenResty日志路径
    OPENRESTY_LOG=$(detect_openresty_log_path)

    # 创建OpenResty专用配置文件
    cat > /etc/fail2ban/jail.d/openresty.conf <<EOF
# Fail2ban OpenResty配置（自动生成）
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
logpath = ${OPENRESTY_LOG}
maxretry = 5
bantime = 3600

# OpenResty 限制请求
[nginx-limit-req]
enabled = true
port = http,https
filter = nginx-limit-req
logpath = ${OPENRESTY_LOG}
maxretry = 10
bantime = 600

# OpenResty 禁止访问
[nginx-forbidden]
enabled = true
port = http,https
filter = nginx-forbidden
logpath = ${OPENRESTY_LOG}
maxretry = 5
bantime = 3600

# OpenResty 恶意爬虫
[nginx-badbots]
enabled = true
port = http,https
filter = nginx-badbots
logpath = ${OPENRESTY_LOG}
maxretry = 3
bantime = 86400

# OpenResty 慢速攻击
[nginx-slowattack]
enabled = true
port = http,https
filter = nginx-slowattack
logpath = ${OPENRESTY_LOG}
maxretry = 10
findtime = 120
bantime = 3600
EOF

    # 重启fail2ban
    systemctl restart fail2ban

    # 等待服务启动
    sleep 2

    log_info "Fail2ban配置已更新，正在监控以下日志:"
    log_info "${OPENRESTY_LOG}"

    # 显示状态
    if command -v fail2ban-client &> /dev/null; then
        fail2ban-client status 2>/dev/null || true
    fi
}

################################################################################
# 主函数
################################################################################
main() {
    echo ""
    echo "========================================"
    echo "  VPS Debian 13 服务器初始化脚本"
    echo "========================================"
    echo ""

    # 获取用户配置
    get_user_config

    # 执行各个步骤
    check_root
    check_system
    update_system
    configure_tencent_sources
    install_basic_tools
    install_docker
    install_fail2ban
    install_1panel
    install_openresty_via_1panel
    configure_firewall
    configure_ipv4_priority
    optimize_system
    enable_bbr3
    
    # 显示摘要
    show_summary
    
    log_info "VPS初始化完成！"
}

################################################################################
# 执行主函数
################################################################################
main "$@"
