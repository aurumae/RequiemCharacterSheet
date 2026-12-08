#!/usr/bin/env python3
"""Re-run a CI run whose only failure is a job GitHub never gave a runner.

GitHub's macOS runners are sometimes full. A job that waits about 15 minutes without one is cancelled with no runner
and no steps ("The job was not acquired by Runner of type hosted even after multiple attempts"), and `CI result` then
fails the run although nothing was tested. Re-running is the whole fix, so .github/workflows/retry-unstarted-jobs.yml
does it. A job that ran and failed is never re-run: that would hide a flaky test.
"""
import argparse
import json
import os
import subprocess
import time

# The job that fails because another one did. Its name is set in save-contract.yml.
AGGREGATE = "CI result"
# Attempts in all, the first included.
ATTEMPTS = 3


def never_started(job):
    return job.get("conclusion") == "cancelled" and not job.get("runner_id") and not job.get("steps")


def superseded(run, runs):
    """Whether a later run shares this one's concurrency group, which a re-run would cancel."""
    def group(r):
        return (r.get("head_branch"), (r.get("head_repository") or {}).get("id"), r.get("event") == "pull_request")
    return any(r["run_number"] > run["run_number"] and group(r) == group(run) for r in runs)


def decide(run, jobs, runs, attempts=ATTEMPTS):
    """(whether to re-run, why)."""
    if run.get("conclusion") != "failure":
        # A cancelled run was stopped by a person or by a newer push; its jobs have no runner either.
        return False, f"the run ended as {run.get('conclusion')}, not failure"
    waiting = sorted(j["name"] for j in jobs if never_started(j))
    if not waiting:
        return False, "every failed job ran, so the failure is real"
    broken = sorted(j["name"] for j in jobs
                    if j.get("conclusion") not in ("success", "skipped") and not never_started(j) and j["name"] != AGGREGATE)
    if broken:
        return False, f"{', '.join(waiting)} never got a runner, but {', '.join(broken)} ran and did not pass"
    if run["run_attempt"] >= attempts:
        return False, f"{', '.join(waiting)} never got a runner in {run['run_attempt']} attempts; re-run it by hand later"
    if superseded(run, runs):
        return False, f"{', '.join(waiting)} never got a runner, but a newer run has replaced this one"
    return True, f"{', '.join(waiting)} never got a runner (attempt {run['run_attempt']} of {attempts})"


def api(path, method="GET"):
    out = subprocess.check_output(["gh", "api", "--method", method, "repos/{owner}/{repo}/" + path])
    return json.loads(out) if out.strip() else {}


def look(run_id, attempt=None):
    run = api(f"actions/runs/{run_id}" + (f"/attempts/{attempt}" if attempt else ""))
    jobs = api(f"actions/runs/{run_id}/attempts/{run['run_attempt']}/jobs?per_page=100")["jobs"]
    runs = api(f"actions/workflows/{run['workflow_id']}/runs?branch={run['head_branch']}&per_page=30")["workflow_runs"]
    return run, decide(run, jobs, runs)


def report(text):
    print(text)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
            summary.write(text + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run_id")
    parser.add_argument("--attempt", type=int, help="look at an earlier attempt (with --dry-run)")
    parser.add_argument("--wait", type=int, default=0, help="seconds to wait first, times the attempt number")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.attempt and not args.dry_run:
        parser.error("--attempt needs --dry-run: only the latest attempt can be re-run")

    run, (retry, why) = look(args.run_id, args.attempt)
    if retry and args.wait and not args.dry_run:
        # Give the runners time to free up, then look again: a push or a manual re-run may have come in.
        delay = args.wait * run["run_attempt"]
        print(f"Re-run wanted: {why}. Waiting {delay} seconds first.", flush=True)
        time.sleep(delay)
        run, (retry, why) = look(args.run_id)
    if not retry:
        report(f"Run {args.run_id} left alone: {why}.")
    elif args.dry_run:
        report(f"Run {args.run_id} would be re-run: {why}.")
    else:
        api(f"actions/runs/{args.run_id}/rerun-failed-jobs", method="POST")
        report(f"Run {args.run_id} re-run: {why}.")


if __name__ == "__main__":
    main()
