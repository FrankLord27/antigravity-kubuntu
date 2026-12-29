"""Lista los discos montados y los sensores de temperatura del equipo para el HUD.

Imprime JSON {"disks": ["uuid|NOMBRE"], "temps": ["sensor|NOMBRE"]}. Los sensores usan los
identificadores de ksystemstats; un disco lleva el mismo nombre en las dos listas.
"""
import json
import os
import re
import subprocess

MIN_SIZE = 50 * 1024**3   # deja fuera /boot, EFI y particiones de recuperación
FILESYSTEMS = {"ext4", "btrfs", "xfs", "ntfs", "ntfs3", "exfat", "f2fs"}


def label(mount):
    name = {"/": "SISTEMA", "/home": "HOME"}.get(mount) or os.path.basename(mount)
    return re.sub(r"[^\w .-]", "", name).upper()[:11]


def partitions(node):
    if node.get("uuid") and node.get("fstype") in FILESYSTEMS and node["size"] >= MIN_SIZE:
        mounts = [m for m in node.get("mountpoints") or [] if m and m.startswith("/")]
        if mounts:
            yield node["uuid"], min(mounts, key=len)
    for child in node.get("children", []):
        yield from partitions(child)


def temp_sensor(disk):
    device = os.path.realpath(f"/sys/block/{disk}/device")
    pci = re.findall(r"[0-9a-f]{4}:([0-9a-f]{2}):([0-9a-f]{2})\.([0-7])", device)
    if disk.startswith("nvme") and pci:
        bus, slot, func = (int(x, 16) for x in pci[-1])
        return f"lmsensors/nvme-pci-{bus << 8 | slot << 3 | func:04x}/temp1"
    scsi = re.search(r"/(\d+):(\d+):(\d+):(\d+)$", device)
    if scsi and "/ata" in device:   # módulo drivetemp del kernel
        host, channel, target, lun = map(int, scsi.groups())
        return f"lmsensors/drivetemp-scsi-{host}-{channel << 8 | target << 4 | lun:x}/temp1"
    return None


def main():
    out = subprocess.run(["lsblk", "-J", "-b", "-o", "NAME,TYPE,SIZE,FSTYPE,UUID,MOUNTPOINTS"],
                         check=True, capture_output=True, text=True).stdout
    disks, temps = [], ["cpu/all/averageTemperature|CPU", "gpu/gpu0/temperature|GPU"]
    for disk in json.loads(out)["blockdevices"]:
        if disk["type"] != "disk":
            continue
        parts = sorted(((label(m), u) for u, m in partitions(disk)), key=lambda p: p[0] != "SISTEMA")
        disks += [f"{uuid}|{name}" for name, uuid in parts]
        sensor = temp_sensor(disk["name"])
        if parts and sensor:
            temps.append(f"{sensor}|{parts[0][0]}")
    disks.sort(key=lambda d: not d.endswith("|SISTEMA"))
    print(json.dumps({"disks": disks, "temps": temps}, ensure_ascii=False))


main()
