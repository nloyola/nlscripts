# shellcheck shell=sh
# Shared host table for the scripts that drive every home_config host
# (update-all-hosts, gpg-unlock-all), and for the build_* scripts' hints.
# Sourced, not run; POSIX sh.
#
# THE HOST LIST IS nix/hosts/ in home_config: one host per *.nix there. This
# file only holds what that directory cannot say - the ssh alias where it
# differs from the file name, and how to recognise the machine you are on.
#
# A VPS hostname is whatever the provider assigned, so local identities are a
# table. It mirrors hostMap in nix/hm-switch.nix - add a row to both when a
# host is added.

# hc_hosts <repo>: the nix/hosts/ names, one per line. Fails when there are none.
hc_hosts() {
    [ -d "$1/nix/hosts" ] || return 1
    _hc_found=1
    for _hc_f in "$1"/nix/hosts/*.nix; do
        [ -e "$_hc_f" ] || continue
        basename "$_hc_f" .nix
        _hc_found=0
    done
    return "$_hc_found"
}

# hc_alias <host> <off_lan 0|1>: the ssh alias for a nix/hosts/ name.
hc_alias() {
    case "$1" in
        openta) echo openta-vps ;;
        berlix) if [ "$2" -eq 1 ]; then echo berlix-ts; else echo berlix; fi ;;
        *) echo "$1" ;;
    esac
}

# hc_occasional <host>: true for a host that is usually off. When ssh cannot
# get a command run there, the scripts report it as "off" and leave the exit
# status alone; when it is up, it is handled like any other host.
#
# gudrun is a laptop, often suspended or away, so a run that cannot reach it
# is not a failure. While it is booted into Windows its address answers with
# gudrun-wsl's sshd, so `ssh gudrun` fails host key verification; that means
# "not running" too.
#
# gudrun-wsl runs only while gudrun is booted into Windows. It shares gudrun's
# address and port, so while gudrun runs Linux, `ssh gudrun-wsl` meets
# gudrun's own sshd and fails host key verification (its HostKeyAlias is
# gudrun-wsl). That failure, like a refused or timed-out connection, means
# "not running" here.
hc_occasional() {
    case "$1" in
        gudrun|gudrun-wsl) return 0 ;;
    esac
    return 1
}

# hc_local_host <user@hostname>: the nix/hosts/ name of that machine, or nothing.
hc_local_host() {
    case "$1" in
        nelson@asterix)        echo asterix ;;
        nelson@berlix)         echo berlix ;;
        nelson@gudrun)         echo gudrun ;;
        nelson@gudrun-wsl)     echo gudrun-wsl ;;
        nloyola@opentaproject) echo openta ;;
        nloyola@ms-ubuntu-1)   echo stellan-vps ;;
        nloyola@srv899874)     echo replica-vps ;;
        nloyola@srv2215601)    echo ridgeline-vps ;;
        tikitak@srv985437)     echo tikitak-vps ;;
    esac
}

# hc_host_file <user@hostname>: that machine's host file in home_config, for
# the hints the build_* scripts print when a tool is missing. `hostname -s` is
# no use there: on a VPS it names the provider's box, not a nix/hosts/ file.
hc_host_file() {
    _hc_h=$(hc_local_host "$1")
    if [ -n "$_hc_h" ]; then
        echo "nix/hosts/${_hc_h}.nix"
    else
        echo "nix/hosts/<host>.nix (no row for $1 in hc_local_host)"
    fi
}
