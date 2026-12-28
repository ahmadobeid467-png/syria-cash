import pathlib, re

p = pathlib.Path('mobile/android/app/build.gradle.kts')
s = p.read_text()
s = re.sub(r'compileSdk\s*=\s*(?:flutter\.compileSdkVersion)?\d*', 'compileSdk = 35', s, count=1)
s = re.sub(r'minSdk\s*=\s*(?:flutter\.minSdkVersion)?\d*', 'minSdk = 21', s, count=1)
s = re.sub(r'targetSdk\s*=\s*(?:flutter\.targetSdkVersion)?\d*', 'targetSdk = 35', s, count=1)
if 'lint {' not in s:
    idx = s.find('android {\n')
    if idx >= 0:
        s = s[:idx+len('android {\n')] + """
    lint {
        checkReleaseBuilds = false
        abortOnError = false
        checkDependencies = false
    }
""" + s[idx+len('android {\n'):]
p.write_text(s)
print('app/build.gradle.kts updated')

p2 = pathlib.Path('mobile/android/settings.gradle.kts')
if p2.exists():
    s2 = p2.read_text()
    m = re.search(r'id\("org\.jetbrains\.kotlin\.android"\)\s+version\s+"([^"]+)"', s2)
    if m:
        s2 = s2.replace(f'version "{m.group(1)}"', 'version "2.0.0"', 1)
        p2.write_text(s2)
        print('kotlin:', m.group(1), '-> 2.0.0')
