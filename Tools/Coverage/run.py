"""Measure native coverage and run a separate branch-instrumented test build."""
import hashlib
import json
from pathlib import Path
import platform
import shutil
import subprocess
import tempfile
import unittest

from gate import METRICS, NATIVE, validate

ROOT = Path(__file__).resolve().parents[2]
TOOLS = ROOT / "Tools/Coverage"
FIXTURES = ROOT / "Tests/Coverage"


def run(*args, cwd=ROOT, read=False):
    result = subprocess.run(args, cwd=cwd, check=True, text=True,
                            stdout=subprocess.PIPE if read else None)
    return result.stdout.strip() if read else None


def require(condition, detail):
    if not condition:
        raise SystemExit(detail)


def inventory():
    spec = json.loads(run("xcodegen", "dump", "--type", "json", read=True))
    sources = {}
    for name, target in spec["targets"].items():
        if target["type"] in ("bundle.unit-test", "bundle.ui-testing"):
            continue
        require(target["sources"] == [name], f"Review coverage roots for {name}")
        sources[name] = sorted(str(p.relative_to(ROOT)) for p in (ROOT / name).rglob("*.swift"))
    require(set(sources) == {"Arriba3D", "ArribaCore"}, "Review production targets")
    return sources


def digest(sources):
    files = [ROOT / "project.yml", ROOT / "build.sh"]
    for names in sources.values():
        files.extend(ROOT / name for name in names)
    for target in sources:
        files.extend(p for p in (ROOT / target).rglob("*") if p.is_file() and ".xcassets/" in str(p))
    for folder in (TOOLS, ROOT / "Tools/Release", ROOT / "Tests"):
        files.extend(p for p in folder.rglob("*") if p.suffix in (".swift", ".py"))
    result = hashlib.sha256()
    for path in sorted(files):
        result.update(str(path.relative_to(ROOT)).encode() + b"\0" + path.read_bytes() + b"\0")
    return result.hexdigest()


def compile_swift(*args):
    run("xcrun", "swiftc", "-module-cache-path", ROOT / ".build/ModuleCache",
        "-target", f"{platform.machine()}-apple-macosx15.0", "-swift-version", "6", *args)


def instrument(tool, source, output, prefix):
    rows = run(tool, source, output, prefix, read=True)
    records = {}
    for row in rows.splitlines():
        key, location, kind = row.split("\t")
        records[key] = f"{source.relative_to(ROOT)}:{location} {kind} {key.split('.')[-1]}"
    return records


def runtime(folder, hits):
    text = (TOOLS / "BranchProbe.swift").read_text()
    path = folder / "BranchProbe.swift"
    path.write_text(text.replace('"__HIT_DIRECTORY__"', json.dumps(str(hits), ensure_ascii=False)))
    return path


def qualify(directory):
    tests = unittest.defaultTestLoader.discover(str(FIXTURES))
    require(tests.countTestCases() > 0 and unittest.TextTestRunner().run(tests).wasSuccessful(), "Gate controls failed")
    host = Path(run("xcrun", "--find", "swiftc", read=True)).parent.parent / "lib/swift/host"
    tool = directory / "visitor"
    compile_swift("-I", host, "-L", host, "-Xlinker", "-rpath", "-Xlinker", host,
                  TOOLS / "BranchVisitor.swift", TOOLS / "main.swift", "-o", tool)
    fixture = directory / "Decisions.swift"
    records = instrument(tool, FIXTURES / fixture.name, fixture, "q")
    # Independent oracle in source order. The first run takes only (true, 2).
    kinds = ["true false"] * 2 + ["case", "case"] + ["true false"] * 3
    kinds += ["some nil"] * 2 + ["true false"] * 6 + ["some nil", "returned caught"]
    expected = {f"q-{i}.{outcome}" for i, pair in enumerate(kinds) for outcome in pair.split()}
    partial = {f"q-{key}" for key in (
        "0.true 1.true 2.case 4.true 5.true 5.false 6.true 6.false 7.some 8.some "
        "8.nil 9.true 10.true 11.true 12.true 13.true 15.some 16.returned").split()}
    require(set(records) == expected, f"Unexpected probe inventory: {records}")
    unsupported = directory / "Unsupported.swift"
    unsupported.write_text("func check(_ n: Int?) { if case .some = n { print(n as Any) } }\n")
    refusal = subprocess.run([tool, unsupported, directory / "unused.swift", "u"],
                             capture_output=True, text=True)
    require(refusal.returncode != 0 and "unsupported decision" in refusal.stderr,
            "Unqualified decision syntax must block coverage")
    sample = directory / "Declaration.swift"
    sample.write_text("protocol Example { @MainActor func read() -> Int }\n")
    run(tool, sample, "--declarations")
    for code in ("struct S { let value = 42 }", "struct S { func f() {} }",
                 "struct S { var value: Int { 42 } }", "enum E { case item(Int = 1) }"):
        sample.write_text(code)
        check = subprocess.run([tool, sample, "--declarations"], capture_output=True, text=True)
        require(check.returncode != 0 and "Missing LLVM coverage" in check.stderr,
                f"Executable source incorrectly accepted as a declaration: {code}")
    baseline = directory / "baseline"
    compile_swift(FIXTURES / fixture.name, FIXTURES / "main.swift", "-o", baseline)
    for label, args, oracle in [("partial", [], partial), ("full", ["all"], expected)]:
        hits = directory / label
        hits.mkdir()
        executable = hits.parent / (label + "-fixture")
        compile_swift(fixture, FIXTURES / "main.swift", runtime(directory, hits), "-o", executable)
        output = run(executable, *args, read=True)
        require(output == run(baseline, *args, read=True), "Instrumentation changed results")
        delta = {p.name for p in hits.iterdir()} ^ oracle
        require(not delta, f"{label} fixture branch mismatch: {delta}")
        print(f"{label} control: {len(oracle)}/{len(expected)} outcomes", flush=True)
    return tool


def suite(folder, sources, branch_tool=None):
    folder.mkdir()
    shutil.copyfile(ROOT / "project.yml", folder / "project.yml")
    shutil.copytree(ROOT / "Tests", folder / "Tests", ignore=shutil.ignore_patterns("__pycache__"))
    audit, records = {}, {}
    hits = folder / "hits"
    hits.mkdir()
    for target, paths in sources.items():
        audit[target] = {}
        for index, name in enumerate(paths):
            destination = folder / name
            destination.parent.mkdir(exist_ok=True, parents=True)
            if branch_tool:
                points = instrument(branch_tool, ROOT / name, destination, f"{target}-{index}")
                records.update(points)
                audit[target][name] = len(points)
            else:
                shutil.copyfile(ROOT / name, destination)
        for catalog in (ROOT / target).rglob("*.xcassets"):
            shutil.copytree(catalog, folder / catalog.relative_to(ROOT))
        if branch_tool:
            runtime(folder / target, hits)
    run("xcodegen", "generate", cwd=folder)
    run("xcodebuild", "-quiet", "-project", "Arriba3D.xcodeproj", "-scheme", "Arriba3D",
        "-destination", f"platform=macOS,arch={platform.machine()}", "-configuration", "Debug",
        "-derivedDataPath", folder / "DerivedData", "SYMROOT=" + str(folder / "Products"),
        "OBJROOT=" + str(folder / "Intermediates"), "-enableCodeCoverage",
        "NO" if branch_tool else "YES", "test", cwd=folder)
    seen = {p.name for p in hits.iterdir()}
    require(seen <= records.keys(), "Unrecognized branch hits")
    return audit, records, seen


def native(folder, sources, revision, evidence, tool):
    profiles = list((folder / "DerivedData/Build/ProfileData").rglob("*.profraw"))
    require(profiles, "Missing test profiles")
    merged = folder / "tests.profdata"
    run("xcrun", "llvm-profdata", "merge", "-sparse", *profiles, "-o", merged)
    products = folder / "Products/Debug"
    executable = products / "Arriba3D.app/Contents/MacOS/Arriba3D"
    dylib = executable.with_suffix(".debug.dylib")
    objects = {"Arriba3D": dylib if dylib.exists() else executable,
               "ArribaCore": products / "ArribaCore.framework/ArribaCore"}
    reports = {}
    for name in sources:
        args = [objects[name], "-instr-profile=" + str(merged)]
        result = json.loads(run("xcrun", "llvm-cov", "export", *args, read=True))
        data, = result["data"]
        (evidence / (name + ".json")).write_text(json.dumps(result))
        files = [str(Path(entry["filename"]).relative_to(folder)) for entry in data["files"]]
        # Cross-check actual compiler inputs before accounting for pure interfaces.
        inputs = list((folder / "Intermediates").rglob(name + ".SwiftFileList"))
        require(inputs, f"{name}: no compiler file list")
        compiled = set()
        for manifest in inputs:
            for path in manifest.read_text().splitlines():
                compiled.add(str(Path(path.strip('"')).relative_to(folder)))
        declarations = sorted(set(sources[name]) - set(files))
        for source in declarations:
            run(tool, folder / source, "--declarations")
        counts = {metric: data["totals"][metric] for metric in NATIVE}
        reports[name] = {**counts, "revision": revision, "files": files,
                         "compiled": sorted(compiled), "declarations": declarations}
        if any(c["covered"] != c["count"] for c in counts.values()):
            run("xcrun", "llvm-cov", "show", *args)
    return reports


def main():
    sources = inventory()
    revision = digest(sources)
    base = ROOT / ".build/Coverage"
    base.mkdir(exist_ok=True, parents=True)
    evidence = Path(tempfile.mkdtemp(prefix=revision[:12] + "-", dir=base))
    print("Coverage evidence:", evidence, flush=True)
    with tempfile.TemporaryDirectory(dir=evidence) as temp:
        work = Path(temp)
        tool = qualify(work)
        suite(work / "native", sources)
        reports = native(work / "native", sources, revision, evidence, tool)
        audit, records, hits = suite(work / "branch", sources, tool)
        for name, report in reports.items():
            report["branches"] = {"covered": sum(k.startswith(name + "-") for k in hits),
                                  "count": sum(audit[name].values())}
            print(name, " ".join(f"{m} {report[m]['covered']}/{report[m]['count']}" for m in METRICS))
        for key in sorted(records.keys() - hits):
            print("Missed:", records[key])
        failures = validate(sources, reports, audit, digest(inventory()))
        summary = {"targets": reports, "audit": audit, "outcomes": records, "hits": sorted(hits),
                   "failures": failures, "xcode": run("xcodebuild", "-version", read=True),
                   "swift": run("xcrun", "swiftc", "--version", read=True),
                   "llvm": run("xcrun", "llvm-cov", "--version", read=True),
                   "settings": run("xcodegen", "dump", "--type", "json", read=True)}
        (evidence / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
        require(not failures, "\n".join(failures))
        print("All four coverage gates passed.")


if __name__ == "__main__":
    main()
