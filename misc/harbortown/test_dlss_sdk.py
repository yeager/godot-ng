import hashlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location("dlss_sdk", Path(__file__).with_name("dlss_sdk.py"))
sdk = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(sdk)


class SDKTests(unittest.TestCase):
    def fixture(self, root):
        source = root / "sdk"
        runtime = "lib/Linux_x86_64/rel/libnvidia-ngx-dlss.so.1.2.3"
        files = {"LICENSE.txt": b"license fixture", "include/probe.h": b"header fixture",
                 "lib/Linux_x86_64/libnvsdk_ngx.a": b"static stub fixture",
                 runtime: b"runtime fixture - not executable"}
        manifest = {"repository": "NVIDIA/DLSS", "revision": "a" * 40,
                    "runtime": {"linuxbsd": runtime},
                    "sha256": {name: hashlib.sha256(data).hexdigest() for name, data in files.items()}}
        for name, data in files.items():
            target = source / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
        metadata = root / "manifest.json"
        metadata.write_text(json.dumps(manifest))
        return source, metadata, runtime

    def test_stage_includes_only_release_runtime_notices_and_provenance(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source, metadata, runtime = self.fixture(root)
            output = root / "output"
            with patch.object(sdk, "MANIFEST", metadata):
                sdk.stage_runtime(source, output, "linuxbsd")
                sdk.verify_staged_runtime(output, "linuxbsd")
                self.assertEqual(len(list(output.iterdir())), 3)
                (output / Path(runtime).name).write_bytes(b"corrupt")
                with self.assertRaisesRegex(ValueError, "checksum"):
                    sdk.verify_staged_runtime(output, "linuxbsd")

    def test_staged_notices_and_provenance_are_required(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source, metadata, _ = self.fixture(root)
            output = root / "output"
            with patch.object(sdk, "MANIFEST", metadata):
                sdk.stage_runtime(source, output, "linuxbsd")
                (output / "NVIDIA-DLSS-PROVENANCE.json").write_text("{}")
                with self.assertRaisesRegex(ValueError, "provenance"):
                    sdk.verify_staged_runtime(output, "linuxbsd")
                (output / "NVIDIA-DLSS-LICENSE.txt").unlink()
                with self.assertRaisesRegex(ValueError, "contents"):
                    sdk.verify_staged_runtime(output, "linuxbsd")

    def test_corrupt_fetch_does_not_replace_existing_file(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source, metadata, _ = self.fixture(root)
            target = source / "LICENSE.txt"
            target.write_bytes(b"existing file")
            before = {path.relative_to(source) for path in source.rglob("*") if path.is_file()}
            with patch.object(sdk, "MANIFEST", metadata), patch.object(sdk.urllib.request, "urlopen", return_value=io.BytesIO(b"invalid download")):
                with self.assertRaisesRegex(ValueError, "checksum"):
                    sdk.fetch_sdk(source, "linuxbsd")
            self.assertEqual(target.read_bytes(), b"existing file")
            self.assertEqual(before, {path.relative_to(source) for path in source.rglob("*") if path.is_file()})

    def test_unchanged_pinned_sdk_uses_cache(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source, metadata, _ = self.fixture(root)
            with patch.object(sdk, "MANIFEST", metadata), patch.object(sdk.urllib.request, "urlopen") as network:
                sdk.fetch_sdk(source, "linuxbsd")
                network.assert_not_called()

    def test_ray_reconstruction_is_opt_in_and_verified(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source, metadata, runtime = self.fixture(root)
            output = root / "output"
            rr = runtime.replace("dlss.", "dlssd.")
            payload = b"ray reconstruction fixture"
            manifest = json.loads(metadata.read_text())
            manifest["ray_reconstruction"] = {"linuxbsd": rr}
            manifest["sha256"][rr] = hashlib.sha256(payload).hexdigest()
            metadata.write_text(json.dumps(manifest))
            with patch.object(sdk, "MANIFEST", metadata), patch.object(
                    sdk.urllib.request, "urlopen", return_value=io.BytesIO(payload)) as network:
                sdk.fetch_sdk(source, "linuxbsd")
                network.assert_not_called()
                sdk.fetch_sdk(source, "linuxbsd", True)
                network.assert_called_once()
                sdk.stage_runtime(source, output, "linuxbsd", True)
                sdk.verify_staged_runtime(output, "linuxbsd", True)
                with self.assertRaisesRegex(ValueError, "contents"):
                    sdk.verify_staged_runtime(output, "linuxbsd")
                (output / Path(rr).name).write_bytes(b"corrupt")
                with self.assertRaisesRegex(ValueError, "checksum"):
                    sdk.verify_staged_runtime(output, "linuxbsd", True)
