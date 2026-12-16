from pathlib import Path
import os, re, plistlib
team,bundle=os.environ["TEAM"],os.environ["BUNDLE"]
if not re.fullmatch(r"[A-Z0-9]{10}",team) or not re.fullmatch(r"[A-Za-z0-9.-]+",bundle):
    raise ValueError("APPLE_TEAM_ID / IOS_BUNDLE_IDENTIFIER")
preset=Path("game/export_presets.cfg")
text=preset.read_text(encoding="utf-8").replace("TEAMID0000",team).replace("org.winterland.online",bundle)
text=text.replace('application/version="1"',f'application/version="{int(os.environ["GITHUB_RUN_NUMBER"])}"')
preset.write_text(text,encoding="utf-8")
if "UUID" in os.environ:
    opts=dict(method="app-store-connect",teamID=team,signingStyle="manual",signingCertificate="Apple Distribution",
              provisioningProfiles={bundle:os.environ["UUID"]},manageAppVersionAndBuildNumber=False)
    Path("build/ExportOptions.plist").write_bytes(plistlib.dumps(opts))
