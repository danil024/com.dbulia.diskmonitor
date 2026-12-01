#!/usr/bin/env python3
import argparse
import json
import os
import re
import subprocess
import time

IGNORED_FS = {
    "tmpfs", "devtmpfs", "squashfs", "overlay", "autofs", "efivarfs",
    "devpts", "sysfs", "proc", "cgroup", "cgroup2", "pstore", "bpf",
    "tracefs", "debugfs", "securityfs", "hugetlbfs", "mqueue", "configfs",
    "fusectl", "ramfs", "binfmt_misc", "fuse.gvfsd-fuse", "fuse.portal",
}

NETWORK_FS = {
    "nfs", "nfs4", "cifs", "smb3", "smbfs", "rclone", "fuse.rclone",
    "sshfs", "fuse.sshfs", "davfs", "fuse.davfs2", "glusterfs", "ceph",
    "lustre", "9p", "fuse.s3fs",
}

REMOVABLE_FS = {
    "fuse.jmtpfs", "fuse.ifuse", "fuse.mtpfs", "fuse.aft-mtp-mount",
}


def format_bytes(num_bytes: int) -> str:
    value = float(max(0, num_bytes))
    for unit in ("Б", "КБ", "МБ", "ГБ", "ТБ", "ПБ"):
        if value < 1024.0 or unit == "ПБ":
            if unit in ("Б", "КБ"):
                return f"{int(round(value))} {unit}"
            return f"{value:.1f} {unit}"
        value /= 1024.0
    return f"{int(num_bytes)} Б"


def is_network_mount(source: str, fstype: str) -> bool:
    fs_lower = fstype.lower()
    if fs_lower in NETWORK_FS:
        return True
    if source.startswith("//"):
        return True
    if ":" in source and not source.startswith("/"):
        return True
    return False


def is_removable_mount(source: str, fstype: str, mount: str) -> bool:
    if fstype.lower() in REMOVABLE_FS:
        return True
    if mount.startswith(("/run/media/", "/media/")):
        return True
    if source.startswith("/dev/"):
        try:
            dev = os.path.basename(os.path.realpath(source))
            # nvme0n1p1 -> nvme0n1, mmcblk0p1 -> mmcblk0, sdb1 -> sdb
            parent = re.sub(r"(?:p\d+|\d+)$", "", dev)
            sys_block = f"/sys/block/{parent}"
            if os.path.exists(sys_block):
                rem_file = os.path.join(sys_block, "removable")
                if os.path.exists(rem_file):
                    with open(rem_file, "r", encoding="utf-8") as f:
                        if f.read().strip() == "1":
                            return True
                if "/usb" in os.path.realpath(sys_block):
                    return True
        except Exception:
            pass
    return False


def friendly_name(mount: str, source: str, is_net: bool) -> str:
    if not is_net:
        if mount == "/":
            return "Система (/)"
        if mount == "/home":
            return "Дом (/home)"
    base = os.path.basename(mount.rstrip("/"))
    return base if base else (source or mount)


def parse_df_lines(lines: list[str], show_boot: bool, seen_mounts: set[str], force_network: bool | None = None) -> list[dict]:
    entries = []
    for line in lines[1:]:
        parts = line.split(None, 6)
        if len(parts) < 7:
            continue
        source, fstype, total_s, used_s, avail_s, cap_s, mount = parts
        fs_lower = fstype.lower()

        if fs_lower in IGNORED_FS:
            continue
        if "appimage" in fs_lower or mount.startswith("/tmp/.mount_"):
            continue
        if mount.startswith(("/snap/", "/var/lib/docker/", "/run/user/", "/run/lock/", "/run/credentials/")):
            continue
        if not show_boot and (mount == "/boot" or mount.startswith("/boot/")):
            continue
        if mount in seen_mounts:
            continue

        try:
            total = int(total_s)
            used = int(used_s)
            avail = int(avail_s)
        except ValueError:
            continue

        if total <= 0:
            continue

        if used < 0:
            avail = 0
            used = total

        seen_mounts.add(mount)
        usable = used + avail
        percent = int(round((used / usable) * 100)) if usable > 0 else int(cap_s.rstrip("%") or 0)
        percent = max(0, min(100, percent))

        is_net = force_network if force_network is not None else is_network_mount(source, fstype)
        is_rem = False if is_net else is_removable_mount(source, fstype, mount)

        entries.append({
            "name": friendly_name(mount, source, is_net),
            "source": source,
            "mount": mount,
            "fs": fstype,
            "total": total,
            "used": used,
            "free": avail,
            "totalStr": format_bytes(total),
            "usedStr": format_bytes(used),
            "freeStr": format_bytes(avail),
            "percent": percent,
            "mounted": True,
            "isNetwork": is_net,
            "isRemovable": is_rem,
        })
    return entries


def run_df(args: list[str], timeout: int) -> list[str]:
    env = os.environ.copy()
    env["LC_ALL"] = "C"
    try:
        res = subprocess.run(["df", "-B1", "-P", "-T", *args], capture_output=True, text=True, timeout=timeout, env=env)
        return res.stdout.splitlines()
    except Exception:
        return []


def run_qdbus(args: list[str], timeout: int = 2, literal: bool = False) -> str:
    try:
        cmd = ["qdbus6"]
        if literal:
            cmd.append("--literal")
        cmd.extend(["org.kde.kmtpd5", *args])
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        if res.returncode != 0:
            return ""
        return res.stdout.strip()
    except Exception:
        return ""


def collect_mtp_devices() -> list[dict]:
    entries = []
    devs_out = run_qdbus(["/modules/kmtpd", "org.kde.kmtp.Daemon.listDevices"], timeout=2, literal=True)
    devices = re.findall(r"/modules/kmtpd/[A-Za-z0-9_/]+", devs_out)
    for dev_path in devices:
        dev_name = run_qdbus([dev_path, "org.kde.kmtp.Device.friendlyName"]) or "Телефон (MTP)"
        st_out = run_qdbus([dev_path, "org.kde.kmtp.Device.listStorages"], literal=True)
        storages = re.findall(r"/modules/kmtpd/[A-Za-z0-9_/]+", st_out)

        if not storages:
            continue

        for st_path in storages:
            desc = run_qdbus([st_path, "org.kde.kmtp.Storage.description"]) or "Память"
            cap_s = run_qdbus([st_path, "org.kde.kmtp.Storage.maxCapacity"])
            free_s = run_qdbus([st_path, "org.kde.kmtp.Storage.freeSpaceInBytes"])

            try:
                total = int(cap_s) if cap_s else 0
                free = int(free_s) if free_s else 0
            except ValueError:
                total, free = 0, 0

            if total <= 0:
                continue

            display_name = f"{dev_name} • {desc}" if len(storages) > 1 or desc else dev_name

            used = max(0, total - free)
            percent = max(0, min(100, int(round((used / total) * 100))))
            entries.append({
                "name": display_name,
                "source": "mtp://",
                "mount": f"mtp:/{dev_name}/{desc}",
                "openUrl": f"mtp:/{dev_name}/{desc}",
                "fs": "MTP",
                "total": total,
                "used": used,
                "free": free,
                "totalStr": format_bytes(total),
                "usedStr": format_bytes(used),
                "freeStr": format_bytes(free),
                "percent": percent,
                "mounted": True,
                "isNetwork": False,
                "isRemovable": True,
                "isMtp": True,
            })
    return entries


CACHE_DIR = os.path.expanduser("~/.cache/com.dbulia.diskmonitor")
CACHE_FILE = os.path.join(CACHE_DIR, "network_cache.json")
RCLONE_SIZE_TTL = 600  # 10 минут


def load_cache() -> dict:
    try:
        if os.path.exists(CACHE_FILE):
            with open(CACHE_FILE, "r", encoding="utf-8") as f:
                data = json.load(f)
                return data if isinstance(data, dict) else {}
    except Exception:
        pass
    return {}


def save_cache(cache: dict) -> None:
    try:
        os.makedirs(CACHE_DIR, exist_ok=True)
        tmp = CACHE_FILE + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(cache, f, ensure_ascii=False, indent=2)
        os.replace(tmp, CACHE_FILE)
    except Exception:
        pass


def get_rclone_size(source: str, config_path: str | None) -> tuple[int, int] | str | None:
    cmd = ["rclone"]
    if config_path:
        if not os.access(config_path, os.R_OK):
            return "no_perm"
        cmd.extend(["--config", config_path])
    cmd.extend(["size", source, "--fast-list", "--json"])
    try:
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        if res.returncode == 0 and res.stdout.strip():
            data = json.loads(res.stdout)
            return int(data.get("bytes", 0)), int(data.get("count", 0))
    except Exception:
        pass
    return None


def parse_fstab_rclone_configs() -> dict[str, str]:
    configs: dict[str, str] = {}
    fstab_path = "/etc/fstab"
    if not os.path.exists(fstab_path):
        return configs
    try:
        with open(fstab_path, "r", encoding="utf-8", errors="replace") as f:
            for raw in f:
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                parts = line.split()
                if len(parts) >= 4:
                    mount, opts = parts[1], parts[3]
                    m = re.search(r"config=([^,\s]+)", opts)
                    if m:
                        configs[mount] = m.group(1)
    except Exception:
        pass
    return configs


def parse_size_bytes(raw: str) -> int | None:
    m = re.match(r"^\s*([0-9]+(?:[.,][0-9]+)?)\s*([a-zA-Zа-яА-Я]*)\s*$", raw)
    if not m:
        return None
    val = float(m.group(1).replace(",", "."))
    unit = m.group(2).upper()
    multipliers = {
        "": 1,
        "B": 1, "Б": 1,
        "K": 1024, "KB": 1024, "KIB": 1024, "К": 1024, "КБ": 1024,
        "M": 1024 ** 2, "MB": 1024 ** 2, "MIB": 1024 ** 2, "М": 1024 ** 2, "МБ": 1024 ** 2,
        "G": 1024 ** 3, "GB": 1024 ** 3, "GIB": 1024 ** 3, "Г": 1024 ** 3, "ГБ": 1024 ** 3,
        "T": 1024 ** 4, "TB": 1024 ** 4, "TIB": 1024 ** 4, "Т": 1024 ** 4, "ТБ": 1024 ** 4,
        "P": 1024 ** 5, "PB": 1024 ** 5, "PIB": 1024 ** 5, "П": 1024 ** 5, "ПБ": 1024 ** 5,
    }
    mult = multipliers.get(unit)
    if mult is None or val <= 0:
        return None
    return int(val * mult)


def parse_quotas(raw: str) -> dict[str, int]:
    quotas: dict[str, int] = {}
    if not raw:
        return quotas
    for item in raw.split(","):
        if "=" not in item:
            continue
        key, val = item.split("=", 1)
        key = key.strip()
        size_b = parse_size_bytes(val)
        if key and size_b:
            quotas[key] = size_b
    return quotas


def apply_quota(entry: dict, quotas: dict[str, int]) -> None:
    quota = quotas.get(entry["mount"]) or quotas.get(entry["source"]) or quotas.get(entry["name"])
    if not quota or quota <= 0:
        return
    used = entry.get("used", 0)
    free = max(0, quota - used)
    entry["total"] = quota
    entry["totalStr"] = format_bytes(quota)
    entry["free"] = free
    entry["freeStr"] = format_bytes(free)
    entry["percent"] = max(0, min(100, int(round((used / quota) * 100))))
    entry["noQuota"] = False


def collect_unmounted_fstab_network(seen_mounts: set[str], cache: dict) -> list[dict]:
    unmounted = []
    fstab_path = "/etc/fstab"
    if not os.path.exists(fstab_path):
        return unmounted

    try:
        with open(fstab_path, "r", encoding="utf-8", errors="replace") as f:
            for raw in f:
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                parts = line.split()
                if len(parts) < 3:
                    continue
                source, mount, fstype = parts[0], parts[1], parts[2]
                if mount in seen_mounts:
                    continue
                if is_network_mount(source, fstype):
                    cached = cache.get(mount) or cache.get(source)
                    if cached:
                        ts = cached.get("timestamp", 0)
                        last_str = time.strftime("%d.%m %H:%M", time.localtime(ts)) if ts else ""
                        unmounted.append({
                            "name": friendly_name(mount, source, True),
                            "source": source,
                            "mount": mount,
                            "fs": fstype,
                            "total": cached.get("total", 0),
                            "used": cached.get("used", 0),
                            "free": cached.get("free", 0),
                            "totalStr": cached.get("totalStr", "—"),
                            "usedStr": cached.get("usedStr", "—"),
                            "freeStr": cached.get("freeStr", "—"),
                            "percent": cached.get("percent", 0),
                            "noQuota": cached.get("noQuota", False),
                            "mounted": False,
                            "hasCache": True,
                            "lastSeenStr": last_str,
                            "isNetwork": True,
                            "isRemovable": False,
                        })
                    else:
                        unmounted.append({
                            "name": friendly_name(mount, source, True),
                            "source": source,
                            "mount": mount,
                            "fs": fstype,
                            "total": 0,
                            "used": 0,
                            "free": 0,
                            "totalStr": "—",
                            "usedStr": "—",
                            "freeStr": "—",
                            "percent": 0,
                            "noQuota": False,
                            "mounted": False,
                            "hasCache": False,
                            "lastSeenStr": "",
                            "isNetwork": True,
                            "isRemovable": False,
                        })
    except Exception:
        pass
    return unmounted


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--show-boot", action="store_true")
    parser.add_argument("--show-unmounted", action="store_true")
    parser.add_argument("--quotas", default="")
    args = parser.parse_args()

    quotas = parse_quotas(args.quotas)

    seen_mounts: set[str] = set()
    cache = load_cache()
    now = time.time()
    rclone_configs = parse_fstab_rclone_configs()

    local_lines = run_df(["-l", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay", "-x", "autofs", "-x", "efivarfs"], timeout=3)
    local_entries = parse_df_lines(local_lines, args.show_boot, seen_mounts, force_network=False)

    physical = [e for e in local_entries if not e["isRemovable"]]
    removable = [e for e in local_entries if e["isRemovable"]]
    removable.extend(collect_mtp_devices())

    net_types = []
    for fs in sorted(NETWORK_FS):
        net_types.extend(["-t", fs])
    net_lines = run_df(net_types, timeout=5)
    network = parse_df_lines(net_lines, args.show_boot, seen_mounts, force_network=True)

    # Enrich S3/rclone mounts with real bucket size & update last-connection cache
    for entry in network:
        mount = entry["mount"]
        source = entry["source"]
        is_fake_total = entry["total"] >= 500 * (1024 ** 4)  # >= 500 TiB (rclone S3 dummy 1 PiB)
        if entry["fs"] in ("rclone", "fuse.rclone") and (entry["used"] == 0 or is_fake_total):
            if is_fake_total:
                entry["total"] = 0
                entry["totalStr"] = "—"
                entry["free"] = 0
                entry["freeStr"] = "—"
                entry["percent"] = 0
                entry["noQuota"] = True
            prev = cache.get(mount) or cache.get(source) or {}
            prev_rclone_ts = prev.get("rcloneSizeTs", 0)
            if now - prev_rclone_ts > RCLONE_SIZE_TTL:
                cfg = rclone_configs.get(mount)
                user_cfg = os.path.expanduser("~/.config/rclone/rclone.conf")
                if not cfg or not os.access(cfg, os.R_OK):
                    cfg = user_cfg
                sz = get_rclone_size(source, cfg)
                if sz == "no_perm":
                    if is_fake_total:
                        entry["freeStr"] = "нет прав на rclone.conf"
                elif sz is not None:
                    used_bytes, obj_count = sz
                    entry["used"] = used_bytes
                    entry["usedStr"] = format_bytes(used_bytes)
                    entry["rcloneSizeTs"] = now
                    entry["objCount"] = obj_count
                    if is_fake_total:
                        entry["freeStr"] = f"{obj_count} файл."
            elif "used" in prev and prev.get("rcloneSizeTs", 0) > 0:
                entry["used"] = prev["used"]
                entry["usedStr"] = prev["usedStr"]
                entry["rcloneSizeTs"] = prev["rcloneSizeTs"]
                if is_fake_total:
                    entry["freeStr"] = prev.get("freeStr", "—")

        apply_quota(entry, quotas)

        cache[mount] = {
            "total": entry["total"],
            "used": entry["used"],
            "free": entry["free"],
            "totalStr": entry["totalStr"],
            "usedStr": entry["usedStr"],
            "freeStr": entry["freeStr"],
            "percent": entry["percent"],
            "noQuota": entry.get("noQuota", False),
            "rcloneSizeTs": entry.get("rcloneSizeTs", (cache.get(mount) or {}).get("rcloneSizeTs", 0)),
            "timestamp": now,
        }

    if network:
        save_cache(cache)

    if args.show_unmounted:
        unmounted_net = collect_unmounted_fstab_network(seen_mounts, cache)
        for entry in unmounted_net:
            if entry.get("hasCache"):
                apply_quota(entry, quotas)
        network.extend(unmounted_net)

    print(json.dumps({"physical": physical, "removable": removable, "network": network}, ensure_ascii=False))


if __name__ == "__main__":
    main()
