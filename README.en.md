# IonStack-EBG — EBG-AN00 One-Click Root Toolkit (CVE-2026-43499)

> **Honor 30 Pro (EBG-AN00) · Kirin 990 · HarmonyOS 4.2.0.121 · Linux 5.10.43 · aarch64**
> Kernel exploit (CVE-2026-43499) port + Magisk live install + Zygisk / LSPosed

**One command. Root, MAC permissive, Magisk, Zygisk and LSPosed — in about 3.5 minutes.**

---

## What it does

- **uid=0** via a kernel futex-PI exploit (no bootloader unlock, no pre-existing root)
- **Real SELinux permissive** (fake policydb redirect; `getenforce` still prints "Enforcing" by design)
- **Magisk 31.1 live install** (tmpfs — boot image and system partitions untouched)
- **Zygisk** (Zygisk Next 1.5.3) and **LSPosed** (lspd resident)
- **One-command restore after every reboot** (`repro/oneclick.sh`)

Everything runs over plain `adb shell` — no `adb root` needed.

## Tested baseline

| Item | Value |
| --- | --- |
| Device | Honor 30 Pro (**EBG-AN00**) |
| SoC | Kirin 990 5G (arm64) |
| OS | HarmonyOS **4.2.0.121** (Android API 31) |
| Kernel | **Linux 5.10.43** aarch64, `#1 SMP PREEMPT Thu Nov 27 14:40:58 CST 2025` |

> Other Kirin-990 / 5.10.43 devices (WLZ-AN00, LIO-AL00, ...) use **different offsets** and are NOT supported as-is.

## Usage

`~bash
adb devices                 # authorize USB debugging first

bash repro/oneclick.sh      # reboot -> root -> permissive -> Magisk -> Zygisk -> LSPosed

adb shell 'su -c id'                        # uid=0(root)
adb shell '/debug_ramdisk/magisk -v'        # 31.1:MAGISK:R
bash repro/root_demo.sh                     # what root can do
bash repro/root_demo2.sh                    # partitions / bind-mount / freeze app / offsets check
`~

### Success criteria

`~
su -c id                    -> uid=0(root) ... context=u:r:shell:s0
mount -t tmpfs ...          -> MOUNT_OK          (real permissive proof)
zygisksu module.prop        -> ... ✅zygote, ✅zygote_secondary ...
ps -A | grep lspd           -> lspd running
`~

## Verified on hardware

| Capability | Status | Evidence |
| --- | --- | --- |
| Kernel exploit -> uid 0 | OK | `exploit completed attempt=1 elapsed_ms≈16300` |
| SELinux permissive | OK | `hvc3: redirect live (nprim=3816 nodes=10 ALL permissive)` + tmpfs mount |
| Magisk live install | OK | `31.1:MAGISK:R`, magiskd up, manager granted |
| Zygisk | OK | `zygote / zygote_secondary / arkinit`; `libzygisk.so` in zygote maps |
| LSPosed | OK | `lspd` resident, `/data/adb/lspd`, manager installed |
| Raw partition read | OK | boot `ANDROID!`, vbmeta `AVB0`, dtbo `d00dfeed` |
| bind-mount system file | OK | custom hosts over `/system/etc/hosts`, reversible |
| Freeze/unfreeze system app | OK | `pm disable-user` 1 -> 3 -> 1 |
| Offset self-check | OK | `security_hook_heads / selinux_state / ashmem_misc` 3/3 MATCH |
| One-command restore | OK | single run, ~3.5 min |

## Limitations

1. **Everything is live**: a reboot wipes root/Magisk/Zygisk/LSPosed — re-run `repro/oneclick.sh`.
2. **One chain per boot**: after a successful root, the current boot cannot be exploited again.
3. **Permissive is in-memory**: it can disappear after a framework restart (~10 min scale), so Magisk must be installed right after rooting (the script does exactly that).
4. **Zygisk needs two steps**: Magisk >= 27 has no built-in Zygisk; Zygisk Next must be injected *before* zygote starts.
5. **Boot image cannot be patched** (locked bootloader + AVB).
6. Success rate is not 100% (~30–50% per attempt, device-state dependent); just re-run.

## How it works (short)

`~
1) KernelSnitch side channel + tracefs leaks the KASLR slide and an order-3 mm_struct page
2) exp64 child: the futex-PI chain's rb_erase side effect performs one 8-byte write
   -> ashmem_misc.fops := fake fops table
3) open /dev/ashmem -> configfs arbitrary read/write (16 MB window)
4) fk3: fork + unshare(CLONE_NEWUSER), parent rewrites the cred to uid 0
5) hvc3: fake policydb (real sidtab + copied header + permissive ebitmap) -> permissive
6) resident relay + hu client -> any process can run as root via `hu -c`
7) Magisk live install through that root
8) Zygisk Next: `zygiskd daemon` before zygote start
`~

## Layout

`~
repro/        one-click restore, demos, prebuilt binaries, Magisk payload
lion-port/    C sources, organised per target (src/targets/EBG-AN00)
docs/         porting log, pitfall log, offsets & verification, capability log, env
`~

Pre-release checks:

```bash
bash tools/preflight.sh      # syntax / big files / dead links / binary hashes / secrets
```

Build:

`~bash
cd lion-port
NDK=/path/to/android-ndk bash build_ebg.sh
# build/EBG-AN00/bin/{cve-2026-43499, cve-exp64, hu}
`~

## Credits

[IonStack-HW](https://github.com/qwe28256/IonStack-HW) ·
[LIO-AL00-Proot](https://github.com/djakh564/LIO-AL00-Proot) ·
[Hagisk](https://github.com/qwe28256/Hagisk) ·
[Magisk](https://github.com/topjohnwu/Magisk) ·
[Zygisk Next](https://github.com/Dr-TSNG/ZygiskNext) ·
[LSPosed](https://github.com/LSPosed/LSPosed)

## Disclaimer

For security research on **your own device** only. You are responsible for how you use it.
No Huawei firmware or closed-source code is redistributed here; bundled Magisk components are GPL-3.0.