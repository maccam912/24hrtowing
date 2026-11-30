"""Exercise release publication locally without contacting GitHub."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


PUBLISH = Path(__file__).resolve().parents[1] / "scripts/publish.sh"
COMMIT = "a" * 40
APKS = ["24HRTowing-Android.apk", "24HRTowing-StoryDebug.apk"]


def checksum(path):
    return f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}\n"


class ReleaseTest(unittest.TestCase):
    def publish(self, *, desktop=False, missing=False, corrupt=False, draft=False):
        with tempfile.TemporaryDirectory(prefix="towing-release-test-") as temp:
            root = Path(temp)
            release = root / "releases" / COMMIT
            release.mkdir(parents=True)
            for name in APKS:
                (release / name).write_bytes(name.encode())
            if desktop:
                for system, name in [("macos", "24HRTowing-macOS.zip"),
                                     ("windows", "24HRTowing-Windows-x64.zip")]:
                    archive = release / name
                    archive.write_bytes(name.encode())
                    receipt = root / "native-passes" / COMMIT / f"{system}.sha256"
                    receipt.parent.mkdir(parents=True, exist_ok=True)
                    receipt.write_text(checksum(archive))
            (release / "SHA256SUMS.txt").write_text("".join(checksum(p) for p in sorted(release.iterdir())))
            if missing:
                (release / APKS[1]).unlink()
            if corrupt:
                (release / APKS[1]).write_bytes(b"incomplete download")

            commands = root / "commands.jsonl"
            bin_dir = root / "bin"
            bin_dir.mkdir()
            gh = bin_dir / "gh"
            gh.write_text(f"#!{sys.executable}\n" + '''import json, os, sys
with open(os.environ["PUBLISH_TEST_LOG"], "a") as log:
    log.write(json.dumps(sys.argv[1:]) + "\\n")
if sys.argv[1:3] == ["release", "view"]:
    if os.environ["PUBLISH_TEST_DRAFT"] != "true":
        sys.exit(1)
    print(json.dumps({"isDraft": True, "assets": [
        {"name": "24HRTowing-Android.apk.idsig"},
        {"name": "24HRTowing-StoryDebug.apk.idsig"},
        {"name": "24HRTowing-Windows-x64.zip"}]}))
''')
            gh.chmod(0o755)
            result = subprocess.run(["bash", PUBLISH], cwd=root, capture_output=True, text=True, env={
                **os.environ,
                "PATH": str(bin_dir) + os.pathsep + os.environ["PATH"],
                "PUBLISH_TEST_LOG": str(commands),
                "PUBLISH_TEST_DRAFT": str(draft).lower(),
                "ENABLE_DESKTOP_BUILDS": str(desktop).lower(),
                "COMMIT_BATCH": json.dumps([{"sha": COMMIT, "index": 0}]),
                "GITHUB_RUN_NUMBER": "103",
            })
            calls = [json.loads(line) for line in commands.read_text().splitlines()] if commands.exists() else []
            return result, calls

    def test_android_only_publishes_both_apps_and_unlock_instructions(self):
        result, calls = self.publish()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        upload = next(call for call in calls if call[:2] == ["release", "upload"])
        self.assertEqual({Path(p).name for p in upload[3:-1]}, {*APKS, "SHA256SUMS.txt"})
        create = next(call for call in calls if call[:2] == ["release", "create"])
        notes = create[create.index("--notes") + 1]
        self.assertIn("24 HR Towing Story Test", notes)
        self.assertIn("seven times within five seconds", notes)

    def test_full_release_publishes_both_apps(self):
        result, calls = self.publish(desktop=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        upload = next(call for call in calls if call[:2] == ["release", "upload"])
        self.assertTrue(set(APKS).issubset(Path(p).name for p in upload[3:-1]))

    def test_incomplete_android_pair_cannot_publish(self):
        for desktop in [False, True]:
            with self.subTest(desktop=desktop):
                result, calls = self.publish(desktop=desktop, missing=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(calls, [])

    def test_corrupt_story_apk_cannot_publish(self):
        for desktop in [False, True]:
            with self.subTest(desktop=desktop):
                result, calls = self.publish(desktop=desktop, corrupt=True)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(calls, [])

    def test_android_only_draft_retry_removes_both_old_sidecars(self):
        result, calls = self.publish(draft=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        removed = [call[3] for call in calls if call[:2] == ["release", "delete-asset"]]
        self.assertIn("24HRTowing-Android.apk.idsig", removed)
        self.assertIn("24HRTowing-StoryDebug.apk.idsig", removed)


if __name__ == "__main__":
    unittest.main()
