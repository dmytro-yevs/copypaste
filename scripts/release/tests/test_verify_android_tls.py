from pathlib import Path
import runpy
import unittest

ROOT = Path(__file__).resolve().parents[3]
USES_ELF_TLS = runpy.run_path(str(ROOT / "scripts/release/verify-android-tls.py"))["uses_elf_tls"]

# llvm-readelf lines of the bridge libraries shipped in 0.1.8.
CLEAN = """  LOAD           0x000000 0x0000000000000000 0x0000000000000000 0x1a2b3c 0x1a2b3c R   0x4000
0000000002024d48  0000000000000403 R_AARCH64_RELATIVE                1ecc2a0
"""
SEGMENT = "  TLS            0x1ecb290 0x0000000001ecc290 0x0000000001ecc290 0x000000 0x000020 R   0x8\n"
RELOCATIONS = (
    "0000000002024d50  0000000000000407 R_AARCH64_TLSDESC                 0\n",
    "016aabcc  00000011 R_ARM_TLS_DTPMOD32                \n",
    "0000000002423518  0000000000000010 R_X86_64_DTPMOD64                 0\n",
)


class AndroidElfTlsTest(unittest.TestCase):
    def test_a_tls_segment_or_relocation_of_any_abi_is_found(self):
        self.assertFalse(USES_ELF_TLS(CLEAN))
        for line in (SEGMENT, *RELOCATIONS):
            with self.subTest(line=line):
                self.assertTrue(USES_ELF_TLS(CLEAN + line))


if __name__ == "__main__":
    unittest.main()
