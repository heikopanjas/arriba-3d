"""Verify the local Developer ID candidate without writing decoded profile data."""
import datetime
import json
from pathlib import Path
import plistlib
import subprocess
import sys


def require(condition, message):
    if not condition:
        raise SystemExit(f"Release check failed: {message}")


def signed_entitlements(path, team, identity):
    details = subprocess.check_output(
        ["codesign", "-d", "--verbose=4", str(path)], stderr=subprocess.STDOUT, text=True
    ).splitlines()
    require(f"TeamIdentifier={team}" in details, f"wrong team on {path.name}")
    require(any(line.startswith(f"Authority={identity}:") for line in details),
            f"wrong signing identity on {path.name}")
    require(any(line.startswith("CodeDirectory ") and "runtime" in line for line in details),
            f"hardened runtime missing on {path.name}")
    data = subprocess.check_output(["codesign", "-d", "--entitlements", "-", "--xml", str(path)])
    return plistlib.loads(data) if data else {}


def verify(app):
    spec = json.loads(subprocess.check_output(["xcodegen", "dump", "--type", "json"]))
    version = spec["settings"]["base"]
    settings = spec["targets"]["Arriba3D"]["settings"]
    release = settings["configs"]["Release"]
    bundle = settings["base"]["PRODUCT_BUNDLE_IDENTIFIER"]
    team = release["DEVELOPMENT_TEAM"]
    identity = release["CODE_SIGN_IDENTITY"]
    contents = app / "Contents"
    framework = contents / "Frameworks/ArribaCore.framework"
    subprocess.run(["codesign", "--verify", "--deep", "--strict", "--verbose=2", str(app)], check=True)
    require((framework / "ArribaCore").is_file(), "missing embedded ArribaCore")
    signed = signed_entitlements(app, team, identity)
    require("com.apple.security.get-task-allow" not in signed, "debugger entitlement in Release")
    require(not signed_entitlements(framework, team, identity), "unexpected framework entitlements")

    info = plistlib.loads((contents / "Info.plist").read_bytes())
    require(info["CFBundleIdentifier"] == bundle and info.get("LSUIElement") is True,
            "unexpected bundle identifier or activation policy")
    require(info["CFBundleShortVersionString"] == version["MARKETING_VERSION"]
            and info["CFBundleVersion"] == version["CURRENT_PROJECT_VERSION"], "version mismatch")

    profile = plistlib.loads(subprocess.check_output(
        ["security", "cms", "-D", "-i", str(contents / "embedded.provisionprofile")]
    ))
    require(profile["Name"] == release["PROVISIONING_PROFILE_SPECIFIER"]
            and team in profile["TeamIdentifier"], "wrong provisioning profile")
    require(profile["ExpirationDate"].replace(tzinfo=datetime.timezone.utc)
            > datetime.datetime.now(datetime.timezone.utc), "expired provisioning profile")
    expected = {"com.apple.application-identifier": f"{team}.{bundle}",
                "com.apple.developer.team-identifier": team}
    require(signed == expected, "unexpected application entitlements")
    require(all(profile["Entitlements"].get(key) == value for key, value in expected.items()),
            "profile identifiers do not match the signature")
    print(f"Verified {bundle} {info['CFBundleShortVersionString']} build {info['CFBundleVersion']}")


if __name__ == "__main__":
    verify(Path(sys.argv[1]))
