import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "projects"

def load(name, file):
    spec = importlib.util.spec_from_file_location(name, file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module

audit = load("linuxaudit", ROOT / "linux-security-lab/audit.py").audit
backup_module = load("backup", ROOT / "backup-recovery-lab/backup.py")

class KubernetesTest(unittest.TestCase):
    def test_namespace_restricted_and_no_public_service(self):
        items = json.loads((ROOT / "kubernetes-lab/manifest.json").read_text())["items"]
        by_kind = {item["kind"]: item for item in items}
        self.assertEqual(len(items), 4)
        self.assertEqual(by_kind["Namespace"]["metadata"]["labels"]["pod-security.kubernetes.io/enforce"], "restricted")
        self.assertEqual(by_kind["Service"]["spec"]["type"], "ClusterIP")
        self.assertTrue(all(i["metadata"]["namespace"] == "jpm-k8s-lab" for i in items if i["kind"] != "Namespace"))

    def test_container_limits_and_selectors(self):
        items = json.loads((ROOT / "kubernetes-lab/manifest.json").read_text())["items"]
        by_kind = {item["kind"]: item for item in items}
        deployment = by_kind["Deployment"]["spec"]
        pod = deployment["template"]["spec"]
        labels = deployment["template"]["metadata"]["labels"]
        self.assertEqual(deployment["replicas"], 2)
        self.assertEqual(deployment["selector"]["matchLabels"], labels)
        self.assertEqual(by_kind["Service"]["spec"]["selector"], labels)
        self.assertFalse(pod["automountServiceAccountToken"])
        self.assertTrue(pod["securityContext"]["runAsNonRoot"])
        self.assertNotEqual(pod["securityContext"]["runAsUser"], 0)
        self.assertEqual(pod["securityContext"]["seccompProfile"]["type"], "RuntimeDefault")
        c = pod["containers"][0]
        self.assertTrue(c["securityContext"]["readOnlyRootFilesystem"])
        self.assertFalse(c["securityContext"]["allowPrivilegeEscalation"])
        self.assertEqual(c["securityContext"]["capabilities"]["drop"], ["ALL"])
        self.assertIn("limits", c["resources"])
        self.assertIn("readinessProbe", c)
        self.assertIn("livenessProbe", c)
        self.assertEqual(by_kind["Service"]["spec"]["ports"][0]["targetPort"], c["ports"][0]["name"])

class LinuxAuditTest(unittest.TestCase):
    def fixture(self, root, config):
        (root / "etc/ssh").mkdir(parents=True)
        for file in ("passwd", "shadow"):
            (root / "etc" / file).touch()
            (root / "etc" / file).chmod(0o600)
        (root / "etc/ssh/sshd_config").write_text(config)
        return root

    def test_secure_fixture(self):
        with tempfile.TemporaryDirectory() as d:
            root = self.fixture(Path(d), "PermitRootLogin no\nPasswordAuthentication no\n")
            self.assertTrue(all(r["state"] == "PASS" for r in audit(root)))

    def test_warn_and_no_changes(self):
        with tempfile.TemporaryDirectory() as d:
            root = self.fixture(Path(d), "PermitRootLogin yes\nPasswordAuthentication no\n")
            shadow = root / "etc/shadow"
            shadow.chmod(0o644)
            before = shadow.stat().st_mode
            results = {r["check"]:r["state"] for r in audit(root)}
            self.assertEqual(results["etc/shadow"], "WARN")
            self.assertEqual(results["ssh-permitrootlogin"], "WARN")
            self.assertEqual(shadow.stat().st_mode, before)

    def test_include_and_missing_are_unknown(self):
        with tempfile.TemporaryDirectory() as d:
            root = self.fixture(Path(d), "Include /etc/ssh/sshd_config.d/*.conf\n")
            (root / "etc/shadow").unlink()
            results = {r["check"]:r["state"] for r in audit(root)}
            self.assertEqual(results["ssh-global"], "UNKNOWN")
            self.assertEqual(results["etc/shadow"], "UNKNOWN")

class BackupTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.src = self.root / "source"
        self.src.mkdir()
        (self.src / "sub").mkdir()
        (self.src / "sub/data.bin").write_bytes(b"fixture\x00\xff")
        self.bundle = self.root / "backup"
        self.restored = self.root / "restored"

    def test_roundtrip(self):
        original = backup_module.backup(self.src, self.bundle)
        self.assertEqual(original, backup_module.verify(self.bundle))
        self.assertEqual(original, backup_module.restore(self.bundle, self.restored))
        self.assertEqual((self.restored / "sub/data.bin").read_bytes(), (self.src / "sub/data.bin").read_bytes())

    def test_corruption(self):
        backup_module.backup(self.src, self.bundle)
        (self.bundle / "data/sub/data.bin").write_bytes(b"wrong")
        with self.assertRaises(ValueError):
            backup_module.restore(self.bundle, self.restored)
        self.assertFalse(self.restored.exists())

    def test_existing_destination_and_overlap(self):
        with self.assertRaises(FileExistsError):
            backup_module.backup(self.src, self.src)
        with self.assertRaises(ValueError):
            backup_module.backup(self.src, self.src / "nested")
        backup_module.backup(self.src, self.bundle)
        with self.assertRaises(FileExistsError):
            backup_module.restore(self.bundle, self.src)

    def test_manipulated_manifest(self):
        backup_module.backup(self.src, self.bundle)
        manifest = self.bundle / "manifest.json"
        manifest.write_text(json.dumps({"version":1,"files":{"../outside": "0"*64}}))
        with self.assertRaises(ValueError):
            backup_module.restore(self.bundle, self.restored)
        self.assertFalse(self.restored.exists())

    def test_symlink_rejected(self):
        (self.src / "alias").symlink_to(self.src / "sub/data.bin")
        with self.assertRaises(ValueError):
            backup_module.backup(self.src, self.bundle)
        self.assertFalse(self.bundle.exists())

if __name__ == "__main__":
    unittest.main(verbosity=2)
