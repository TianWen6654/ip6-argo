#!/bin/bash
# onekey suoha - Full Protocol Edition (独立IP全栈/NAT自定义端口订阅双模式 + 全链路0-RTT + 1080P/4K内核优化 + 官方Sing-box主力 + 单Argo双路径 + 5优选域名 + 固定端口段隔离 + 随机订阅路径 + 14协议全栈)

export PATH=$PATH:/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin

ACTION="${1:-install}"

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

function show_progress() {
    local pct=$1
    local msg="$2"
    local width=32
    local filled=$((pct * width / 100))
    local empty=$((width - filled))
    local bar_filled=""
    local bar_empty=""

    if [ $filled -gt 0 ]; then
        bar_filled=$(printf "%${filled}s" | tr ' ' '=')
    fi
    if [ $empty -gt 0 ]; then
        bar_empty=$(printf "%${empty}s" | tr ' ' '.')
    fi

    printf "\r\033[K${CYAN}[${GREEN}${bar_filled}${NC}${bar_empty}${CYAN}] ${YELLOW}%3d%%${NC} - %s" "$pct" "$msg"
}

linux_os=("Debian" "Ubuntu" "CentOS" "Fedora" "Alpine")
linux_update=("apt update" "apt update" "yum -y update" "yum -y update" "apk update")
linux_install=("apt -y install" "apt -y install" "yum -y install" "yum -y install" "apk add -f")
n=0
OS_NAME=$(grep -i PRETTY_NAME /etc/os-release 2>/dev/null | cut -d \" -f2 | awk '{print $1}')

for i in "${linux_os[@]}"; do
    if [ "$i" == "$OS_NAME" ]; then
        break
    else
        n=$((n+1))
    fi
done

if [ $n -eq 5 ]; then
    n=0
fi

# 针对 1080P / 4K 高码率视频流媒体与 0-RTT TCP Fast Open 进行内核级网络优化
function optimize_network_4k() {
    show_progress 2 "正在执行 TCP/UDP 1080P/4K 流媒体、BBR 与 TCP Fast Open (0-RTT) 内核优化..."

    modprobe tcp_bbr >/dev/null 2>&1
    ulimit -n 1048576 >/dev/null 2>&1

    local total_mem_mb
    total_mem_mb=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo 2>/dev/null)
    local max_buf=33554432
    local def_buf=1048576
    if [[ -n "$total_mem_mb" && "$total_mem_mb" -lt 512 ]]; then
        max_buf=8388608
        def_buf=262144
    fi

    if [ -w /etc ] && [ -w /proc/sys ]; then
        mkdir -p /etc/sysctl.d >/dev/null 2>&1
        cat > /etc/sysctl.d/99-suoha-4k.conf <<EOF # ${max_buf} & (0-RTT (Hysteria2 (保持安全默认握手机制，不抢占监听端口段) (适配 -p / /etc/sysctl.d/99-suoha-4k.conf 0-RTT 1. 1080P 2. 3. 4. 4K 5. 60fps 65536 87380 BBR EOF FQ Fast Juicity) OneKey Open Optimization="==" QUIC Streaming Suoha TCP TUIC UDP Video net.core.default_qdisc="fq" net.core.netdev_max_backlog="16384" net.core.rmem_default="${def_buf}" net.core.rmem_max="${max_buf}" net.core.somaxconn="8192" net.core.wmem_default="${def_buf}" net.core.wmem_max="${max_buf}" net.ipv4.tcp_congestion_control="bbr" net.ipv4.tcp_fastopen="3" net.ipv4.tcp_max_syn_backlog="8192" net.ipv4.tcp_rmem="4096" net.ipv4.tcp_slow_start_after_idle="0" net.ipv4.tcp_wmem="4096" net.ipv4.udp_rmem_min="16384" net.ipv4.udp_wmem_min="16384" sysctl v5 开启 拥塞控制与 服务端与客户端双向支持) 突发高码率队列防丢包 视频暂停恢复防降速 读写缓冲区窗口扩容 队列调度 高码率视频流)>/dev/null 2>&1 || sysctl --system >/dev/null 2>&1
    fi
}

install_deps() {
    local deps=("unzip" "curl" "python3" "openssl" "tar" "jq")
    local need_update=0
    for dep in "${deps[@]}"; do
        if [ -z "$(type -P "$dep")" ]; then
            need_update=1
            break
        fi
    done

    if [ $need_update -eq 1 ]; then
        show_progress 5 "正在更新系统软件源..."
        ${linux_update[$n]} >/dev/null 2>&1
        local total_deps=${#deps[@]}
        local idx=0
        for dep in "${deps[@]}"; do
            idx=$((idx+1))
            local step_pct=$((5 + idx * 7 / total_deps))
            if [ -z "$(type -P "$dep")" ]; then
                show_progress $step_pct "正在安装依赖组件: ${dep}..."
                ${linux_install[$n]} "$dep" >/dev/null 2>&1
            fi
        done
    fi
    show_progress 12 "系统基础依赖检查完成"
}

function get_server_ip() {
    local ip=""
    ip=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')
    if [[ ! "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ || "$ip" =~ ^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|127\.) ]]; then
        ip=$(curl -s4 --connect-timeout 3 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null | awk -F= '/ip/{print $2}' | tr -d '\n\r ')
    fi
    if [[ ! "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        ip=$(curl -s4 --connect-timeout 3 https://ipv4.icanhazip.com 2>/dev/null | tr -d '\n\r ')
    fi
    if [[ ! "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        ip=$(curl -s4 --connect-timeout 3 https://api.ip.sb/ip 2>/dev/null | tr -d '\n\r ')
    fi
    if [[ "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "$ip"
    fi
}

function get_server_ipv6() {
    local ip6=""
    ip6=$(curl -s6 --connect-timeout 3 https://api64.ipify.org 2>/dev/null | tr -d '\n\r ')
    if [ -z "$ip6" ]; then
        ip6=$(curl -s6 --connect-timeout 3 https://ipv6.icanhazip.com 2>/dev/null | tr -d '\n\r ')
    fi
    if [ -z "$ip6" ]; then
        ip6=$(ip -6 addr show scope global 2>/dev/null | grep inet6 | awk '{print $2}' | cut -d/ -f1 | head -n 1 | tr -d '\n\r ')
    fi
    echo "$ip6"
}

function open_firewall_port() {
    local port="$1"
    if command -v ufw >/dev/null 2>&1; then
        if ufw status 2>/dev/null | grep -q "Status: active"; then
            ufw allow "${port}/tcp" >/dev/null 2>&1
            ufw allow "${port}/udp" >/dev/null 2>&1
        fi
    fi
    if command -v firewall-cmd >/dev/null 2>&1; then
        if systemctl is-active --quiet firewalld 2>/dev/null; then
            firewall-cmd --zone=public --add-port="${port}/tcp" >/dev/null 2>&1
            firewall-cmd --zone=public --add-port="${port}/udp" >/dev/null 2>&1
        fi
    fi
    if command -v iptables >/dev/null 2>&1; then
        iptables -C INPUT -p tcp --dport "${port}" -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport "${port}" -j ACCEPT >/dev/null 2>&1
        iptables -C INPUT -p udp --dport "${port}" -j ACCEPT 2>/dev/null || iptables -I INPUT -p udp --dport "${port}" -j ACCEPT >/dev/null 2>&1
    fi
    if command -v ip6tables >/dev/null 2>&1; then
        ip6tables -C INPUT -p tcp --dport "${port}" -j ACCEPT 2>/dev/null || ip6tables -I INPUT -p tcp --dport "${port}" -j ACCEPT >/dev/null 2>&1
        ip6tables -C INPUT -p udp --dport "${port}" -j ACCEPT 2>/dev/null || ip6tables -I INPUT -p udp --dport "${port}" -j ACCEPT >/dev/null 2>&1
    fi
}

function get_or_create_base_port() {
    local port_file="/etc/suoha_base_port"
    local port=""
    if [ -f "$port_file" ]; then
        port=$(tr -d '\n\r ' < "$port_file")
    fi
    # 限定在 21000-24900 范围，与订阅端口段 (25000-34999) 彻底隔离永不冲突
    if [[ -z "$port" || ! "$port" =~ ^[0-9]+$ || "$port" -lt 21000 || "$port" -gt 24900 ]]; then
        port=$((RANDOM%3900+21000))
        echo "$port" > "$port_file"
    fi
    echo "$port"
}

function get_or_create_sub_port() {
    local port_file="/etc/suoha_sub_port"
    local port=""
    if [ -f "$port_file" ]; then
        port=$(cat "$port_file" | tr -d '\n\r ')
    fi
    if [[ -z "$port" || ! "$port" =~ ^[0-9]+$ || "$port" -lt 25000 ]]; then
        port=$((RANDOM%10000+25000))
        echo "$port" > "$port_file"
    fi
    open_firewall_port "$port"
    echo "$port"
}

function get_or_create_sub_token() {
    local token_file="/etc/suoha_sub_token"
    local token=""
    if [ -f "$token_file" ]; then
        token=$(tr -dc 'a-zA-Z0-9' < "$token_file")
    fi
    if [ -z "$token" ]; then
        token=$(openssl rand -hex 8)
        echo "$token" > "$token_file"
    fi
    echo "$token"
}

function safe_kill_pidfile() {
    local pid_file="$1"
    if [ -f "$pid_file" ]; then
        local target_pid
        target_pid=$(tr -d ' \n\r' < "$pid_file")
        if [[ "$target_pid" =~ ^[0-9]+$ ]] && [ "$target_pid" != "$$" ] && [ "$target_pid" != "$PPID" ]; then
            kill -9 "$target_pid" >/dev/null 2>&1
        fi
        rm -f "$pid_file"
    fi
}

function safe_kill_python_proc() {
    local keyword="$1"
    local pid
    for pid in $(pidof python3 2>/dev/null); do
        if [ "$pid" != "$$" ] && [ "$pid" != "$PPID" ]; then
            if tr '\0' ' ' < "/proc/${pid}/cmdline" 2>/dev/null | grep -qF "$keyword"; then
                kill -9 "$pid" >/dev/null 2>&1
            fi
        fi
    done
}

function start_sub_server() {
    local web_dir="$1"
    local port="$2"
    local bind_addr="${3:-::}"

    safe_kill_pidfile "/opt/suoha_quick/sub_http.pid"
    if command -v fuser >/dev/null 2>&1; then
        fuser -k "${port}/tcp" >/dev/null 2>&1
    fi
    safe_kill_python_proc "http.server"
    sleep 0.5

    if [ -x "$(command -v python3)" ]; then
        nohup python3 -m http.server "$port" --bind "$bind_addr" --directory "$web_dir" >/dev/null 2>&1 </dev/null &
        echo $! > /opt/suoha_quick/sub_http.pid
    fi
}

function sync_to_static_web() {
    local src_dir="$1"
    local token="$2"
    local static_root="/var/www/suoha_sub"
    local static_dir="${static_root}/${token}"
    rm -rf "$static_root" >/dev/null 2>&1
    mkdir -p "$static_dir" >/dev/null 2>&1
    # 写入空白 index.html 防止目录浏览暴露随机路径
    touch "${static_root}/index.html" "${static_dir}/index.html" 2>/dev/null
    [ -f "${src_dir}/nodes.txt" ] && cp -f "${src_dir}/nodes.txt" "${static_dir}/nodes.txt" 2>/dev/null
    [ -f "${src_dir}/sub.txt" ] && cp -f "${src_dir}/sub.txt" "${static_dir}/sub.txt" 2>/dev/null
    [ -f "${src_dir}/clash.yaml" ] && cp -f "${src_dir}/clash.yaml" "${static_dir}/clash.yaml" 2>/dev/null
    [ -f "${src_dir}/surge.conf" ] && cp -f "${src_dir}/surge.conf" "${static_dir}/surge.conf" 2>/dev/null
}

function stop_all_services() {
    if command -v systemctl >/dev/null 2>&1; then
        systemctl stop mita >/dev/null 2>&1 || true
    fi

    safe_kill_pidfile "/opt/suoha_quick/singbox.pid"
    safe_kill_pidfile "/opt/suoha_quick/cf_main.pid"
    safe_kill_pidfile "/opt/suoha_quick/cf_vl.pid"
    safe_kill_pidfile "/opt/suoha_quick/cf_tr.pid"
    safe_kill_pidfile "/opt/suoha_quick/argo_router.pid"
    safe_kill_pidfile "/opt/suoha_quick/snell.pid"
    safe_kill_pidfile "/opt/suoha_quick/snell_v6.pid"
    safe_kill_pidfile "/opt/suoha_quick/juicity.pid"
    safe_kill_pidfile "/opt/suoha_quick/brook.pid"
    safe_kill_pidfile "/opt/suoha_quick/mita.pid"
    safe_kill_pidfile "/opt/suoha_quick/sudoku.pid"
    safe_kill_pidfile "/opt/suoha_quick/sub_http.pid"

    safe_kill_python_proc "argo_router.py"
    safe_kill_python_proc "/var/www/suoha_sub"

    if command -v killall >/dev/null 2>&1; then
        killall -9 sing-box cloudflared-linux snell-server snell-server-v6 juicity-server brook mita sudoku >/dev/null 2>&1
    else
        for bin_name in sing-box cloudflared-linux snell-server snell-server-v6 juicity-server brook mita sudoku; do
            for pid in $(pidof "$bin_name" 2>/dev/null); do
                if [ "$pid" != "$$" ] && [ "$pid" != "$PPID" ]; then
                    kill -9 "$pid" >/dev/null 2>&1
                fi
            done
        done
    fi
    sleep 1
}

function uninstall_all() {
    show_progress 20 "正在停止运行中的全协议代理进程..."
    stop_all_services
    if command -v dpkg >/dev/null 2>&1 && dpkg -s mita >/dev/null 2>&1; then
        dpkg -r mita >/dev/null 2>&1 || true
    fi
    sleep 0.5
    show_progress 60 "正在清理 HTTP 订阅守护进程..."
    if [ -f "/etc/suoha_sub_port" ]; then
        local old_port
        old_port=$(tr -d ' \n\r' < /etc/suoha_sub_port)
        if [[ "$old_port" =~ ^[0-9]+$ ]] && command -v fuser >/dev/null 2>&1; then
            fuser -k "${old_port}/tcp" >/dev/null 2>&1
        fi
    fi
    sleep 0.5
    show_progress 90 "正在删除配置文件、内核调优与证书目录..."
    rm -rf /opt/suoha /opt/suoha_quick /etc/suoha_base_port /etc/suoha_sub_port /etc/suoha_sub_token /var/www/suoha_sub /usr/bin/suoha /etc/sysctl.d/99-suoha-4k.conf /etc/mita /var/run/mita /var/cache/mita
    sysctl --system >/dev/null 2>&1
    show_progress 100 "卸载清理完成！"
    echo -e "\n所有梭哈全协议服务、内核网络调优及订阅文件已彻底清理完成。"
    exit 0
}

if [ "$ACTION" == "uninstall" ]; then
    uninstall_all
fi

function quicktunnel_all_in_one() {
    clear
    echo -e "${CYAN}==================================================================${NC}"
    echo -e "${GREEN}   一键全协议梭哈部署启动中 (14协议全栈 + 0-RTT + 4K内核调优)${NC}"
    echo -e "${CYAN}==================================================================${NC}"
    echo -e "${YELLOW}请选择当前 VPS 类型：${NC}"
    echo -e "  ${GREEN}1.${NC} 独立IP VPS (按原有固定IP与端口部署全部 14 协议及订阅)"
    echo -e "  ${GREEN}2.${NC} NAT VPS    (仅保留 Argo + IPv6 节点，填写可用端口获取订阅链接)"
    echo -e "${CYAN}==================================================================${NC}"

    local vps_mode=""
    read -rp "请输入选项 [1/2] (默认 1): " vps_mode
    vps_mode="${vps_mode:-1}"
    if [ "$vps_mode" != "2" ]; then
        vps_mode="1"
    fi

    local nat_inner_port=""
    local nat_outer_port=""
    if [ "$vps_mode" == "2" ]; then
        echo ""
        while true; do
            read -rp "请输入 NAT VPS 内部监听的可用订阅端口 (例如 20001): " nat_inner_port
            if [[ "$nat_inner_port" =~ ^[0-9]+$ ]] && [ "$nat_inner_port" -ge 1 ] && [ "$nat_inner_port" -le 65535 ]; then
                break
            fi
            echo -e "${RED}错误：端口号无效，请输入 1-65535 之间的数字。${NC}"
        done

        while true; do
            read -rp "请输入对应的公网映射端口 (若内外网端口一致，直接回车): " nat_outer_port
            if [ -z "$nat_outer_port" ]; then
                nat_outer_port="$nat_inner_port"
                break
            elif [[ "$nat_outer_port" =~ ^[0-9]+$ ]] && [ "$nat_outer_port" -ge 1 ] && [ "$nat_outer_port" -le 65535 ]; then
                break
            fi
            echo -e "${RED}错误：公网端口号无效，请输入 1-65535 之间的数字。${NC}"
        done
        echo -e "\n已选择模式: ${GREEN}NAT VPS (订阅端口: 内部 ${nat_inner_port} -> 公网 ${nat_outer_port})${NC}\n"
    else
        echo -e "\n已选择模式: ${GREEN}独立IP VPS (全协议 + 原有固定端口订阅)${NC}\n"
    fi

    show_progress 1 "初始化运行环境并彻底清空旧进程与历史文件..."
    stop_all_services
    optimize_network_4k
    install_deps

    rm -rf /opt/suoha /opt/suoha_quick /var/www/suoha_sub
    mkdir -p /opt/suoha_quick/cert >/dev/null 2>&1
    cd /opt/suoha_quick || exit 1

    # 1. 架构识别与核心下载
    local arch_sb=""
    local arch_cf=""
    local arch_snell=""
    local arch_juicity=""
    local arch_brook=""
    local arch_mita=""
    local arch_sudoku=""

    case "$(uname -m)" in
        x86_64 | x64 | amd64 )
            arch_sb="linux-amd64"
            arch_cf="linux-amd64"
            arch_snell="linux-amd64"
            arch_juicity="linux-x86_64"
            arch_brook="linux_amd64"
            arch_mita="amd64"
            arch_sudoku="linux-amd64"
            ;;
        i386 | i686 )
            arch_sb="linux-386"
            arch_cf="linux-386"
            arch_snell="linux-i386"
            arch_juicity="linux-x86_32"
            arch_brook="linux_386"
            arch_mita="386"
            arch_sudoku="linux-386"
            ;;
        armv8 | arm64 | aarch64 )
            arch_sb="linux-arm64"
            arch_cf="linux-arm64"
            arch_snell="linux-aarch64"
            arch_juicity="linux-arm64"
            arch_brook="linux_arm64"
            arch_mita="arm64"
            arch_sudoku="linux-arm64"
            ;;
        armv7l )
            arch_sb="linux-armv7"
            arch_cf="linux-arm"
            arch_snell="linux-armv7l"
            arch_juicity="linux-armv7"
            arch_brook="linux_arm7"
            arch_mita="arm"
            arch_sudoku="linux-armv7"
            ;;
        * )
            echo -e "\n${RED}当前架构 $(uname -m) 暂不支持！${NC}"
            exit 1
            ;;
    esac

    show_progress 14 "正在获取官方 Sing-box 稳定版核心..."
    local sb_version
    sb_version=$(curl -s https://api.github.com/repos/SagerNet/sing-box/releases/latest | grep '"tag_name":' | sed -E 's/.*"v([^"]+)".*/\1/')
    if [ -z "$sb_version" ]; then
        sb_version="1.12.12"
    fi

    show_progress 18 "正在下载官方 Sing-box v${sb_version} 主力核心 (含 Naive)..."
    curl -sL "https://github.com/SagerNet/sing-box/releases/download/v${sb_version}/sing-box-${sb_version}-${arch_sb}.tar.gz" -o sb.tar.gz
    tar -xzf sb.tar.gz >/dev/null 2>&1
    mv "sing-box-${sb_version}-${arch_sb}/sing-box" /opt/suoha_quick/sing-box 2>/dev/null
    rm -rf "sing-box-${sb_version}-${arch_sb}" sb.tar.gz

    show_progress 24 "正在下载 Cloudflare Argo 隧道组件..."
    curl -sL "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-${arch_cf}" -o /opt/suoha_quick/cloudflared-linux

    show_progress 30 "正在下载官方 Snell v4.1.1 双栈服务端..."
    curl -sL "https://dl.nssurge.com/snell/snell-server-v4.1.1-${arch_snell}.zip" -o snell.zip
    if [ -s snell.zip ] && unzip -t snell.zip >/dev/null 2>&1; then
        unzip -oq snell.zip -d /opt/suoha_quick/ >/dev/null 2>&1
    fi
    rm -f snell.zip

    local mita_bin=""
    local mita_systemd=0

    # 独立IP模式下载 Juicity / Brook / Mieru / Sudoku，NAT模式跳过
    if [ "$vps_mode" != "2" ]; then
        show_progress 35 "正在下载 Juicity 服务端..."
        curl -sL "https://github.com/juicity/juicity/releases/latest/download/juicity-${arch_juicity}.zip" -o juicity.zip
        if [ -s juicity.zip ] && unzip -t juicity.zip >/dev/null 2>&1; then
            mkdir -p /opt/suoha_quick/tmp_juicity
            unzip -oq juicity.zip -d /opt/suoha_quick/tmp_juicity >/dev/null 2>&1
            local jbin
            jbin=$(find /opt/suoha_quick/tmp_juicity -type f -name "juicity-server" | head -n 1)
            [ -n "$jbin" ] && mv "$jbin" /opt/suoha_quick/juicity-server
            rm -rf /opt/suoha_quick/tmp_juicity
        fi
        rm -f juicity.zip

        show_progress 40 "正在下载 Brook 服务端..."
        curl -sL "https://github.com/txthinking/brook/releases/latest/download/brook_${arch_brook}" -o /opt/suoha_quick/brook

        show_progress 44 "正在下载并安装 Mieru (mita) 官方服务端..."
        local mita_deb_url
        mita_deb_url=$(curl -s "https://api.github.com/repos/enfein/mieru/releases/latest" \
            | grep -oE "https://github\.com/enfein/mieru/releases/download/[^\"]*mita_[^\"]*_${arch_mita}\.deb\"" \
            | tr -d '"' | head -n 1)
        if [ -n "$mita_deb_url" ]; then
            mkdir -p /opt/suoha_quick/tmp_mita
            curl -sL "$mita_deb_url" -o /opt/suoha_quick/tmp_mita/mita.deb
            if [ -s /opt/suoha_quick/tmp_mita/mita.deb ]; then
                if command -v dpkg >/dev/null 2>&1 && command -v systemctl >/dev/null 2>&1; then
                    dpkg -i /opt/suoha_quick/tmp_mita/mita.deb >/dev/null 2>&1 || true
                    if command -v mita >/dev/null 2>&1; then
                        mita_bin=$(command -v mita)
                        mita_systemd=1
                    fi
                fi
                if [ -z "$mita_bin" ]; then
                    if command -v dpkg-deb >/dev/null 2>&1; then
                        dpkg-deb -x /opt/suoha_quick/tmp_mita/mita.deb /opt/suoha_quick/tmp_mita/extract >/dev/null 2>&1
                    elif command -v ar >/dev/null 2>&1; then
                        (cd /opt/suoha_quick/tmp_mita && ar x mita.deb && mkdir -p extract && tar -xf data.tar.* -C extract) >/dev/null 2>&1
                    fi
                    local mbin
                    mbin=$(find /opt/suoha_quick/tmp_mita/extract -type f -name "mita" 2>/dev/null | head -n 1)
                    if [ -n "$mbin" ]; then
                        mv -f "$mbin" /opt/suoha_quick/mita
                        chmod +x /opt/suoha_quick/mita
                        mita_bin="/opt/suoha_quick/mita"
                    fi
                fi
            fi
            rm -rf /opt/suoha_quick/tmp_mita
        fi

        show_progress 47 "正在下载 Sudoku 服务端..."
        local sudoku_url
        sudoku_url=$(curl -s "https://api.github.com/repos/SUDOKU-ASCII/sudoku/releases/latest" | grep -oE "https://github\.com/SUDOKU-ASCII/sudoku/releases/download/[^\"]*${arch_sudoku}[^\"]*" | head -n 1)
        if [ -n "$sudoku_url" ]; then
            if [[ "$sudoku_url" == *.tar.gz ]]; then
                curl -sL "$sudoku_url" -o sudoku.tar.gz
                if [ -s sudoku.tar.gz ] && tar -tzf sudoku.tar.gz >/dev/null 2>&1; then
                    mkdir -p /opt/suoha_quick/tmp_sudoku
                    tar -xzf sudoku.tar.gz -C /opt/suoha_quick/tmp_sudoku >/dev/null 2>&1
                    local sbin
                    sbin=$(find /opt/suoha_quick/tmp_sudoku -type f -name "*sudoku*" | head -n 1)
                    [ -n "$sbin" ] && mv "$sbin" /opt/suoha_quick/sudoku
                    rm -rf /opt/suoha_quick/tmp_sudoku
                fi
                rm -f sudoku.tar.gz
            elif [[ "$sudoku_url" == *.zip ]]; then
                curl -sL "$sudoku_url" -o sudoku.zip
                if [ -s sudoku.zip ] && unzip -t sudoku.zip >/dev/null 2>&1; then
                    mkdir -p /opt/suoha_quick/tmp_sudoku
                    unzip -oq sudoku.zip -d /opt/suoha_quick/tmp_sudoku >/dev/null 2>&1
                    local sbin
                    sbin=$(find /opt/suoha_quick/tmp_sudoku -type f -name "*sudoku*" | head -n 1)
                    [ -n "$sbin" ] && mv "$sbin" /opt/suoha_quick/sudoku
                    rm -rf /opt/suoha_quick/tmp_sudoku
                fi
                rm -f sudoku.zip
            else
                curl -sL "$sudoku_url" -o /opt/suoha_quick/sudoku
            fi
        fi
    fi

    chmod +x /opt/suoha_quick/sing-box /opt/suoha_quick/cloudflared-linux 2>/dev/null
    [ -f /opt/suoha_quick/snell-server ] && chmod +x /opt/suoha_quick/snell-server
    [ -f /opt/suoha_quick/juicity-server ] && chmod +x /opt/suoha_quick/juicity-server
    [ -f /opt/suoha_quick/brook ] && chmod +x /opt/suoha_quick/brook
    [ -f /opt/suoha_quick/sudoku ] && chmod +x /opt/suoha_quick/sudoku

    if [ ! -x /opt/suoha_quick/sing-box ] || [ ! -x /opt/suoha_quick/cloudflared-linux ]; then
        echo -e "\n${RED}核心文件下载失败，请检查服务器网络连接（GitHub 访问是否正常）！${NC}"
        exit 1
    fi

    # 2. 探测服务器公网 IPv4 与 IPv6
    show_progress 49 "正在探测服务器双栈公网 IP..."
    local server_ip
    server_ip=$(get_server_ip)
    local server_ipv6
    server_ipv6=$(get_server_ipv6)

    # 3. 生成自签名 www.bing.com 证书与 Reality 密钥
    show_progress 52 "正在自签 www.bing.com TLS 证书与 Reality X25519 密钥..."
    openssl ecparam -genkey -name prime256v1 -out /opt/suoha_quick/cert/bing.key >/dev/null 2>&1
    openssl req -new -x509 -days 3650 -key /opt/suoha_quick/cert/bing.key \
        -out /opt/suoha_quick/cert/bing.crt \
        -subj "/C=US/ST=Washington/L=Redmond/O=Microsoft Corporation/CN=www.bing.com" \
        -addext "subjectAltName=DNS:www.bing.com,DNS:bing.com" >/dev/null 2>&1

    local reality_keys
    reality_keys=$(/opt/suoha_quick/sing-box generate reality-keypair)
    local reality_priv
    reality_priv=$(echo "$reality_keys" | awk '/PrivateKey:/ {print $2}')
    local reality_pub
    reality_pub=$(echo "$reality_keys" | awk '/PublicKey:/ {print $2}')
    local reality_sid
    reality_sid=$(openssl rand -hex 8)

    # 4. 分配持久化直连端口段与凭证 (重复运行保持端口不变，彻底避免端口冲突与安全组失效)
    local uuid
    uuid=$(cat /proc/sys/kernel/random/uuid)
    local short_id
    short_id=$(echo "$uuid" | awk -F- '{print $1}')
    local urlpath_vless="vl-${short_id}"
    local urlpath_trojan="tr-${short_id}"
    local grpc_service="gr-${short_id}"
    local password_all
    password_all=$(openssl rand -hex 12)
    local naive_user="user_${short_id}"
    local mieru_user="mieru_${short_id}"
    local ss_method="aes-128-gcm"
    local ss_password
    ss_password=$(openssl rand -hex 12)

    local port_argo_entry=$((RANDOM%5000+11000))
    local port_argo_vl=$((port_argo_entry+1))
    local port_argo_tr=$((port_argo_entry+2))

    local port_reality
    port_reality=$(get_or_create_base_port)
    local port_anytls=$((port_reality+1))
    local port_hy2=$((port_reality+2))
    local port_tuic=$((port_reality+3))
    local port_snell=$((port_reality+4))
    local port_ss_v6=$((port_reality+5))
    local port_rel_grpc=$((port_reality+6))
    local port_naive=$((port_reality+7))
    local port_juicity=$((port_reality+8))
    local port_brook=$((port_reality+9))
    local port_mieru=$((port_reality+10))
    local port_sudoku=$((port_reality+11))

    open_firewall_port "$port_snell"
    open_firewall_port "$port_ss_v6"
    if [ "$vps_mode" != "2" ]; then
        open_firewall_port "$port_reality"
        open_firewall_port "$port_rel_grpc"
        open_firewall_port "$port_anytls"
        open_firewall_port "$port_hy2"
        open_firewall_port "$port_tuic"
        open_firewall_port "$port_naive"
        open_firewall_port "$port_juicity"
        open_firewall_port "$port_brook"
        open_firewall_port "$port_mieru"
        open_firewall_port "$port_sudoku"
    fi

    # 5. 生成官方 Sing-box 主力配置文件
    show_progress 58 "正在写入官方 Sing-box 配置文件 (含全链路 0-RTT)..."
    if [ "$vps_mode" == "2" ]; then
        cat > /opt/suoha_quick/singbox.json <<EOF "${ss_method}", "${ss_password}" "${uuid}" "/${urlpath_trojan}", "/${urlpath_vless}", "127.0.0.1", "::", "Sec-WebSocket-Protocol" "argo-trojan-in", "argo-vless-in", "direct" "direct", "early_data_header_name": "error", "inbounds": "level": "listen": "listen_port": "log": "max_early_data": "method": "outbounds": "password": "path": "shadowsocks", "ss-ipv6-in", "tag": "tcp_fast_open": "timestamp": "transport": "trojan", "type": "users": "uuid": "vless", "ws", ${port_argo_tr}, ${port_argo_vl}, ${port_ss_v6}, 2048, EOF [ ] ], cat else true true, { } },> /opt/suoha_quick/singbox.json <<EOF " "${grpc_service}" "${naive_user}", "${password_all}" "${reality_priv}", "${reality_sid}" "${ss_method}", "${ss_password}" "${uuid}" "${uuid}", "/${urlpath_trojan}", "/${urlpath_vless}", "/opt/suoha_quick/cert/bing.crt", "/opt/suoha_quick/cert/bing.key" "0="30-30" "1="100-400" "127.0.0.1", "2="400-500,c,500-1000,c,500-1000,c,500-1000,c,500-1000" "3="9-9,500-1000" "4="500-1000" "5="500-1000" "6="500-1000" "7="500-1000" "::", "Sec-WebSocket-Protocol" "alpn": "anytls", "anytls-in", "argo-trojan-in", "argo-vless-in", "bbr", "certificate_path": "congestion_control": "direct" "direct", "early_data_header_name": "enabled": "error", "flow": "grpc", "h3" "handshake": "hy2-in", "hysteria2", "inbounds": "key_path": "level": "listen": "listen_port": "log": "max_early_data": "method": "naive", "naive-in", "outbounds": "padding_scheme": "password": "path": "private_key": "reality": "server": "server_name": "server_port": "service_name": "shadowsocks", "short_id": "ss-ipv6-in", "stop="8" "tag": "tcp_fast_open": "timestamp": "tls": "transport": "trojan", "tuic", "tuic-in", "type": "username": "users": "uuid": "vless", "vless-reality-grpc-in", "vless-reality-in", "ws", "www.bing.com", "xtls-rprx-vision" "zero_rtt_handshake": "正在启动代理守护进程..." ${port_anytls}, ${port_argo_tr}, ${port_argo_vl}, ${port_hy2}, ${port_naive}, ${port_reality}, ${port_rel_grpc}, ${port_ss_v6}, ${port_tuic}, ," -c /opt/suoha_quick/sing-box /opt/suoha_quick/singbox.json 2048, 443 64 EOF [ ] ], fi nohup run show_progress true true, { } },>/opt/suoha_quick/singbox.log 2>&1 </dev/null &
    local sb_pid=$!
    echo $sb_pid > /opt/suoha_quick/singbox.pid

    # 轻量本地 WebSocket 路径分流守护进程 (仅双协议转发，不复用订阅)
    cat > /opt/suoha_quick/argo_router.py <<EOF "127.0.0.1", "__main__": ${port_argo_entry}) ) /opt/suoha_quick/argo_router.py 1)[0] EOF Exception: True: \r\n"," __name__="=" async asyncio asyncio.gather( asyncio.open_connection("127.0.0.1", asyncio.run(main()) asyncio.start_server(handle_client, asyncio.wait_for(client_reader.readuntil(b"\r\n\r\n"), await b"/${urlpath_trojan}" break chunk="await" chunk: client_writer) client_writer): client_writer.close() def except finally: first_line="head.split(b" first_line: handle_client(client_reader, head="await" if import in main(): nohup not pass python3 reader.read(32768) relay(client_reader, relay(reader, relay(upstream_reader, server="await" server.serve_forever() server: target_port="${port_argo_tr}" target_port) timeout="10.0)" try: upstream_reader, upstream_writer="await" upstream_writer), upstream_writer.drain() upstream_writer.write(head) while with writer): writer.close() writer.drain() writer.write(chunk)>/dev/null 2>&1 </dev/null &
    echo $! > /opt/suoha_quick/argo_router.pid

    # 启动 Snell 双栈监听
    local snell_psk
    snell_psk=$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 24)
    local snell_installed=0
    local snell_status="未启用"

    if [ -x /opt/suoha_quick/snell-server ] && { [ "$vps_mode" != "2" ] || [ -n "$server_ipv6" ]; }; then
        cat > /opt/suoha_quick/snell.conf <<EOF -c /opt/suoha_quick/snell-server /opt/suoha_quick/snell.conf EOF [snell-server] ipv6="true" listen="::0:${port_snell}" nohup obfs="off" psk="${snell_psk}">/opt/suoha_quick/snell.log 2>&1 </dev/null &
        local snell_pid=$!
        echo $snell_pid > /opt/suoha_quick/snell.pid
        sleep 0.4
        if ! kill -0 "$snell_pid" 2>/dev/null; then
            sed -i "s|::0|0.0.0.0|g" /opt/suoha_quick/snell.conf
            nohup /opt/suoha_quick/snell-server -c /opt/suoha_quick/snell.conf >/opt/suoha_quick/snell.log 2>&1 </dev/null &
            snell_pid=$!
            echo $snell_pid > /opt/suoha_quick/snell.pid
            sleep 0.4
        fi
        if kill -0 "$snell_pid" 2>/dev/null; then
            snell_installed=1
            local listen_info
            listen_info=$(ss -tlpn 2>/dev/null | grep "pid=${snell_pid}" | awk '{print $4}' | tr '\n' ' ')
            snell_status="运行正常 (PID:${snell_pid} | 监听:${listen_info:-::0:${port_snell}})"
        fi
    fi

    local juicity_ok=0
    local juicity_status="NAT模式已跳过"
    local brook_ok=0
    local brook_status="NAT模式已跳过"
    local mieru_ok=0
    local mieru_status="NAT模式已跳过"
    local sudoku_ok=0
    local sudoku_status="NAT模式已跳过"

    if [ "$vps_mode" != "2" ]; then
        # 启动 Juicity 服务端
        juicity_status="未安装"
        if [ -x /opt/suoha_quick/juicity-server ]; then
            cat > /opt/suoha_quick/juicity.json <<EOF "${password_all}" "${uuid}": "/opt/suoha_quick/cert/bing.crt", "/opt/suoha_quick/cert/bing.key", ":${port_juicity}", "bbr", "certificate": "congestion_control": "error" "listen": "log_level": "private_key": "users": -c /opt/suoha_quick/juicity-server /opt/suoha_quick/juicity.json EOF nohup run { } },>/opt/suoha_quick/juicity.log 2>&1 </dev/null &
            local juicity_pid=$!
            echo $juicity_pid > /opt/suoha_quick/juicity.pid
            sleep 0.4
            if kill -0 "$juicity_pid" 2>/dev/null; then
                juicity_ok=1
                juicity_status="运行正常 (PID:${juicity_pid} | 端口:${port_juicity})"
            else
                juicity_status="启动失败: $(cat /opt/suoha_quick/juicity.log 2>/dev/null | tr '\n' ' ')"
            fi
        fi

        # 启动 Brook 服务端
        brook_status="未安装"
        if [ -x /opt/suoha_quick/brook ]; then
            nohup /opt/suoha_quick/brook server -l ":${port_brook}" -p "${password_all}" >/opt/suoha_quick/brook.log 2>&1 </dev/null &
            local brook_pid=$!
            echo $brook_pid > /opt/suoha_quick/brook.pid
            sleep 0.4
            if kill -0 "$brook_pid" 2>/dev/null; then
                brook_ok=1
                brook_status="运行正常 (PID:${brook_pid} | 端口:${port_brook})"
            else
                brook_status="启动失败: $(cat /opt/suoha_quick/brook.log 2>/dev/null | tr '\n' ' ')"
            fi
        fi

        # 启动 Mieru (mita) 服务端
        mieru_status="未安装"
        if [ -n "$mita_bin" ] && [ -x "$mita_bin" ]; then
            cat > /opt/suoha_quick/mieru.json <<EOF "${mieru_user}", "${password_all}" "ERROR", "TCP" "loggingLevel": "mtu": "name": "password": "port": "portBindings": "protocol": "users": $mita_systemd ${port_mieru}, -eq 1 1400 EOF [ ], ]; daemon-reload if systemctl then { }>/dev/null 2>&1 || true
                systemctl enable --now mita >/dev/null 2>&1 || systemctl restart mita >/dev/null 2>&1 || true
            else
                mkdir -p /var/run/mita /etc/mita /var/cache/mita
                nohup "$mita_bin" run >/opt/suoha_quick/mita.log 2>&1 </dev/null &
                echo $! > /opt/suoha_quick/mita.pid
            fi

            local m_wait=0
            while [ ! -S /var/run/mita/mita.sock ] && [ $m_wait -lt 10 ]; do
                sleep 0.5
                m_wait=$((m_wait+1))
            done

            if [ -S /var/run/mita/mita.sock ]; then
                "$mita_bin" stop >/dev/null 2>&1 || true
                "$mita_bin" replace config /opt/suoha_quick/mieru.json >/opt/suoha_quick/mita_apply.log 2>&1 || "$mita_bin" apply config /opt/suoha_quick/mieru.json >/opt/suoha_quick/mita_apply.log 2>&1
                "$mita_bin" start >/opt/suoha_quick/mita_start.log 2>&1
                sleep 0.8
                if ss -tlpn 2>/dev/null | grep -q ":${port_mieru}"; then
                    mieru_ok=1
                    mieru_status="运行正常 (端口:${port_mieru} | 协议:TCP)"
                else
                    mieru_status="端口未监听: $(cat /opt/suoha_quick/mita_start.log /opt/suoha_quick/mita_apply.log 2>/dev/null | tr '\n' ' ')"
                fi
            else
                mieru_status="守护进程未就绪: $(cat /opt/suoha_quick/mita.log 2>/dev/null | tr '\n' ' ')"
            fi
        fi

        # 启动 Sudoku 服务端
        sudoku_status="未安装"
        if [ -x /opt/suoha_quick/sudoku ]; then
            cat > /opt/suoha_quick/sudoku.json <<EOF "${password_all}", "aead": "aes-128-gcm", "key": "local_port": "mode": "padding_max": "padding_min": "server", ${port_sudoku}, -c /opt/suoha_quick/sudoku /opt/suoha_quick/sudoku.json 10, 30 EOF nohup { }>/opt/suoha_quick/sudoku.log 2>&1 </dev/null &
            local sudoku_pid=$!
            echo $sudoku_pid > /opt/suoha_quick/sudoku.pid
            sleep 0.4
            if kill -0 "$sudoku_pid" 2>/dev/null; then
                sudoku_ok=1
                sudoku_status="运行正常 (PID:${sudoku_pid} | 端口:${port_sudoku})"
            else
                sudoku_status="启动失败: $(cat /opt/suoha_quick/sudoku.log 2>/dev/null | tr '\n' ' ')"
            fi
        fi
    fi

    local sb_status="运行正常 (PID:${sb_pid})"
    if ! kill -0 "$sb_pid" 2>/dev/null; then
        sb_status="异常: $(cat /opt/suoha_quick/singbox.log 2>/dev/null | tr '\n' ' ')"
    fi

    # 6. 拉起单个 Cloudflare Argo 隧道 (双协议共用同一 Argo 域名)
    show_progress 70 "正在获取机房归属并建立单 Argo 双路径隧道..."
    local ips=4
    if [ -z "$server_ip" ] && [ -n "$server_ipv6" ]; then
        ips=6
    fi

    local isp
    isp=$(curl -${ips} -s --connect-timeout 3 https://speed.cloudflare.com/meta 2>/dev/null | awk -F\" '{print $26"-"$18"-"$30}' | sed -e 's/ /_/g')
    local node_tag
    node_tag=$(echo "$isp" | sed -e 's/_/%20/g' -e 's/,/%2C/g')
    if [[ -z "$node_tag" || "$node_tag" == "--" || "$node_tag" == "-" ]]; then
        node_tag="Suoha_Node"
    fi

    show_progress 74 "正在申请 Argo 隧道 (VLESS /${urlpath_vless} + Trojan /${urlpath_trojan})..."
    nohup /opt/suoha_quick/cloudflared-linux tunnel --url "http://127.0.0.1:${port_argo_entry}" --no-autoupdate --edge-ip-version "$ips" --protocol http2 > /opt/suoha_quick/argo_main.log 2>&1 </dev/null &
    echo $! > /opt/suoha_quick/cf_main.pid

    local wait_sec=0
    local argo_domain=""
    while true; do
        wait_sec=$((wait_sec+1))
        argo_domain=$(grep -oE "https://[a-zA-Z0-9.-]+\.trycloudflare\.com" /opt/suoha_quick/argo_main.log 2>/dev/null | head -n 1 | awk -F// '{print $2}')

        if [ -n "$argo_domain" ]; then
            show_progress 92 "Argo 单域名双路径隧道分配成功: ${argo_domain}"
            break
        fi

        local dynamic_pct=$((74 + wait_sec))
        if [ $dynamic_pct -gt 91 ]; then
            dynamic_pct=91
        fi
        show_progress $dynamic_pct "等待 Argo 分配双协议共用域名 [${wait_sec}s]..."

        if [ $wait_sec -ge 25 ]; then
            wait_sec=0
            safe_kill_pidfile "/opt/suoha_quick/cf_main.pid"
            rm -f /opt/suoha_quick/argo_main.log
            show_progress 75 "Argo 获取超时，正在自动切换 QUIC 重连建立隧道..."
            nohup /opt/suoha_quick/cloudflared-linux tunnel --url "http://127.0.0.1:${port_argo_entry}" --no-autoupdate --edge-ip-version "$ips" --protocol quic > /opt/suoha_quick/argo_main.log 2>&1 </dev/null &
            echo $! > /opt/suoha_quick/cf_main.pid
            sleep 2
        else
            sleep 1
        fi
    done

    # 7. 生成节点链接与 Clash / Mihomo 配置文件
    show_progress 95 "正在生成全协议 0-RTT URI 链接与 Clash/Mihomo 聚合配置..."
    > /opt/suoha_quick/nodes.txt
    > /opt/suoha_quick/surge.conf

    cat > /opt/suoha_quick/clash.yaml <<EOF " "${!argo_domains[@]}"; "${opt_domains[@]}") "${opt_labels[@]}") "cf.877774.xyz" "cloudflare.182682.xyz" "saas.sin.fan" "skk.moe") "vless://${uuid}@${d}:443?encryption="none&security=tls&sni=${argo_domain}&type=ws&host=${argo_domain}&path=%2F${urlpath_vless}%3Fed%3D2048#${pname}" "优选182682" "优选877774" "优选saas.sin.fan" "优选skk.moe") # $argo_domain"" (A) 7890 7891 Argo EOF VLESS allow-lan: argo_domains="(" argo_labels="(" cf.090227.xyz"" d="${argo_domains[$idx]}" do echo false for idx in info ipv6: l="${argo_labels[$idx]}" local log-level: mode: opt_domains="(" opt_labels="(" pname="${node_tag}-VLESS-${l}-443" port: proxies: proxy_names="()" rule socks-port: true 优选cf.090227"" 节点组 默认Argo"">> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname")
        cat >> /opt/suoha_quick/clash.yaml <<EOF " "${!argo_domains[@]}"; "${pname}" "trojan://${uuid}@${d}:443?security="tls&sni=${argo_domain}&type=ws&host=${argo_domain}&path=%2F${urlpath_trojan}%3Fed%3D2048#${pname}" # ${argo_domain} ${d} ${uuid} (B) - /${urlpath_vless} 2048 443 Argo EOF Host: Sec-WebSocket-Protocol Trojan auto cipher: d="${argo_domains[$idx]}" do done early-data-header-name: echo for headers: idx in l="${argo_labels[$idx]}" local max-early-data: name: network: path: pname="${node_tag}-Trojan-${l}-443" port: server: servername: skip-cert-verify: tfo: tls: true type: udp: uuid: vless ws ws-opts: 节点组>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname")
        cat >> /opt/suoha_quick/clash.yaml <<EOF !="2" " "$direct_host" "$server_ip" "$server_ipv6" "$vps_mode" "${pname}" "vless://${uuid}@${direct_host}:${port_reality}?encryption="none&flow=xtls-rprx-vision&security=reality&sni=www.bing.com&fp=chrome&pbk=${reality_pub}&sid=${reality_sid}&type=tcp&headerType=none&tfo=1#${pname_rel}" # ${argo_domain} ${d} ${uuid} && (C1) (仅独立IP模式输出直连节点) - -n /${urlpath_trojan} 2048 443 EOF Host: Reality Sec-WebSocket-Protocol VLESS Vision [ ] ]; direct_host="[${server_ipv6}]" direct_yaml_host="$server_ipv6" done early-data-header-name: echo elif extra_nodes_display fi headers: if local max-early-data: name: network: password: path: pname_rel="${node_tag}-VLESS-Reality-Vision" port: server: skip-cert-verify: sni: tfo: then trojan true type: udp: ws ws-opts: 直连节点 确定直连连接地址>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname_rel")
        cat >> /opt/suoha_quick/clash.yaml <<EOF " "${pname_rel}" "${reality_sid}" "vless://${uuid}@${direct_host}:${port_rel_grpc}?encryption="none&security=reality&sni=www.bing.com&fp=chrome&pbk=${reality_pub}&sid=${reality_sid}&type=grpc&serviceName=${grpc_service}&mode=gun&tfo=1#${pname_rel_grpc}" # ${direct_yaml_host} ${port_reality} ${reality_pub} ${uuid} (C2) - EOF Reality VLESS chrome client-fingerprint: echo flow: gRPC local name: network: pname_rel_grpc="${node_tag}-VLESS-Reality-gRPC" port: public-key: reality-opts: server: servername: short-id: tcp tfo: tls: true type: udp: uuid: vless www.bing.com xtls-rprx-vision 直连节点>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname_rel_grpc")
        cat >> /opt/suoha_quick/clash.yaml <<EOF " "${pname_rel_grpc}" "${reality_sid}" "anytls://${password_all}@${direct_host}:${port_anytls}?sni="www.bing.com&insecure=1&tfo=1#${pname_any}" # ${direct_yaml_host} ${grpc_service} ${port_rel_grpc} ${reality_pub} ${uuid} (D) - AnyTLS EOF chrome client-fingerprint: echo grpc grpc-opts: grpc-service-name: local name: network: pname_any="${node_tag}-AnyTLS-Bing" port: public-key: reality-opts: server: servername: short-id: tfo: tls: true type: udp: uuid: vless www.bing.com 直连节点>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname_any")
        cat >> /opt/suoha_quick/clash.yaml <<EOF " "${password_all}" "${pname_any}" "hysteria2://${password_all}@${direct_host}:${port_hy2}?sni="www.bing.com&insecure=1#${pname_hy2}" # ${direct_yaml_host} ${port_anytls} (E) - EOF Hysteria2 anytls chrome client-fingerprint: echo local name: password: pname_hy2="${node_tag}-Hysteria2-Bing" port: server: skip-cert-verify: sni: tfo: true type: udp: www.bing.com 直连节点>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname_hy2")
        cat >> /opt/suoha_quick/clash.yaml <<EOF " "${password_all}" "${pname_hy2}" "tuic://${uuid}:${password_all}@${direct_host}:${port_tuic}?congestion_control="bbr&alpn=h3&sni=www.bing.com&udp_relay_mode=native&reduce_rtt=1&allow_insecure=1#${pname_tuic}" # ${direct_yaml_host} ${port_hy2} (F) - EOF TUIC alpn: echo h3 hysteria2 local name: password: pname_tuic="${node_tag}-TUICv5-Bing" port: server: skip-cert-verify: sni: true type: v5 www.bing.com 直连节点>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname_tuic")
        cat >> /opt/suoha_quick/clash.yaml <<EOF "$uri_naive" "${password_all}" "${pname_tuic}" # ${direct_yaml_host} ${port_tuic} ${uuid} (I) (由 - EOF NaiveProxy Sing-box alpn: bbr congestion-controller: disable-sni: echo false h3 local name: native password: pname_naive="${node_tag}-Naive-Bing" port: reduce-rtt: server: skip-cert-verify: sni: true tuic type: udp-relay-mode: uri_naive="naive+https://${naive_user}:${password_all}@${direct_host}:${port_naive}?padding=1&sni=www.bing.com&insecure=1#${pname_naive}" uuid: www.bing.com 原生提供) 直连节点>> /opt/suoha_quick/nodes.txt
        extra_nodes_display+="[NaiveProxy] ${uri_naive}\n"

        # (J) Juicity 直连节点
        if [ $juicity_ok -eq 1 ]; then
            local pname_juicity="${node_tag}-Juicity-Bing"
            local uri_juicity="juicity://${uuid}:${password_all}@${direct_host}:${port_juicity}?congestion_control=bbr&sni=www.bing.com&allow_insecure=1#${pname_juicity}"
            echo "$uri_juicity" >> /opt/suoha_quick/nodes.txt
            extra_nodes_display+="[Juicity]    ${uri_juicity}\n"
        fi

        # (K) Brook 直连节点
        if [ $brook_ok -eq 1 ]; then
            local pname_brook="${node_tag}-Brook"
            local uri_brook="brook://server?server=${direct_host}:${port_brook}&password=${password_all}&name=${pname_brook}"
            echo "$uri_brook" >> /opt/suoha_quick/nodes.txt
            extra_nodes_display+="[Brook]      ${uri_brook}\n"
        fi

        # (L) Mieru 直连节点
        if [ $mieru_ok -eq 1 ]; then
            local pname_mieru="${node_tag}-Mieru"
            proxy_names+=("$pname_mieru")
            cat >> /opt/suoha_quick/clash.yaml <<EOF "${mieru_user}" "${password_all}" "${pname_mieru}" # $pname_sudoku")" $sudoku_ok ${direct_yaml_host} ${port_mieru} (M) - -eq 1 EOF HANDSHAKE_STANDARD MULTIPLEXING_LOW Sudoku TCP [ ]; cat extra_nodes_display+="[Mieru]      server=${direct_yaml_host} | port=${port_mieru} | user=${mieru_user} | pass=${password_all} | transport=TCP\n" fi handshake-mode: if local mieru multiplexing: name: password: pname_sudoku="${node_tag}-Sudoku" port: proxy_names+="(" server: then transport: type: username: 直连节点>> /opt/suoha_quick/clash.yaml <<EOF "$OS_NAME"="=" "$server_ipv6" "$ss_user_info" "$ss_v6_uri" "${password_all}" "${pname_sudoku}" "Alpine" # ${direct_yaml_host} ${port_sudoku} '\n') (G) - -d -n -w 0) 10 30 EOF IPv6 Shadowsocks [ ]; aead-method: aes-128-gcm base64 echo else extra_nodes_display+="[Sudoku]     server=${direct_yaml_host} | port=${port_sudoku} | key=${password_all} | aead=aes-128-gcm\n" fi if key: local name: padding-max: padding-min: pname_ss6="${node_tag}-SS-IPv6" port: server: ss_base64="$(echo" ss_user_info="${ss_method}:${ss_password}" ss_v6_uri="ss://${ss_base64}@[${server_ipv6}]:${port_ss_v6}?tfo=1#${pname_ss6}" sudoku then tr type: | 原生 直连节点>> /opt/suoha_quick/nodes.txt
        proxy_names+=("$pname_ss6")
        cat >> /opt/suoha_quick/clash.yaml <<EOF !="2" "$server_ip" "$vps_mode" "${pname_ss6}" "${server_ipv6}" "${ss_password}" # $pname_snell_v4")" $snell_installed ${port_ss_v6} ${ss_method} && (H) (NAT模式仅保留 - -eq -n 1 EOF IPv6) Snell [ ] ]; cat cipher: fi if local name: password: pname_snell_v4="${node_tag}-Snell-IPv4" port: proxy_names+="(" server: snell_display_lines ss tfo: then true type: udp: 双栈节点>> /opt/suoha_quick/clash.yaml <<EOF "$surge_v4" "${pname_snell_v4}" "${snell_psk}" ${port_snell} ${server_ip} - 4 EOF echo local name: port: psk: server: snell surge_v4="${pname_snell_v4} = snell, ${server_ip}, ${port_snell}, psk=${snell_psk}, version=4, reuse=true, tfo=true" tfo: true type: udp: version:>> /opt/suoha_quick/surge.conf
            snell_display_lines+="${surge_v4}\n"
        fi

        if [ -n "$server_ipv6" ]; then
            local pname_snell_v6="${node_tag}-Snell-IPv6"
            proxy_names+=("$pname_snell_v6")
            cat >> /opt/suoha_quick/clash.yaml <<EOF "$surge_v6" "${pname_snell_v6}" "${server_ipv6}" "${snell_psk}" ${port_snell} - 4 EOF echo ip-version: ipv6 local name: port: psk: server: snell surge_v6="${pname_snell_v6} = snell, ${server_ipv6}, ${port_snell}, psk=${snell_psk}, version=4, reuse=true, tfo=true" tfo: true type: udp: version:>> /opt/suoha_quick/surge.conf
            snell_display_lines+="${surge_v6}\n"
        fi
    fi

    cat >> /opt/suoha_quick/clash.yaml <<EOF " "${proxy_names[@]}"; - EOF PROXY \"${pname}\"" do echo for in name: pname proxies: proxy-groups: select type:>> /opt/suoha_quick/clash.yaml
    done

    cat >> /opt/suoha_quick/clash.yaml <<EOF "$OS_NAME"="=" "Alpine" "正在编码 '\n' - -d /opt/suoha_quick/nodes.txt 98 Base64 EOF HTTP MATCH,PROXY [ ]; base64 if rules: show_progress then tr | 订阅并拉起本地 订阅服务..."> /opt/suoha_quick/sub.txt
    else
        base64 -w 0 /opt/suoha_quick/nodes.txt > /opt/suoha_quick/sub.txt
    fi

    local sub_host=""
    if [ -n "$server_ip" ]; then
        sub_host="$server_ip"
    elif [ -n "$server_ipv6" ]; then
        sub_host="[${server_ipv6}]"
    else
        sub_host="$argo_domain"
    fi

    local sub_token
    sub_token=$(get_or_create_sub_token)
    sync_to_static_web "/opt/suoha_quick" "$sub_token"

    local sub_port=""
    local sub_online_url=""
    local clash_online_url=""
    local sub_note=""

    if [ "$vps_mode" == "2" ]; then
        sub_port="$nat_inner_port"
        echo "$sub_port" > /etc/suoha_sub_port
        open_firewall_port "$sub_port"
        start_sub_server "/var/www/suoha_sub" "$sub_port" "0.0.0.0"
        sub_online_url="http://${sub_host}:${nat_outer_port}/${sub_token}/sub.txt"
        clash_online_url="http://${sub_host}:${nat_outer_port}/${sub_token}/clash.yaml"
        sub_note="NAT 可用订阅端口: 内部 ${nat_inner_port} -> 公网 ${nat_outer_port} | 随机安全路径: /${sub_token}"
    else
        sub_port=$(get_or_create_sub_port)
        start_sub_server "/var/www/suoha_sub" "$sub_port" "::"
        sub_online_url="http://${sub_host}:${sub_port}/${sub_token}/sub.txt"
        clash_online_url="http://${sub_host}:${sub_port}/${sub_token}/clash.yaml"
        sub_note="本机固定订阅端口: ${sub_port} | 随机安全路径: /${sub_token} (已永久保存，重新梭哈无需重新导入)"
    fi

    local cc_active
    cc_active=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "default")
    local qdisc_active
    qdisc_active=$(sysctl -n net.core.default_qdisc 2>/dev/null || echo "default")
    local tfo_active
    tfo_active=$(sysctl -n net.ipv4.tcp_fastopen 2>/dev/null || echo "0")
    local rmem_mb
    rmem_mb=$(awk '{printf "%.0f", $1/1048576}' /proc/sys/net/core/rmem_max 2>/dev/null || echo "32")

    cat > /opt/suoha_quick/v2ray.txt <<EOF "${extra_nodes_display:-NAT "${snell_display_lines:-未检测到可用公网 $(cat $(echo ${argo_domain} ${brook_status} ${juicity_status} ${mieru_status} ${port_reality} ${port_sudoku} ${sb_status} ${snell_status} ${sudoku_status} (0-RTT) (Argo (Naive (Surge (TFO) (mita) (含 (客户端需开启跳过证书验证) (已永久保存至 - -e / /${urlpath_trojan}?ed="2048" /${urlpath_vless}?ed="2048" /etc/suoha_base_port，重复运行不换端口) /opt/suoha_quick/nodes.txt) 0-RTT 0-RTT) 1080P/4K 2048 2053, 2083, 2087, 2096, 443 8443 : AnyTLS Argo Brook CF Clash EarlyData="2048" Fast HY2 Handshake Hysteria2 IP}") IP，跳过 Juicity Mieru Mihomo)] Naive Open Reality SS-IPv6)] Sing-box Snell Sudoku Sudoku)] TCP TFO="${tfo_active}" TLS TUIC Trojan VLESS Verge WS WebSocket [Snell [URI [单 [新增协议参数明细 [核心运行状态]: www.bing.com | └─ ├─ 一键全协议梭哈节点列表="=======================" 主力进程 全链路 共用参数 共用域名]: 其它 内核网络调优 双栈专属配置 双栈守护进程 固定直连端口段: 均已自动签发 守护进程 官方 已启用: 拥塞控制="${cc_active}" 模式已跳过或未检测到可用公网 生成}")="=======================" 端口: 端口与证书说明="=======================" 端口可按需替换为 缓冲上限="${rmem_mb}MB" 节点 证书 路径: 通用节点链接 队列="${qdisc_active}"> 伪装域名: www.bing.com | PublicKey: ${reality_pub} | ShortID: ${reality_sid}
  ├─ Reality Vision 端口: ${port_reality}
  └─ Reality gRPC   端口: ${port_rel_grpc} (ServiceName: ${grpc_service})

======================== 客户端订阅及导入链接 ========================
${sub_note}

1. 通用在线订阅链接 (v2rayN / NekoBox / Shadowrocket / Karing):
${sub_online_url}

2. v2rayN / NekoBox 一键导入链接:
sub://${sub_online_url}

3. Clash Verge Rev / Mihomo 一键导入配置:
clash://install-config?url=${clash_online_url}

4. Clash / Mihomo 在线 YAML 直链:
${clash_online_url}

快捷卸载命令: bash $(readlink -f "$0" 2>/dev/null || echo "$0") uninstall
=====================================================================
EOF

    show_progress 100 "全部协议部署完成！"
    sleep 0.6
    clear
    cat /opt/suoha_quick/v2ray.txt
    echo -e "\n所有配置已保存至 /opt/suoha_quick/v2ray.txt，随时执行 cat /opt/suoha_quick/v2ray.txt 查看。"
}

quicktunnel_all_in_one
