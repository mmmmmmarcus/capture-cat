"""Validate the stable appcast against a trusted app and final downloaded DMG."""
import argparse
import plistlib
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("app", type=Path)
parser.add_argument("feed", type=Path)
parser.add_argument("dmg", type=Path)
parser.add_argument("asset_url")
args = parser.parse_args()
info = plistlib.loads((args.app / "Contents/Info.plist").read_bytes())
ns = "{http://www.andymatuschak.org/xml-namespaces/sparkle}"
items = ET.parse(args.feed).findall("./channel/item")
stable = [item for item in items if not item.findtext(ns + "channel")]
if not stable or not args.asset_url.startswith("https://"):
    parser.error("missing stable release or HTTPS URL")
item = stable[0]
for field, key in [("version", "CFBundleVersion"), ("shortVersionString", "CFBundleShortVersionString")]:
    if item.findtext(ns + field) != info[key]:
        parser.error(f"wrong {field}")
enc = item.find("enclosure")
if enc is None or enc.get("url") != args.asset_url or enc.get("length") != str(args.dmg.stat().st_size):
    parser.error("wrong enclosure URL or size")
subprocess.run(["swift", "-", info["SUPublicEDKey"], enc.attrib[ns + "edSignature"], str(args.dmg)],
               check=True, text=True, input="""
import Foundation
import CryptoKit
let args = CommandLine.arguments
guard let key = Data(base64Encoded: args[1]), let signature = Data(base64Encoded: args[2]) else { exit(1) }
let verifier = try Curve25519.Signing.PublicKey(rawRepresentation: key)
let file = try Data(contentsOf: URL(fileURLWithPath: args[3]), options: .mappedIfSafe)
guard verifier.isValidSignature(signature, for: file) else { exit(1) }
print("Stable enclosure matches version, URL, size and Ed25519 signature")
""")
