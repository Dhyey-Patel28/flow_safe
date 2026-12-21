#!/usr/bin/env python3
"""Builds a small F-Droid-style repository under docs/fdroid/repo.

Run after building signed per-ABI APKs, e.g.:

  python tool/repo/build_repo.py --apks build/release_out --abis arm64-v8a armeabi-v7a

Needs the JDK (keytool, jarsigner) and Android build-tools (aapt, apksigner).
The repo signing key lives OUTSIDE the repository. Its password is read from
the environment variable FLOWSAFE_REPO_PASS (never from a file in the repo).
No third-party Python packages are used.
"""
import argparse, base64, binascii, hashlib, json, os, re, shutil, subprocess, sys, time, zipfile

PKG = "io.github.dhyeypatel28.flowsafe"
ADDRESS = "https://dhyey-patel28.github.io/flow_safe/fdroid/repo"
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "docs", "fdroid", "repo")
ASSETS = os.path.join(ROOT, "docs", "store-assets")
FASTLANE = os.path.join(ROOT, "fastlane", "metadata", "android", "en-US")


def sh(args, **kw):
    r = subprocess.run(args, capture_output=True, text=True, **kw)
    if r.returncode:
        sys.exit("command failed: %s\n%s" % (args[0], r.stderr[-600:]))
    return r.stdout


def build_tools():
    base = os.path.join(os.environ["LOCALAPPDATA"], "Android", "Sdk", "build-tools")
    return os.path.join(base, sorted(os.listdir(base))[-1])


def signer_cert(bt, apk):
    pem = sh([os.path.join(bt, "apksigner.bat"), "verify", "--print-certs-pem", apk])
    b64 = re.search(r"-----BEGIN CERTIFICATE-----(.*?)-----END CERTIFICATE-----", pem, re.S).group(1)
    return base64.b64decode("".join(b64.split()))


def apk_info(bt, apk):
    badging = sh([os.path.join(bt, "aapt.exe"), "dump", "badging", apk])
    perms = sh([os.path.join(bt, "aapt.exe"), "dump", "permissions", apk])
    g = lambda pat: re.search(pat, badging).group(1)
    return {
        "versionName": g(r"versionName='([^']*)'"),
        "versionCode": int(g(r"versionCode='(\d+)'")),
        "minSdkVersion": int(g(r"sdkVersion:'(\d+)'")),
        "targetSdkVersion": int(g(r"targetSdkVersion:'(\d+)'")),
        "nativecode": re.findall(r"'([^']+)'", re.search(r"native-code:(.*)", badging).group(1)),
        "perms": sorted(set(re.findall(r"uses-permission: name='([^']+)'", perms))),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apks", required=True)
    ap.add_argument("--abis", nargs="+", default=["arm64-v8a", "armeabi-v7a"])
    ap.add_argument("--keystore", default=os.path.expanduser("~/flowsafe-keys/flowsafe-repo.jks"))
    a = ap.parse_args()
    pw = os.environ.get("FLOWSAFE_REPO_PASS")
    if not pw:
        sys.exit("Set FLOWSAFE_REPO_PASS (the repo key password) first.")
    bt = build_tools()
    now = int(time.time() * 1000)
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith(".apk"):
            os.remove(os.path.join(OUT, f))

    packages, cert = [], None
    for abi in a.abis:
        src = [f for f in os.listdir(a.apks) if f.endswith("-%s.apk" % abi)]
        if len(src) != 1:
            sys.exit("expected one APK for %s in %s" % (abi, a.apks))
        src = os.path.join(a.apks, src[0])
        info = apk_info(bt, src)
        cert = cert or signer_cert(bt, src)
        name = "%s_%d.apk" % (PKG, info["versionCode"])
        dst = os.path.join(OUT, name)
        shutil.copyfile(src, dst)
        data = open(dst, "rb").read()
        packages.append({
            "added": now, "apkName": name, "hash": hashlib.sha256(data).hexdigest(),
            "hashType": "sha256", "minSdkVersion": info["minSdkVersion"],
            "targetSdkVersion": info["targetSdkVersion"], "nativecode": info["nativecode"],
            "packageName": PKG, "sig": hashlib.md5(binascii.hexlify(cert)).hexdigest(),
            "signer": hashlib.sha256(cert).hexdigest(), "size": len(data),
            "uses-permission": [[p, None] for p in info["perms"]],
            "versionCode": info["versionCode"], "versionName": info["versionName"],
        })
    packages.sort(key=lambda p: -p["versionCode"])
    top = packages[0]

    # graphics
    loc = os.path.join(OUT, PKG, "en-US")
    shots = os.path.join(loc, "phoneScreenshots")
    os.makedirs(shots, exist_ok=True)
    shutil.copyfile(os.path.join(ASSETS, "play-icon-512.png"), os.path.join(loc, "icon.png"))
    shutil.copyfile(os.path.join(ASSETS, "play-feature-graphic-1024x500.png"), os.path.join(loc, "featureGraphic.png"))
    shutil.copyfile(os.path.join(ASSETS, "play-icon-512.png"), os.path.join(OUT, "icon.png"))
    shot_names = []
    for i in range(1, 7):
        n = "%d.png" % i
        shutil.copyfile(os.path.join(FASTLANE, "images", "phoneScreenshots", n), os.path.join(shots, n))
        shot_names.append(n)
    for d in ("icons", "icons-640"):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
        shutil.copyfile(os.path.join(ASSETS, "play-icon-512.png"), os.path.join(OUT, d, "%s.%d.png" % (PKG, top["versionCode"])))

    desc = open(os.path.join(FASTLANE, "full_description.txt"), encoding="utf-8").read().strip()
    summary = open(os.path.join(FASTLANE, "short_description.txt"), encoding="utf-8").read().strip()
    index = {
        "repo": {
            "timestamp": now, "version": 21, "maxage": 14, "name": "FlowSafe",
            "icon": "icon.png", "address": ADDRESS,
            "description": "The FlowSafe app, published by its developer. Free, offline and open source.",
            "mirrors": [],
        },
        "requests": {"install": [], "uninstall": []},
        "apps": [{
            "packageName": PKG, "name": "FlowSafe", "summary": summary, "description": desc,
            "license": "Apache-2.0", "categories": ["Sports & Health", "Security"],
            "webSite": "https://github.com/Dhyey-Patel28/flow_safe",
            "sourceCode": "https://github.com/Dhyey-Patel28/flow_safe",
            "issueTracker": "https://github.com/Dhyey-Patel28/flow_safe/issues",
            "added": now, "lastUpdated": now, "icon": "%s.%d.png" % (PKG, top["versionCode"]),
            "suggestedVersionName": top["versionName"], "suggestedVersionCode": str(top["versionCode"]),
            "localized": {"en-US": {
                "name": "FlowSafe", "summary": summary, "description": desc,
                "icon": "icon.png", "featureGraphic": "featureGraphic.png", "phoneScreenshots": shot_names,
            }},
        }],
        "packages": {PKG: packages},
    }
    jpath = os.path.join(OUT, "index-v1.json")
    with open(jpath, "w", encoding="utf-8", newline="\n") as f:
        json.dump(index, f, indent=2, ensure_ascii=False)

    # signed index jar
    jar = os.path.join(OUT, "index-v1.jar")
    if os.path.exists(jar):
        os.remove(jar)
    with zipfile.ZipFile(jar, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(jpath, "index-v1.json")
    env = dict(os.environ)
    sh(["jarsigner", "-keystore", a.keystore, "-storepass:env", "FLOWSAFE_REPO_PASS",
        "-digestalg", "SHA-256", "-sigalg", "SHA256withRSA", jar, "repo"], env=env)

    # ---- index-v2 (the format current F-Droid clients ask for first) ----
    def fref(rel):
        path = os.path.join(OUT, rel)
        data = open(path, "rb").read()
        return {"name": "/" + rel.replace(os.sep, "/"), "sha256": hashlib.sha256(data).hexdigest(), "size": len(data)}

    loc_rel = PKG + "/en-US"
    versions = {}
    for pk in packages:
        f = fref(pk["apkName"])
        versions[pk["hash"]] = {
            "added": now,
            "file": f,
            "manifest": {
                "versionName": pk["versionName"], "versionCode": pk["versionCode"],
                "usesSdk": {"minSdkVersion": pk["minSdkVersion"], "targetSdkVersion": pk["targetSdkVersion"]},
                "signer": {"sha256": [pk["signer"]]},
                "usesPermission": [{"name": x[0]} for x in pk["uses-permission"]],
                "nativecode": pk["nativecode"],
            },
        }
    en = lambda v: {"en-US": v}
    v2 = {
        "repo": {
            "name": en("FlowSafe"), "description": en(index["repo"]["description"]),
            "icon": en(fref("icon.png")), "address": ADDRESS, "mirrors": [], "timestamp": now,
        },
        "packages": {PKG: {
            "metadata": {
                "added": now, "lastUpdated": now,
                "name": en("FlowSafe"), "summary": en(summary), "description": en(desc),
                "icon": en(fref(loc_rel + "/icon.png")),
                "featureGraphic": en(fref(loc_rel + "/featureGraphic.png")),
                "phoneScreenshots": en([fref(loc_rel + "/phoneScreenshots/" + n) for n in shot_names]),
                "license": "Apache-2.0", "categories": ["Sports & Health", "Security"],
                "webSite": "https://github.com/Dhyey-Patel28/flow_safe",
                "sourceCode": "https://github.com/Dhyey-Patel28/flow_safe",
                "issueTracker": "https://github.com/Dhyey-Patel28/flow_safe/issues",
                "preferredSigner": hashlib.sha256(cert).hexdigest(),
            },
            "versions": versions,
        }},
    }
    # GitHub Pages gzips .json even on HEAD replies, which breaks the F-Droid client,
    # so the v2 index uses a non-compressed content type. entry.json names it explicitly.
    v2path = os.path.join(OUT, "index-v2-data.jar")
    with open(v2path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(v2, f, indent=2, ensure_ascii=False)
    v2data = open(v2path, "rb").read()
    entry = {
        "timestamp": now, "version": 20002,
        "index": {"name": "/index-v2-data.jar", "sha256": hashlib.sha256(v2data).hexdigest(),
                  "size": len(v2data), "numPackages": 1},
        "diffs": {},
    }
    epath = os.path.join(OUT, "entry.json")
    with open(epath, "w", encoding="utf-8", newline="\n") as f:
        json.dump(entry, f, indent=2)
    ejar = os.path.join(OUT, "entry.jar")
    if os.path.exists(ejar):
        os.remove(ejar)
    with zipfile.ZipFile(ejar, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(epath, "entry.json")
    sh(["jarsigner", "-keystore", a.keystore, "-storepass:env", "FLOWSAFE_REPO_PASS",
        "-digestalg", "SHA-256", "-sigalg", "SHA256withRSA", ejar, "repo"], env=env)

    fp = sh(["keytool", "-list", "-v", "-keystore", a.keystore, "-alias", "repo",
             "-storepass:env", "FLOWSAFE_REPO_PASS"], env=env)
    sha = re.search(r"SHA256:\s*([0-9A-F:]+)", fp).group(1).replace(":", "")
    print("repo address :", ADDRESS)
    print("repo cert SHA-256:", sha)
    print("app signer SHA-256:", hashlib.sha256(cert).hexdigest())
    print("packages:", [(p["apkName"], p["size"]) for p in packages])


if __name__ == "__main__":
    main()
