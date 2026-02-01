# VPS Debian 13 服务器初始化脚本

## 📋 概述

这是一个完整的VPS Debian 13服务器初始化脚本，可以一键完成服务器的基础配置和环境搭建。

## ✨ 功能特性

- ✅ **系统更新**: 更新所有系统软件包到最新版本
- ✅ **腾讯云镜像源**: 自动配置腾讯云Debian软件源，加速软件下载
- ✅ **Docker安装**: 安装最新版Docker并配置腾讯云镜像加速
- ✅ **Docker Compose安装**: 自动安装最新版独立Docker Compose
- ✅ **Fail2ban安装**: 安装并配置Fail2ban安全防护（监控SSH和OpenResty）
- ✅ **1Panel安装**: 安装1Panel服务器管理面板
- ✅ **OpenResty自动安装**: 通过1Panel API自动安装OpenResty Web服务器
- ✅ **IPv4优先**: 配置系统优先使用IPv4地址进行连接
- ✅ **BBR3网络优化**: 启用BBR3拥塞控制算法，提升网络性能
- ✅ **防火墙配置**: 自动配置UFW防火墙规则
- ✅ **系统优化**: 优化内核参数和系统配置

## 🔧 系统要求

- **操作系统**: Debian 13 (Trixie) 或更高版本
- **权限**: 需要root权限
- **网络**: 需要能够访问互联网

## 📦 安装步骤

### 方法一：直接下载并执行

```bash
# 下载脚本
wget https://your-domain.com/vps_init.sh

# 添加执行权限
chmod +x vps_init.sh

# 执行脚本
sudo ./vps_init.sh
```

### 方法二：使用curl一键执行

```bash
curl -fsSL https://your-domain.com/vps_init.sh | sudo bash
```

### 方法三：本地上传后执行

1. 将 [`vps_init.sh`](vps_init.sh) 上传到服务器
2. SSH登录到服务器
3. 执行以下命令：

```bash
chmod +x vps_init.sh
sudo ./vps_init.sh
```

## 🔐 用户配置

脚本运行时会交互式输入以下配置：

| 配置项 | 说明 |
|--------|------|
| 用户名 | 系统用户名（字母、数字、下划线、连字符） |
| 密码 | 用户密码（至少6位） |

## 📝 脚本执行流程

脚本将按以下顺序执行：

1. **检查root权限** - 验证是否以root身份运行
2. **检查系统版本** - 确认是否为Debian系统
3. **更新系统** - 更新所有软件包
4. **配置腾讯源** - 替换为腾讯云镜像源
5. **安装基础工具** - 安装curl、wget、vim等常用工具
6. **安装Docker** - 安装Docker并配置腾讯云镜像加速
7. **安装Fail2ban** - 安装并配置SSH安全防护
8. **安装1Panel** - 安装服务器管理面板
9. **安装OpenResty** - 通过1Panel自动安装OpenResty（可选）
10. **配置防火墙** - 设置UFW防火墙规则
11. **配置IPv4优先** - 设置系统优先使用IPv4地址
12. **系统优化** - 优化内核参数和系统配置
13. **启用BBR3** - 启用BBR3网络拥塞控制算法

## 🌐 访问服务

### 1Panel管理面板

安装完成后，可以通过以下方式访问1Panel：

```bash
# 查看1Panel端口
sudo 1pctl port

# 查看访问入口
sudo 1pctl entrance
```

访问地址格式：`http://你的服务器IP:端口/入口`

例如：`http://123.45.67.89:10086/abc123`

### OpenResty Web服务器

脚本会使用1Panel CLI命令自动安装OpenResty，安装完成后可以通过浏览器访问：

```
http://你的服务器IP
```

**安装方法**: 使用 `1pctl app install openresty` 命令

**注意**: OpenResty安装可能需要2-5分钟，请耐心等待。安装完成后Fail2ban会自动配置监控OpenResty日志。

如果自动安装失败，可以手动安装：

**方法一：使用1Panel CLI**
```bash
# 查看可用应用
sudo 1pctl app search openresty

# 安装OpenResty
sudo 1pctl app install openresty

# 查看安装状态
sudo 1pctl app list
sudo 1pctl app status openresty
```

**方法二：通过1Panel Web界面**
1. 登录1Panel管理面板
2. 进入「应用商店」
3. 搜索并安装「OpenResty」
4. 安装完成后运行：`bash fail2ban-update-openresty.sh`

## 🌐 访问服务

### 1Panel管理面板

安装完成后，可以通过以下方式访问1Panel：

```bash
# 查看1Panel端口
sudo 1pctl port

# 查看访问入口
sudo 1pctl entrance
```

访问地址格式：`http://你的服务器IP:端口/入口`

例如：`http://123.45.67.89:10086/abc123`

登录信息：
- 用户名：`chenjingxiong`
- 密码：`Lovemyself1024`

### OpenResty Web服务器

安装完成后，可以通过浏览器访问：

```
http://你的服务器IP
```

将显示OpenResty欢迎页面。

## 🔍 常用命令

### Docker相关

```bash
# 查看Docker版本
docker --version

# 查看Docker Compose版本（独立版）
docker-compose version

# 查看Docker Compose版本（插件版）
docker compose version

# 查看运行中的容器
docker ps

# 查看所有容器
docker ps -a

# 查看Docker镜像
docker images

# 重启Docker服务
sudo systemctl restart docker
```

### Docker Compose相关

```bash
# 使用独立版 Docker Compose
docker-compose up -d
docker-compose down
docker-compose ps
docker-compose logs -f

# 使用插件版 Docker Compose
docker compose up -d
docker compose down
docker compose ps
docker compose logs -f
```

### 1Panel相关

```bash
# 查看版本
sudo 1pctl version

# 重启服务
sudo systemctl restart 1panel

# 查看状态
sudo systemctl status 1panel

# 查看端口
sudo 1pctl port

# 查看安全入口
sudo 1pctl entrance

# 修改密码
sudo 1pctl update password

# 应用管理 (CLI)
sudo 1pctl app list              # 列出已安装应用
sudo 1pctl app search <name>     # 搜索应用
sudo 1pctl app install <name>    # 安装应用
sudo 1pctl app status <name>     # 查看应用状态
sudo 1pctl app uninstall <name>  # 卸载应用
```

### Fail2ban相关

```bash
# 查看状态
sudo fail2ban-client status

# 查看SSH防护状态
sudo fail2ban-client status sshd

# 查看OpenResty防护状态（安装后）
sudo fail2ban-client status nginx-http-auth

# 解封IP
sudo fail2ban-client set sshd unbanip IP地址

# 更新OpenResty监控（1Panel安装OpenResty后）
sudo bash fail2ban-update-openresty.sh
```

### 1Panel OpenResty相关

通过1Panel安装OpenResty后：

```bash
# 查看OpenResty状态
sudo systemctl status openresty

# 测试配置
sudo /usr/local/openresty/nginx/sbin/nginx -t

# 重载配置
sudo /usr/local/openresty/nginx/sbin/nginx -s reload

# 查看日志
sudo tail -f /opt/1panel/apps/openresty/openresty/nginx/logs/error.log
```

### IPv4优先配置

系统已配置IPv4优先于IPv6，可以通过以下方式验证：

```bash
# 查看gai.conf配置
cat /etc/gai.conf

# 测试DNS解析（应该优先返回IPv4地址）
getent aaaa google.com  # 查看IPv6地址
getent a google.com      # 查看IPv4地址

# 临时禁用IPv6（如果需要）
sudo sysctl -w net.ipv6.conf.all.disable_ipv6=1
sudo sysctl -w net.ipv6.conf.default.disable_ipv6=1
```

## 📊 日志文件

脚本执行日志保存在：`/var/log/vps_init_YYYYMMDD_HHMMSS.log`

查看日志：

```bash
# 查看最新日志
sudo tail -f /var/log/vps_init_*.log

# 查看所有日志
sudo ls -lh /var/log/vps_init_*.log
```

## 🛡️ 安全建议

1. **修改默认密码**: 首次登录后立即修改1Panel和系统用户密码
2. **配置SSH密钥**: 建议使用SSH密钥登录，禁用密码登录
3. **更改默认端口**: 修改SSH端口以增加安全性
4. **定期更新**: 定期运行 `apt update && apt upgrade` 更新系统
5. **备份数据**: 定期备份重要数据和配置文件

## 🐛 故障排除

### Docker安装失败

```bash
# 清理旧版本
sudo apt-get remove docker docker-engine docker.io containerd runc

# 重新安装
sudo apt-get update
sudo apt-get install docker-ce docker-ce-cli containerd.io
```

### 1Panel无法访问

```bash
# 检查服务状态
sudo systemctl status 1panel

# 查看日志
sudo journalctl -u 1panel -f

# 重启服务
sudo systemctl restart 1panel
```

### Fail2ban误封IP

```bash
# 查看被封IP列表
sudo fail2ban-client status sshd

# 解封IP
sudo fail2ban-client set sshd unbanip 你的IP地址
```

### 1Panel OpenResty无法启动

```bash
# 检查配置文件
sudo /usr/local/openresty/nginx/sbin/nginx -t

# 查看错误日志
sudo tail -f /opt/1panel/apps/openresty/openresty/nginx/logs/error.log

# 检查端口占用
sudo netstat -tlnp | grep :80
```

### Fail2ban未监控OpenResty日志

在通过1Panel安装OpenResty后，运行更新脚本：

```bash
sudo bash fail2ban-update-openresty.sh
```

该脚本会自动检测1Panel OpenResty日志路径并更新Fail2ban配置。

## 📚 相关资源

- [1Panel官方文档](https://1panel.cn/docs/)
- [Docker官方文档](https://docs.docker.com/)
- [OpenResty官方文档](https://openresty.org/cn/)
- [Fail2ban官方文档](https://fail2ban.readthedocs.io/)
- [腾讯云镜像源](https://mirrors.cloud.tencent.com/)

## 📄 许可证

本脚本基于MIT许可证发布，可自由使用和修改。

## 🤝 贡献

欢迎提交Issue和Pull Request来改进这个脚本。

## ⚠️ 免责声明

本脚本仅供学习和测试使用。在生产环境使用前，请充分测试并根据实际需求进行调整。使用本脚本所造成的任何损失，作者不承担责任。

## 📞 支持

如有问题或建议，请通过以下方式联系：

- 提交Issue
- 发送邮件
- 加入讨论组

---

**最后更新**: 2025-02-01
**版本**: 2.4.0

## 更新日志

### v2.4.0 (2025-02-01)
- 使用1Panel CLI (`1pctl`) 命令安装OpenResty
- 替代API方式，更稳定可靠
- 支持通过 `1pctl app install/search/list/status` 管理应用

### v2.3.0 (2025-02-01)
- 自动安装最新版独立 Docker Compose
- 从 GitHub API 获取最新版本号
- 安装后显示 Docker Compose 版本信息

### v2.2.0 (2025-02-01)
- 配置IPv4优先于IPv6（通过gai.conf）
- 新增IPv6配置选项（可选禁用）

### v2.1.0 (2025-02-01)
- 通过1Panel API自动安装OpenResty应用
- 安装完成后自动配置Fail2ban监控OpenResty日志
- 新增备用手动安装方式（API失败时）

### v2.0.0 (2025-02-01)
- 移除硬编码密码，改为交互式输入
- 添加BBR3网络优化支持
- Fail2ban增加对1Panel OpenResty日志的监控支持
- 新增fail2ban-update-openresty.sh辅助脚本

### v1.0.0
- 初始版本
- 支持系统更新、Docker、1Panel、OpenResty、Fail2ban安装
