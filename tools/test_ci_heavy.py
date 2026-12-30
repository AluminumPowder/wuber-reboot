#!/usr/bin/env python3
"""Do the jobs of .github/workflows/checks-heavy.yml together still run every check there is?

The heavy checks are spread over many runners by lists in that file (the matrices). A window, a size, a language or a shard that
falls out of such a list would be checked nowhere, and nothing else would notice: every job that is left stays green. So this test
reads the lists, works out what a full run (main, nightly, a release pull request) starts, and compares it with what
tools/layout-check.lua says there is. Each of them exactly once. Standard library only (runs in the hosted "quick" job)."""
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as fh:
        return fh.read().replace("\r\n", "\n")


HEAVY = read(".github/workflows/checks-heavy.yml")
CHECK = read("tools/layout-check.lua")


def matrix(key):
    """The full list of one matrix (the last of its three: inputs.part == all)."""
    m = re.search(r"^        %s: \$\{\{ fromJSON\(.* \|\| '([^']*)'\) \}\}$" % key, HEAVY, re.M)
    assert m, "checks-heavy.yml: no list for " + key
    return json.loads(m.group(1))


def lua_list(name):
    m = re.search(r"^local %s = \{(.*)\}(?: --.*)?$" % name, CHECK, re.M)
    assert m, "tools/layout-check.lua: no list " + name
    return re.findall(r'"([^"]+)"', m.group(1))


def step(start):
    m = re.search(r"^      - name: %s.*\n((?:        .*\n|\s*\n)+)" % re.escape(start), HEAVY, re.M)
    assert m, "checks-heavy.yml: no step " + start
    return m.group(1)


LOCALES = lua_list("ALL_LOCALES")
STEPS = lua_list("SIZE_STEPS")
WHOLE = re.findall(r"(\w+) = true", re.search(r"^local FULL_LOCALES = \{(.*?)\}", CHECK, re.M).group(1))
WINDOWS = ["%sx%s" % w for w in re.findall(r"\{ (\d+), (\d+), [\d.]+ \}", re.search(r"^local WINDOWS = (.*)$", CHECK, re.M).group(1))]
SCALES = re.findall(r"[\d.]+", re.search(r"^local SCALES = \{(.*)\}", CHECK, re.M).group(1))


class Suite(unittest.TestCase):
    def test_every_shard_once(self):
        run = step("Tests, shards")
        n = int(re.search(r'tools/ci-shard\.sh "\$k" (\d+) ', run).group(1))
        steps = [0] + [int(x) for x in re.findall(r"\$\(\(g \+ (\d+)\)\)", run)]
        shards = [g + s for g in matrix("group") for s in steps]
        self.assertEqual(sorted(shards), list(range(1, n + 1)))
        self.assertEqual(HEAVY.count("-of-%d.txt" % n), len(re.findall(r"-of-\d+\.txt", HEAVY)), "the lists that are uploaded")


class English(unittest.TestCase):
    def test_every_window_and_size_once(self):
        jobs = matrix("include")
        self.assertEqual(sorted((j["window"], j["size"]) for j in jobs), sorted((w, s) for w in WINDOWS for s in SCALES))

    def test_the_size_sweep_is_whole(self):
        parts = [p for j in matrix("include") for p in j["sweep"].split(",")]
        self.assertEqual(sorted(parts), sorted(STEPS + ["named-small", "named-large", "drive"]))
        self.assertEqual(len(lua_list("SIZE_NAMED")), 2)  # small and large

    def test_what_a_job_starts(self):
        run = step("Layout check, window")
        self.assertIn('own=(--config "${WINDOW}@${SIZE}")\n', run)
        self.assertIn('lua5.1 tools/layout-check.lua --no-daylight --no-routes "${own[@]}" --sizes "$SWEEP" --deal 4 --jobs 4 2>&1', run)
        # only an ordinary pull request leaves windows out
        self.assertIn('if [ "$EVENT" = "pull_request" ] && [[ "$BRANCH_HEAD" != release/* ]]; then', run)

    def test_daylight_and_routes(self):
        self.assertIn("run: lua5.1 tools/layout-check.lua --daylight-only\n", HEAVY)
        self.assertIn("run: lua5.1 tools/layout-check.lua --routes-only\n", HEAVY)


class Languages(unittest.TestCase):
    def test_every_whole_walk_once(self):
        """deDE, ruRU and zhCN: every screen at the gate's own size and at the two ends of the window size slider."""
        jobs = matrix("batch")
        self.assertEqual(sorted((j["walk"], j["at"]) for j in jobs),
                         sorted((l, at) for l in WHOLE for at in ("gate", STEPS[0], STEPS[-1])))
        run = step("Layout check, every screen in")
        self.assertIn('if [ "$AT" = gate ]; then\n            lua5.1 tools/layout-check.lua --languages-only --locales "$WALK" --deal 4', run)
        self.assertIn('elif [ "$EVENT" != "pull_request" ] || [[ "$BRANCH_HEAD" == release/* ]]; then\n            '
                      'lua5.1 tools/layout-check.lua --sizes "$AT" --languages-only --locales "$WALK" --deal 4', run)

    def test_the_usual_screens_of_every_language_once(self):
        self.assertEqual(sorted(j["usual"] for j in matrix("batch")), sorted(LOCALES))
        run = step("Layout check, the usual screens in")
        self.assertIn('--sizes %s --languages-only --locales "$USUAL" --few-screens' % ",".join(STEPS), run)
        # at the gate's own size: the six that have no whole walk of it
        self.assertIn("            %s) ;;" % "|".join(l for l in LOCALES if l in WHOLE), run)
        self.assertIn('*) lua5.1 tools/layout-check.lua --languages-only --locales "$USUAL" 2>&1 | tee -a "$log" || code=1 ;;', run)
        self.assertIn("exit $code\n", run)


class NothingIsWaved(unittest.TestCase):
    def test_a_red_part_stays_red(self):
        self.assertNotIn("continue-on-error", HEAVY)
        self.assertEqual(HEAVY.count("fail-fast: false"), 3)
        for name in ("Layout check, window", "Layout check, every screen in", "Layout check, the usual screens in"):
            self.assertIn("set -o pipefail\n", step(name), name)  # (tee must not hide the checker's answer)


if __name__ == "__main__":
    unittest.main(verbosity=1)
