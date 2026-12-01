# Tavor Strap Configuration [16:0]

Source: `NPCM9mnx_AS_Rev.0.78_A1`, section 1.5 / Table 3,
pages 53-54, and section 6.4.1 / Table 57, pages 629-630.
Confirm applicability to the specific silicon revision and Veloce build.

## Complete strap layout

| Bits | Meaning | Defined choices |
|---|---|---|
| [16:12] | JS1/JS2 JTAG mapping | See JTAG table below |
| [11:8] | Boot mode | See boot table below |
| [7] | MCU ROM debug serial selection | 0: BSP on Serial Interface 2, using UART1. The source table does not explicitly define 1. |
| [6] | Reserved | No functional choices specified |
| [5] | Clock selection, also marked reserved | 0: select the internal oscillator for the on-chip 25 MHz clock after reset. Does not replace static clock selection. The source table does not explicitly define 1. |
| [4:1] | Reserved | No functional choices specified |
| [0] | SPI3 voltage, also marked reserved | 0: SPI3 at 1.8 V. The source table does not explicitly define 1. |

Reserved bits are not freely selectable options. Preserve the approved values
for the build. Do not infer the meaning of unspecified settings.

## Boot mode: [11:8]

| Value | Configuration |
|---|---|
| 0x0 | USB, MCI breakpoint |
| 0x1 | USB, continue |
| 0x3 | Normal LCC, jump to flash |
| 0x4 | LCC bypass, normal MCU ROM execution |
| 0x5 | LCC bypass, jump to flash |
| 0xA | I3C, MCI breakpoint |
| 0xB | I3C, continue |
| 0xC | LAN, MCI breakpoint |
| 0xD | LAN, continue |
| 0xE | SPI, MCI breakpoint |
| 0xF | SPI, continue |

Boot values 0x2, 0x6, 0x7, 0x8, and 0x9 are reserved.
MCI breakpoint refers to `MCI_BOOT_SEQ_BRKPOINT`.

## JTAG mapping: [16:12]

The specification names the interfaces JS1 and JS2. Mapping these names to a
tool's port numbers 0 and 1 has not been verified.

| Value | JS1 | JS2 |
|---|---|---|
| 0x00 | Full daisy chain | Unused |
| 0x01 | LCC | M7 |
| 0x02 | LCC | A35 |
| 0x03 | LCC | MCU |
| 0x04 | LCC | Caliptra Core |
| 0x05 | A35 | M7 |
| 0x06 | Partial daisy chain | A35 (see note below) |
| 0x08 | MCU | Caliptra Core |
| 0x09 | MCU | M7 |
| 0x0A | MCU | A35 |
| 0x0E | Full-star_NDI | Unused |
| 0x0F | Full star | Unused |
| 0x11 | Caliptra Core | M7 |
| 0x12 | Caliptra Core | A35 |
| 0x1A | Star excluding LCC | LCC |
| 0x1B | Star excluding MCU | MCU |
| 0x1C | Star excluding Caliptra Core | Caliptra Core |
| 0x1D | Star excluding M7 | M7 |
| 0x1E | Star excluding A35 | A35 |
| Other values | No TAP selected | No TAP selected |

- Full daisy chain: A35 -> M7 -> Caliptra Core -> MCU -> LCC.
- CLTAP/star configurations are explicitly not implemented in Tavor-Z1.
  Check support in the specific Veloce build.
- Routing a TAP does not override debug-access security policy.
- For 0x06, the indexed PDF row has ambiguous column extraction.
  JS2 -> A35 is corroborated by the repository mapping in
  `BMC\Common\host\ce_veloce.h:130`.
- Table 3 places JTAG selection at [16:12], matching the repository.
  Section 6.4.1 prose inconsistently refers to STRAP0-4.

## Building a complete strap value

```text
STRAPS = (JTAG << 12)
       | (BOOT << 8)
       | (BSP << 7)
       | (RESERVED6 << 6)
       | (CLOCK << 5)
       | (RESERVED_4_1 << 1)
       | SPI3_VOLTAGE
```

Each input is the unshifted field value.

To replace only the boot field while preserving every other bit:

```text
NEW_STRAPS = (OLD_STRAPS & ~0xF00) | (BOOT << 8)
```

## Example complete values

These examples assume the approved low byte [7:0] is 0x00. They are derived
combinations, not universal board defaults.

| Complete value | JTAG mapping | Boot mode |
|---|---|---|
| 0x08F00 | JS1 MCU / JS2 Caliptra Core | SPI continue |
| 0x08B00 | JS1 MCU / JS2 Caliptra Core | I3C continue |
| 0x03B00 | JS1 LCC / JS2 MCU | I3C continue |
| 0x03A00 | JS1 LCC / JS2 MCU | I3C breakpoint |

There are 131,072 numerical 17-bit combinations, but many are reserved or
unsupported; they are not all valid configurations.

## Indexed evidence

- Table 3, pages 53-54: chunk `21fffd8f0d5fa93d20db8118a7d22b27`.
- Table 57, pages 629-630: chunk `a7ee9bb43bcfc5131b866515b17b819b`.
