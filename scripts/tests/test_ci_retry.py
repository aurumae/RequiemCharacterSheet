from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import ci_retry as retry


def job(name, conclusion="success", runner_id=1000000408, steps=8):
    return {"name": name, "conclusion": conclusion, "runner_id": runner_id, "steps": [{}] * steps}


def run(number=70, attempt=1, conclusion="failure", event="schedule", branch="main", repository=1):
    return {"run_number": number, "run_attempt": attempt, "conclusion": conclusion, "event": event,
            "head_branch": branch, "head_repository": {"id": repository}}


# The shape GitHub's API gave for the ios job of run 47872833396 on 7 December 2026.
UNSTARTED = dict(conclusion="cancelled", runner_id=0, steps=0)


class RetryTests(unittest.TestCase):
    def jobs(self, **changed):
        results = {"policy": {}, "android": {}, "exchange": {}, "ios": UNSTARTED, "CI result": {"conclusion": "failure"}}
        results.update(changed)
        return [job(name, **fields) for name, fields in results.items()]

    def test_a_job_that_never_got_a_runner_is_rerun(self):
        wanted, why = retry.decide(run(), self.jobs(), [run()])
        self.assertTrue(wanted)
        self.assertIn("ios never got a runner (attempt 1 of 3)", why)
        wanted, why = retry.decide(run(), self.jobs(exchange=UNSTARTED), [run()])
        self.assertTrue(wanted)
        self.assertIn("exchange, ios never got a runner", why)

    def test_a_job_that_ran_and_failed_is_never_rerun(self):
        for jobs in [self.jobs(ios={"conclusion": "failure"}),
                     self.jobs(android={"conclusion": "failure"}),
                     self.jobs(exchange={"conclusion": "timed_out"}),
                     # Cancelled part-way through, on a runner: not GitHub failing to start it.
                     self.jobs(ios={"conclusion": "cancelled", "steps": 3}),
                     self.jobs(ios={"conclusion": "cancelled", "steps": 0})]:
            with self.subTest(jobs=[(j["name"], j["conclusion"]) for j in jobs]):
                self.assertFalse(retry.decide(run(), jobs, [run()])[0])

    def test_a_cancelled_or_passing_run_is_left_alone(self):
        # A newer push or a person cancelling leaves the same unstarted jobs, but the run ends as cancelled.
        for conclusion in ["cancelled", "success", None]:
            with self.subTest(conclusion=conclusion):
                self.assertFalse(retry.decide(run(conclusion=conclusion), self.jobs(), [run()])[0])

    def test_it_stops_after_three_attempts(self):
        self.assertTrue(retry.decide(run(attempt=2), self.jobs(), [run()])[0])
        wanted, why = retry.decide(run(attempt=3), self.jobs(), [run()])
        self.assertFalse(wanted)
        self.assertIn("by hand", why)

    def test_a_run_replaced_by_a_newer_one_is_left_alone(self):
        # Runs on one branch share a concurrency group, so re-running the old one would cancel the new one.
        self.assertFalse(retry.decide(run(), self.jobs(), [run(71, event="push"), run()])[0])
        for other in [run(69, event="push"),                    # older
                      run(71, branch="android/forsaken"),        # another branch
                      run(71, event="pull_request"),             # a pull request is grouped by its number
                      run(71, repository=2)]:                    # a fork's own main
            with self.subTest(other=other):
                self.assertTrue(retry.decide(run(), self.jobs(), [other, run()])[0])
        pull = run(event="pull_request", branch="android/forsaken")
        self.assertFalse(retry.decide(pull, self.jobs(), [run(71, event="pull_request", branch="android/forsaken")])[0])


if __name__ == "__main__":
    unittest.main()
