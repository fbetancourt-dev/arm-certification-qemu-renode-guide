# ARM Certification Testing on QEMU & Renode (PSA Arch Tests Guide)

A practical guide and automation harness for validating **QEMU** and **Renode** microcontroller/SoC support against the official **ARM PSA Certified Architecture Tests** ([`ARM-software/psa-arch-tests`](https://github.com/ARM-software/psa-arch-tests)).

---

## 1. Official ARM Certification Suites Overview

The official ARM PSA Architecture Tests repository provides hardware/firmware compliance suites:

| Suite | Target Focus | Required Silicon / Emulator Support |
| :--- | :--- | :--- |
| **`dev_apis/crypto`** | PSA Crypto API (AES, SHA, ECDSA, RSA, AEAD, RNG) backed by MbedTLS | Core CPU, SysTick/Timer, UART (logs), **TRNG** (entropy source) |
| **`dev_apis/internal_trusted_storage`** | PSA ITS (encrypted/isolated internal flash storage) | Flash controller (EEFC / FTFE / NVMC) + persistent sector erase/write |
| **`dev_apis/protected_storage`** | PSA PS (external/protected storage) | Flash / QSPI / SPI memory controller |
| **`dev_apis/initial_attestation`** | PSA Attestation tokens & ECDSA signing | TRNG + Crypto + monotonic/boot state |
| **`tbsa-v8m`** | Trusted Base System Architecture (Armv8-M) | TrustZone (`SAU`/`IDAU`), Secure/Non-Secure MPU, NVIC, Watchdog |
| **`secure-debug`** | Authenticated Debug Access Control (ADAC) | Debug/Crypto mailbox & lifecycle state |

---

## 2. Building Official `psa-arch-tests` for Your Target

Example: building the **PSA Crypto** suite for a Cortex-M target (such as **Microchip ATSAME70Q21B** with MbedTLS):

```bash
git clone https://github.com/ARM-software/psa-arch-tests.git
cd psa-arch-tests/api-tests

cmake -S . -B build_psa \
  -DTARGET=tgt_dev_apis_stdc_linux \   # or your bare-metal target (e.g., tgt_same70_mbedtls)
  -DSUITE=CRYPTO \
  -DPSA_CRYPTO_IMPLEMENTATION=MBEDTLS \
  -DCMAKE_TOOLCHAIN_FILE=tools/cmake/compiler/arm-none-eabi-gcc.cmake

cmake --build build_psa -j"$(nproc)"
```

Output ELF: `build_psa/psa-arch-tests-crypto.elf`.

---

## 3. Running & Verifying Support on QEMU

QEMU validates CPU instruction accuracy, NVIC interrupts, timers, UART output, and hardware entropy/crypto peripherals in a fast headless run.

### 3.1 Headless Execution
```bash
# Example: Cortex-M7 (SAM E70 Xplained) or Cortex-M33 (MPS2-AN505)
qemu-system-arm \
  -M sam-e70-xplained \
  -nographic \
  -serial mon:stdio \
  -kernel psa-arch-tests-crypto.elf
```

### 3.2 Automated Pass/Fail Check
Use [scripts/run_psa_qemu.sh](scripts/run_psa_qemu.sh) to run with a timeout and assert the official PSA summary banner:
```bash
./scripts/run_psa_qemu.sh sam-e70-xplained path/to/psa-arch-tests-crypto.elf
```
Expected PSA output footer:
```text
************ Crypto Suite Report ************
TOTAL TESTS     : 63
TOTAL PASSED    : 63
TOTAL SIM ERROR : 0
TOTAL FAILED    : 0
TOTAL SKIPPED   : 0
******************************************
```

---

## 4. Running & Verifying Support on Renode

Renode excels at **multi-peripheral C# modeling** (`.repl` platform descriptions) and **CI/CD regression testing** via Robot Framework (`renode-test`).

### 4.1 Interactive / Scripted Run (`.resc`)
See [scripts/psa_renode.resc](scripts/psa_renode.resc):
```text
using sysbus
mach create "psa-cert"
machine LoadPlatformDescription @atsame70q21b.repl
showAnalyzer sysbus.uart0
sysbus LoadELF @psa-arch-tests-crypto.elf
start
```
Run headless:
```bash
renode --disable-xwt -e "include @scripts/psa_renode.resc"
```

### 4.2 Automated CI Certification Gate (`renode-test`)
Use [scripts/psa_cert_test.robot](scripts/psa_cert_test.robot) to fail CI automatically if any PSA test fails or hangs:
```bash
renode-test scripts/psa_cert_test.robot
```

---

## 5. Emulator Qualification Checklist (Before Claiming Support)

When qualifying a QEMU or Renode MCU model against ARM certification tests:
1. **Entropy is real/seeded (not constant `0x00`):** `psa-arch-tests` Crypto tests will fail or hang if TRNG returns fixed values.
2. **Real Flash Erase/Program semantics:** ITS/PS suites test power-fail/overwrite behavior; RAM-only stubs will fail compliance.
3. **Accurate SysTick & NVIC priorities:** Timeout and IRQ preemption tests require cycle/tick progression.
4. **Negative Controls:** Confirm that intentionally breaking a peripheral register causes the corresponding PSA test to report `FAILED` (proving the test is actually exercising the hardware model).
