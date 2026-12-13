import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from windows_runtime import EXPECTED, verify


class WindowsRuntimeTests(unittest.TestCase):
    def fixture(self, root):
        directory = root / "runtime"
        directory.mkdir()
        license_path = root / "licenses/MICROSOFT-D3D12-LICENSE.txt"
        license_path.parent.mkdir()
        license_path.write_bytes(b"non-production test notice")
        metadata = {"architecture": "x86_64", "license_file": license_path.name,
                    "license_sha256": hashlib.sha256(license_path.read_bytes()).hexdigest(), "files": {}}
        for name in EXPECTED:
            data = b"MZ non-executable test bytes " + name.encode()
            (directory / name).write_bytes(data)
            metadata["files"][name] = {"sha256": hashlib.sha256(data).hexdigest()}
        manifest = root / "runtime.json"
        manifest.write_text(json.dumps(metadata))
        return directory, manifest

    def test_exact_runtime_and_license(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory, manifest = self.fixture(Path(temporary))
            license_path, result = verify(directory, manifest)
            self.assertEqual(result, manifest)
            self.assertEqual(license_path.name, "MICROSOFT-D3D12-LICENSE.txt")

    def test_missing_extra_corrupt_and_symlink_dependencies(self):
        for alteration in ["missing", "extra", "corrupt", "symlink", "license"]:
            with self.subTest(alteration=alteration), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                directory, manifest = self.fixture(root)
                target = directory / "D3D12Core.x86_64.dll"
                if alteration == "missing": target.unlink()
                elif alteration == "extra": (directory / "unlisted.dll").write_bytes(b"fixture")
                elif alteration == "corrupt": target.write_bytes(b"changed")
                elif alteration == "license": (root / "licenses/MICROSOFT-D3D12-LICENSE.txt").write_bytes(b"changed")
                else:
                    source = root / "linked.dll"
                    target.rename(source)
                    target.symlink_to(source)
                with self.assertRaises(ValueError): verify(directory, manifest)


if __name__ == "__main__":
    unittest.main()
