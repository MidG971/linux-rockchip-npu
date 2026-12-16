# r588: Armbian's own edge 7.3.9 on the TaishanPi 1M

armbian/build#11860 was merged on 14 December. Armbian's main repository
now has linux-image and linux-dtb edge-rockchip64 26.11.9, kernel 7.3.9
(env.txt has the hashes). This round moves the 1M from kernel-preview-1
(r586) to those packages and reruns r586's checks with 7.3.9's own
rocket.ko (762a43e2...).

Install: kernel-preview-1's packages are 27.02.0-trunk, above 26.11.9, so
`apt upgrade` keeps them. The move is `apt install --allow-downgrades
linux-image-edge-rockchip64=26.11.9 linux-dtb-edge-rockchip64=26.11.9`.
armbianEnv.txt was not changed (overlays= already had npu). The 26.11.9 dtb
package has lckfb-tspi-1m-npu.dtbo, and U-Boot applied it.

On this board the install left /boot/uInitrd pointing at the removed 7.3.8
file. No uInitrd was made for 7.3.9 because this unofficial image's bsp-cli
(the grub variant) ships no /etc/initramfs/post-update.d hook. It was made
by hand with mkimage before the reboot. This is a problem with this image,
not with the kernel packages.

| test | kernel-preview-1 (r586) | Armbian 7.3.9 |
|---|---|---|
| vendor rk3566 1x1 conv | PASS | PASS |
| the same, --repeat 200 | 200/200 | 200/200 |
| runtime PM, domain off before each job | 20/20, off 20/20 | 20/20, off 20/20 |
| MobileNetV1 int8 via Teflon, 50 runs | top-5 = CPU, max diff 2, 6.5 ms | top-5 = CPU, max diff 2, 6.4 ms |
| charsiu_classify V1 --npu-anyway --compare | 653 = CPU, 999/1001 equal, max diff 2 | 653 = CPU, 999/1001 equal, max diff 2 |

devfreq offers 200-700 MHz, as with kernel-preview-1. dmesg has no
timeout, fault or WARN.

Not a kernel result: this session the 1M's Ethernet link dropped for 3-4 s
four times in 15 minutes, on 7.3.8 and on 7.3.9. After each drop the link
came back at 1 Gbps but no frames arrived (ARP to the gateway failed, DHCP
was not renewed) until `ip link set eth0 down/up`. The board had been
touched during that time, so the drops may be the cable. The receive path
not recovering is the part to watch.
