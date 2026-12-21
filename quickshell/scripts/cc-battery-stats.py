#!/usr/bin/env python3
# Số liệu thật cho menu pin (Battery) trong Control Center:
# CPU% (/proc/stat), RAM% (/proc/meminfo), GPU% (amdgpu/nvidia sysfs hoặc
# btop trong pty — btop có cap_perfmon nên đọc được i915 PMU), pin (sysfs).
import os
import re
import glob
import time
import pty
import fcntl
import termios
import struct
import select
import subprocess
import signal


def cpu_pct():
    def read():
        with open("/proc/stat") as f:
            p = f.readline().split()
        vals = list(map(int, p[1:]))
        idle = vals[3] + (vals[4] if len(vals) > 4 else 0)
        return sum(vals), idle

    cur = read()
    state = "/dev/shm/qs-cc-cpu-%d" % os.getuid()
    prev = None
    try:
        with open(state) as f:
            parts = f.read().split()
            prev = (float(parts[0]), float(parts[1]))
    except Exception:
        prev = None

    if not prev or cur[0] <= prev[0]:
        time.sleep(0.25)
        cur2 = read()
        dt = cur2[0] - cur[0]
        di = cur2[1] - cur[1]
        val = int(round(100 * (dt - di) / dt)) if dt > 0 else 0
        try:
            with open(state, "w") as f:
                f.write("%d %d" % cur2)
        except Exception:
            pass
    else:
        dt = cur[0] - prev[0]
        di = cur[1] - prev[1]
        val = int(round(100 * (dt - di) / dt)) if dt > 0 else 0
        try:
            with open(state, "w") as f:
                f.write("%d %d" % cur)
        except Exception:
            pass
    return max(0, min(100, val))


def mem_info():
    try:
        d = {}
        with open("/proc/meminfo") as f:
            for line in f:
                k, v = line.split(":", 1)
                d[k] = int(v.split()[0])
        total = d.get("MemTotal", 0)
        avail = d.get("MemAvailable", d.get("MemFree", 0))
        used = max(0, total - avail)
        pct = int(round(100 * used / total)) if total else 0
        return pct, round(used / 1048576.0, 1), round(total / 1048576.0, 1)
    except Exception:
        return 0, 0.0, 0.0


def gpu_vendor_pct():
    for f in glob.glob("/sys/class/drm/card[0-9]*/device/gpu_busy_percent"):
        try:
            v = int(open(f).read().strip())
            return max(0, min(100, v))
        except Exception:
            pass
    if os.path.exists("/usr/bin/nvidia-smi"):
        try:
            out = subprocess.run(
                ["nvidia-smi", "--query-gpu=utilization.gpu",
                 "--format=csv,noheader,nounits"],
                capture_output=True, text=True, timeout=2).stdout
            m = re.search(r"\d+", out)
            if m:
                return max(0, min(100, int(m.group())))
        except Exception:
            pass
    return None


def gpu_btop_pct():
    btop = None
    for p in ("/usr/bin/btop", "/usr/local/bin/btop"):
        if os.path.exists(p):
            btop = p
            break
    if not btop:
        return -1
    master = slave = None
    proc = None
    try:
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ,
                    struct.pack("HHHH", 40, 140, 0, 0))
        env = dict(os.environ, TERM="xterm-256color")
        proc = subprocess.Popen(
            [btop, "--force-utf", "-u", "500"],
            stdin=slave, stdout=slave, stderr=slave, env=env,
            preexec_fn=os.setsid, close_fds=True)
        os.close(slave)
        slave = None
        buf = b""
        t0 = time.time()
        val = -1
        while time.time() - t0 < 2.4:
            r, _, _ = select.select([master], [], [], 0.05)
            if r:
                try:
                    data = os.read(master, 65536)
                except OSError:
                    break
                if not data:
                    break
                buf += data
                clean = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "",
                               buf.decode("utf-8", "replace"))
                ms = re.findall(r"GPU[^\n]{0,160}?(\d+)%", clean)
                if ms and time.time() - t0 >= 1.0:
                    val = max(0, min(100, int(ms[-1])))
                    break
            if proc.poll() is not None:
                break
        return val
    except Exception:
        return -1
    finally:
        try:
            if proc is not None and proc.poll() is None:
                os.killpg(os.getpgid(proc.pid), signal.SIGKILL)
                proc.wait(timeout=0.3)
        except Exception:
            pass
        try:
            if slave is not None:
                os.close(slave)
            if master is not None:
                os.close(master)
        except Exception:
            pass


def battery():
    out = {"bat": -1, "status": "", "health": -1,
           "cycles": -1, "watts": -1.0}
    dirs = [d for d in glob.glob("/sys/class/power_supply/BAT*")
            if os.path.isdir(d)]
    if not dirs:
        return out
    b = sorted(dirs)[0]

    def rd(n):
        try:
            return open(os.path.join(b, n)).read().strip()
        except Exception:
            return ""

    try:
        out["bat"] = int(rd("capacity"))
    except Exception:
        pass
    out["status"] = rd("status")
    try:
        full = float(rd("charge_full"))
        design = float(rd("charge_full_design"))
        if design > 0:
            out["health"] = int(round(100 * full / design))
    except Exception:
        pass
    try:
        c = int(rd("cycle_count"))
        if c >= 0:
            out["cycles"] = c
    except Exception:
        pass
    try:
        v = abs(float(rd("voltage_now")))
        i = abs(float(rd("current_now")))
        if v > 0 and i > 0:
            out["watts"] = round(v * i / 1e12, 1)
    except Exception:
        pass
    return out


def main():
    cpu = cpu_pct()
    ram, mu, mt = mem_info()
    gpu = gpu_vendor_pct()
    if gpu is None:
        gpu = gpu_btop_pct()
    b = battery()
    print("cpu=%d;ram=%d;gpu=%d;memused=%.1f;memtotal=%.1f;cores=%d;"
          "bat=%d;status=%s;health=%d;cycles=%d;watts=%.1f" % (
              cpu, ram, gpu, mu, mt, os.cpu_count() or 0, b["bat"],
              b["status"], b["health"], b["cycles"], b["watts"]))


if __name__ == "__main__":
    main()
