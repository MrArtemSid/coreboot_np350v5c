# Samsung NP350V5C — coreboot 26.09

Standalone board sources for the Compal LA-8861P (HM76, 4 + 2 MiB SPI).
The [`np350v5c/`](np350v5c/) directory matches the [integrated port at `e73cfe088f`](https://github.com/MrArtemSid/coreboot/tree/e73cfe088fe6d6dca8192f093a462bd81fc1c1d8/src/mainboard/samsung/np350v5c) byte for byte.
See the [board notes](Documentation/mainboard/samsung/np350v5c.md) for graphics, flash layout and hardware test coverage.

## Experimental Galaxy Book compatibility

The regular configuration seeds leave both features **off**. To test, add
`CONFIG_NP350V5C_EC_PROFILE=y` to the selected `.config` before `make olddefconfig`.
The separate `CONFIG_NP350V5C_BATTERY_LIMIT=y` option enables the 80/100% charge
setting. Leave it off for the first boot. See the [board notes](Documentation/mainboard/samsung/np350v5c.md#experimental-linux-profiles-and-battery-limit)
for limitations. Only the guest driver and simulated EC have been tested.
The optional [Fn+F11 helper](hotkey/README.md) is not installed by building coreboot.

## Build

Both configurations enable the LPC TPM 1.2 driver by default. The chip is optional on the LA-8861P. Hardware detection has not been verified on a populated board.

From the root of this checkout, install the board in a **fresh** coreboot tree at the revision used as the port's base:

```sh
git clone https://github.com/coreboot/coreboot.git ../coreboot-np350-build
git -C ../coreboot-np350-build checkout --detach 79c09b80f3aafc9afc53ebda55c10bd5f0a49c03
cp -R np350v5c ../coreboot-np350-build/src/mainboard/samsung/
cp configs/np350v5c-*.config ../coreboot-np350-build/configs/
cd ../coreboot-np350-build
git submodule update --init --checkout 3rdparty/blobs 3rdparty/intel-microcode 3rdparty/libgfxinit 3rdparty/libhwbase 3rdparty/vboot
make crossgcc-i386 BUILD_LANGUAGES=c,ada CPUS=$(nproc)
mkdir -p inputs
```

Alternatively, use the [complete coreboot tree](https://github.com/MrArtemSid/coreboot/tree/e73cfe088fe6d6dca8192f093a462bd81fc1c1d8) and skip copying `np350v5c/`. The `configs/` files here are coreboot configuration seeds, not flash images.

Place the following files in `inputs/` under the coreboot root:

- `ifd.bin` and `me.bin` from your own matching board backup;
- `vbt.bin` for the Intel display wiring;
- `1002_682f.rom` and `1002_6840.rom` for the HD 7730M and HD 7670M respectively.

Choose one configuration in the coreboot tree:

```sh
# UEFI x64 with SMMSTORE
cp configs/np350v5c-edk2.config .config
# For legacy BIOS, use this instead:
# cp configs/np350v5c-seabios.config .config
make olddefconfig
make -j$(nproc)
```

Intel graphics must remain primary. Both seeds leave experimental ATPX for Sandy Bridge and the HD 7670M disabled. Only the HD 4000 + HD 7730M configuration has been tested on hardware.

The `logs/` directory and `autoport.txt` are historical reference material. The old port and its binaries remain on [`master`](https://github.com/MrArtemSid/coreboot_np350v5c/tree/master). Do not assume those binaries match the current build inputs. Keep verified backups of both SPI chips and an independent recovery method. The two payloads use different flash layouts; neither fits on the 2 MiB chip alone.