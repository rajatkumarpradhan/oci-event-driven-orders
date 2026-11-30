"""Static hygiene tests over the Terraform source, run in CI without a
tenancy alongside the mocked `terraform test` suite."""
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..", "terraform")


def all_tf():
    for base, _, files in os.walk(ROOT):
        for f in sorted(files):
            if f.endswith(".tf"):
                yield os.path.join(base, f)


def read(path):
    with open(path) as fh:
        return fh.read()


class TestNoSecrets(unittest.TestCase):
    def test_no_private_keys_or_passwords_in_source(self):
        pat = re.compile(r"BEGIN (RSA |OPENSSH |)PRIVATE KEY|password\s*=\s*\"[^$]")
        for path in all_tf():
            self.assertIsNone(pat.search(read(path)),
                              "possible secret in %s" % path)

    def test_no_real_ocids_committed(self):
        pat = re.compile(r"ocid1\.[a-z0-9]+\.[a-z0-9-]*\.(?![a-z]*(?:example|test|mock)\b)[a-z0-9]{20,}")
        for path in all_tf():
            self.assertIsNone(pat.search(read(path)),
                              "real-looking OCID in %s" % path)

    def test_sensitive_vars_marked(self):
        found = False
        for path in all_tf():
            src = read(path)
            for m in re.finditer(r'variable "([^"]*password[^"]*)"', src):
                found = True
                block = src[m.start():m.start() + 400]
                self.assertIn("sensitive", block,
                              "password variable missing sensitive in %s" % path)
        self.assertTrue(found, "expected at least one password variable")


class TestStructure(unittest.TestCase):
    def test_every_module_has_versions_and_outputs(self):
        modules = os.path.join(ROOT, "modules")
        for name in sorted(os.listdir(modules)):
            d = os.path.join(modules, name)
            if not os.path.isdir(d):
                continue
            self.assertIn("versions.tf", os.listdir(d),
                          "module %s missing versions.tf" % name)
            self.assertIn("outputs.tf", os.listdir(d),
                          "module %s missing outputs.tf" % name)

    def test_environment_wires_all_modules(self):
        env = read(os.path.join(ROOT, "environments", "dev", "main.tf"))
        for name in ("network", "streaming", "store", "functions", "events",
                     "api_gateway"):
            self.assertIn('module "%s"' % name, env)

    def test_store_uses_private_endpoint(self):
        db = read(os.path.join(ROOT, "modules", "store", "main.tf"))
        self.assertIn("private_endpoint_label", db)
        self.assertIsNone(re.search(r"whitelisted_ips\s*=", db))

    def test_private_subnets_prohibit_public_ips(self):
        net = read(os.path.join(ROOT, "modules", "network", "main.tf"))
        app_block = net.split('resource "oci_core_subnet" "app"')[1]
        db_block = net.split('resource "oci_core_subnet" "db"')[1]
        self.assertIn("prohibit_public_ip_on_vnic = true", app_block)
        self.assertIn("prohibit_public_ip_on_vnic = true", db_block)

    def test_tfvars_not_committed(self):
        self.assertFalse(os.path.exists(
            os.path.join(ROOT, "environments", "dev", "terraform.tfvars")))


if __name__ == "__main__":
    unittest.main()
