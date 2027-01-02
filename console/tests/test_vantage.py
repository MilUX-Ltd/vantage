"""Checks on the console that need no server, no root and no network.

    python3 -m unittest discover -s console/tests

Most of these hold two copies of the same fact equal. The console, the root helpers on a box
and the installers each carry their own list of what they accept, on purpose, and a list that
falls behind fails only when somebody presses the button."""
import glob
import importlib.util
import os
import re
import sys
import tempfile
import types
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
CONSOLE = os.path.dirname(HERE)
ROOT = os.path.dirname(CONSOLE)
TMP = tempfile.mkdtemp(prefix="vantage-test-")

os.environ["VANTAGE_CONSOLE_AUTH_FILE"] = os.path.join(TMP, "auth.json")
os.environ.pop("VANTAGE_CONSOLE_AUTH", None)
sys.dont_write_bytecode = True

_spec = importlib.util.spec_from_file_location(
    "vantage_console", os.path.join(CONSOLE, "vantage-console-serve.py"))
vc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(vc)


def read(*parts):
    with open(os.path.join(CONSOLE, *parts), encoding="utf-8", errors="replace") as fh:
        return fh.read()


class ListsAgree(unittest.TestCase):
    def test_provision_wrapper_accepts_every_field_the_console_sends(self):
        lists = re.findall(r"allowed = \[(.*?)\]", read("actions", "tak-provision-priv"), re.S)
        accepted = max((set(re.findall(r'"(\w+)"', x)) for x in lists), key=len)
        sent = {f["name"] for f in vc.ACTIONS["provision-server"]["inputs"]}
        self.assertTrue(sent)
        self.assertEqual(sent - accepted, set())

    def test_restartable_units_match_the_box(self):
        m = re.search(r"^ALLOW=\((.*?)\)", read("actions", "tak-restart-service-priv"), re.S | re.M)
        self.assertEqual(set(m.group(1).split()), set(vc.RESTARTABLE))

    def test_sharing_engine_pin_matches(self):
        pins, helper = read("pins.sh"), read("actions", "console-sync-priv")
        for pin, const in (("SYNCTHING_VER", "ENGINE_VER"), ("SYNCTHING_SHA256", "ENGINE_SHA256")):
            a = re.search(rf'^{pin}="(.+?)"', pins, re.M).group(1)
            b = re.search(rf'^{const} = "(.+?)"', helper, re.M).group(1)
            self.assertEqual(a, b)

    def test_a_box_console_is_never_given_the_estate_keys(self):
        text = read("console-self-enrol.sh")
        skipped = re.search(r"^\s*(tak-health\|.*?)\) continue", text, re.M).group(1).split("|")
        scripts = vc._admin_key_scripts()
        for aid in ("destroy-server", "authorize-console", "console-admin"):
            self.assertIn(scripts[vc.ACTIONS[aid]["key"]], skipped)
        offered = re.search(r'"enabled": \[(.*?)\]', text, re.S).group(1)
        self.assertEqual(set(re.findall(r'"([a-z-]+)"', offered)) - set(vc.ACTIONS), set())

    def test_no_placeholder_paths_in_shipped_code(self):
        found = []
        for path in glob.glob(os.path.join(CONSOLE, "**", "*"), recursive=True):
            if os.path.isfile(path) and not path.startswith(HERE) and "__pycache__" not in path \
                    and not re.match(r"(package-vantage\.sh|test-.*\.py)$", os.path.basename(path)):
                with open(path, encoding="utf-8", errors="ignore") as fh:
                    if "/home/USER" in fh.read():
                        found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [])


class Password(unittest.TestCase):
    def setUp(self):
        self.saved = vc.BIND, vc.console_is_admin
        if os.path.exists(vc.AUTH_FILE):
            os.unlink(vc.AUTH_FILE)

    def tearDown(self):
        vc.BIND, vc.console_is_admin = self.saved

    @staticmethod
    def visitor(ip, **headers):
        return types.SimpleNamespace(client_address=(ip, 1), headers=headers)

    def test_a_box_console_on_the_network_is_closed_until_it_has_a_password(self):
        vc.console_is_admin = lambda: False
        vc.BIND = "0.0.0.0:8090"
        self.assertTrue(vc.password_missing())
        vc.BIND = "127.0.0.1:8090"
        self.assertFalse(vc.password_missing())

    def test_a_box_console_is_claimed_only_from_the_box(self):
        vc.console_is_admin = lambda: False
        self.assertFalse(vc.may_set_first_password(self.visitor("192.0.2.7")))
        self.assertTrue(vc.may_set_first_password(self.visitor("127.0.0.1")))
        self.assertFalse(vc.may_set_first_password(
            self.visitor("127.0.0.1", **{"X-Forwarded-For": "192.0.2.7"})))

    def test_an_unreadable_password_file_locks_the_console(self):
        with open(vc.AUTH_FILE, "w") as fh:
            fh.write("{not json")
        self.assertTrue(vc.auth_configured())


class Jobs(unittest.TestCase):
    def test_a_password_made_by_a_job_is_shown_and_never_written(self):
        saved = vc.JOBS_DIR
        vc.JOBS_DIR = os.path.join(TMP, "jobs")
        self.addCleanup(setattr, vc, "JOBS_DIR", saved)
        os.makedirs(vc.JOBS_DIR, exist_ok=True)
        job = "j0123456789ab"
        vc._job_write(job, {"job": job, "status": "done"})
        with open(vc._job_paths(job)[0], "w") as fh:
            fh.write("console installed\n")
        vc.job_note(job, "Its password is made-up-pass-word")
        self.assertIn("made-up-pass-word", vc.job_status(job)["log"])
        for path in vc._job_paths(job):
            with open(path) as fh:
                self.assertNotIn("made-up-pass-word", fh.read())
        vc._JOB_NOTES[job] = (0, "Its password is made-up-pass-word")
        self.assertNotIn("made-up-pass-word", vc.job_status(job)["log"])

    def test_a_failed_install_does_not_log_the_password_it_made(self):
        said = "CONSOLE-PASSWORD made-up-pass-word\nERR the deployed console did not start\n"
        self.assertEqual(vc.without_password(said), "ERR the deployed console did not start")
        self.assertEqual(vc.without_password(None), "")

    def test_dns_names(self):
        for good in ("tak.example.org", "a.b", "x-1.example"):
            self.assertTrue(vc.is_dns_name(good), good)
        for bad in ("tak", "", "-a.org", "a-.org", "a..b", "a.b.", "a_b.org", "0-" * 5000 + ".org"):
            self.assertFalse(vc.is_dns_name(bad), bad[:20])


class Agents(unittest.TestCase):
    def test_password_actions_wait_for_a_person(self):
        for aid, action in vc.ACTIONS.items():
            if action.get("needs_passphrase"):
                self.assertTrue(vc.agent_needs_person(aid), aid)
        self.assertTrue(vc.agent_needs_person("destroy-server"))
        self.assertFalse(vc.agent_needs_person("harden-plan"))


class Pages(unittest.TestCase):
    def test_deploy_page_shows_no_source_code(self):
        saved = vc.load_actions_config
        vc.load_actions_config = lambda: {"enabled": sorted(vc.ACTIONS), "targets": {"box": "a@b"},
                                          "action_targets": ["box"]}
        self.addCleanup(setattr, vc, "load_actions_config", saved)
        page = "".join(vc.render_deploy({"targets": [], "estate_result": "OK", "generated_at": ""}))
        page = "".join(part.split("</script>")[-1] for part in page.split("<script>"))
        self.assertIn("wz-target", page)       # the form itself, not the page without it
        self.assertNotRegex(page, r"\{(e|html|_\w+|_pki)[(.\[]")


if __name__ == "__main__":
    unittest.main()
