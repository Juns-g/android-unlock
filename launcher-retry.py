#!/usr/bin/python3
"""Optional retry wrapper for the AndroidUnlockHelper CLI.

The signed helper performs one bounded preparation and at most one PIN
attempt and deliberately never retries after input. This wrapper keeps
that guarantee intact: it only retries an `unlock --authorize` invocation
when the helper reports `submitted != true`, i.e. preparation failed
before any credential was read or any digit was dispatched (for example
a transient SystemUI transition frame right after a long sleep).

Once a PIN has been submitted but confirmation is missing, the wrapper
stops immediately and returns exit 3 so the caller handles a possible
partial input. All non-unlock commands (devices/status/preflight/setup/
authorize-existing) are forwarded unchanged.

Installed layout (same as launcher.sh):
  ~/Applications/AndroidUnlockHelper.app/Contents/MacOS/android-unlock
Override the real binary with ANDROID_UNLOCK_REAL.
"""
import json
import os
import subprocess
import sys
import time

REAL = os.environ.get(
    "ANDROID_UNLOCK_REAL",
    os.path.expanduser(
        "~/Applications/AndroidUnlockHelper.app/Contents/MacOS/android-unlock"
    ),
)
MAX_ATTEMPTS = int(os.environ.get("ANDROID_UNLOCK_RETRY", "3"))
COOLDOWN_SECONDS = float(os.environ.get("ANDROID_UNLOCK_COOLDOWN", "5"))
CALL_TIMEOUT = 240


def run_real(args):
    try:
        p = subprocess.run(
            [REAL] + args, capture_output=True, text=True, timeout=CALL_TIMEOUT
        )
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired as exc:
        out = exc.stdout if isinstance(exc.stdout, str) else ""
        return 124, out, "wrapper timeout"


def emit(data, code):
    sys.stdout.write(json.dumps(data, ensure_ascii=False))
    sys.exit(code)


def main():
    args = sys.argv[1:]
    is_authorize_unlock = (
        len(args) >= 4
        and args[0] == "unlock"
        and args[1] == "--authorize"
        and "--serial" in args
    )

    if not is_authorize_unlock:
        code, out, err = run_real(args)
        sys.stdout.write(out)
        if err:
            sys.stderr.write(err)
        sys.exit(code)

    last = None
    last_code = 2
    for attempt in range(1, max(1, MAX_ATTEMPTS) + 1):
        code, out, err = run_real(args)
        last_code = code
        lines = [line for line in out.splitlines() if line.strip()]
        try:
            data = json.loads(lines[-1])
        except Exception:
            sys.stdout.write(out)
            if err:
                sys.stderr.write(err)
            sys.exit(code if code != 0 else 1)

        last = data
        if (
            code == 0
            or data.get("result") == "unlocked_confirmed"
            or data.get("lockState") == "unlocked"
        ):
            data["wrapperAttempts"] = attempt
            emit(data, 0)

        # PIN was dispatched but confirmation is missing: never replay.
        if data.get("submitted") is True:
            data["wrapperAttempts"] = attempt
            data["wrapperNote"] = "submitted_but_unconfirmed_no_retry"
            emit(data, 3)

        if attempt < MAX_ATTEMPTS:
            time.sleep(COOLDOWN_SECONDS)

    if last is not None:
        last["wrapperAttempts"] = MAX_ATTEMPTS
        last["wrapperNote"] = "preparation_failed_without_submission"
        emit(last, last_code if last_code in (2, 3) else 3)
    sys.exit(last_code or 2)


if __name__ == "__main__":
    main()
