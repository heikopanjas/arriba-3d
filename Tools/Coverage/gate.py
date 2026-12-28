"""Validate exact counts, independently of Xcode's displayed percentages."""

NATIVE = ("lines", "functions", "regions")
METRICS = NATIVE + ("branches",)


def validate(expected, reports, audit, revision):
    failures = []
    if not expected or set(reports) != set(expected) or set(audit) != set(expected):
        failures.append("production target inventory mismatch")
    for name, sources in expected.items():
        report = reports.get(name, {})
        if report.get("revision") != revision:
            failures.append(f"{name}: stale or missing coverage")
        mapped = set(report.get("files", []))
        declarations = set(report.get("declarations", []))
        if not sources or set(report.get("compiled", [])) != set(sources):
            failures.append(f"{name}: compiled source inventory mismatch")
        if mapped & declarations or (mapped | declarations) != set(sources):
            failures.append(f"{name}: missing or unexpected source files")
        decisions = audit.get(name, {})
        if set(decisions) != set(sources):
            failures.append(f"{name}: incomplete decision inventory")
        if any(decisions.get(path) != 0 for path in declarations):
            failures.append(f"{name}: decision in declaration-only source")
        for metric in METRICS:
            counts = report.get(metric, {})
            total, hit = counts.get("count"), counts.get("covered")
            if type(total) is not int or type(hit) is not int or total < 0 or hit != total:
                failures.append(f"{name}: {metric} {hit}/{total}")
            elif metric == "branches":
                if total != sum(decisions.values()):
                    failures.append(f"{name}: branch inventory mismatch")
            elif total == 0:
                failures.append(f"{name}: no {metric} recorded")
    return failures
