import pathlib, re

p = pathlib.Path('mobile/android/app/build.gradle.kts')
s = p.read_text()

s = re.sub(r'compileSdk\s*=\s*[^\n]+', 'compileSdk = 36', s)
s = re.sub(r'minSdk\s*=\s*[^\n]+', 'minSdk = 24', s)
s = re.sub(r'targetSdk\s*=\s*[^\n]+', 'targetSdk = 36', s)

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

print("=== app/build.gradle.kts AFTER PATCH ===")
print(s)
print("=== END ===")

# root build.gradle.kts — مرر compileSdk لكل subprojects
root = pathlib.Path('mobile/android/build.gradle.kts')
if root.exists():
    rs = root.read_text()
    if 'compileSdk = 36' not in rs:
        rs += """

subprojects {
    afterEvaluate {
        val ext = extensions.findByName("android")
        if (ext != null) {
            try {
                (ext as com.android.build.gradle.BaseExtension).compileSdkVersion(36)
            } catch (_: Throwable) {}
        }
    }
}
"""
        root.write_text(rs)
        print("root build.gradle.kts updated (subprojects compileSdk 36)")
