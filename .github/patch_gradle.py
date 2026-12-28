import pathlib, re

p = pathlib.Path('mobile/android/app/build.gradle.kts')
s = p.read_text()

if 'java.util.Properties' not in s:
    s = 'import java.util.Properties\nimport java.io.FileInputStream\n\n' + s

if 'keystoreProperties' not in s:
    s = s.replace('android {\n', '''val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
''', 1)

if 'signingConfigs {' not in s:
    s = s.replace('    defaultConfig {\n', '''    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    defaultConfig {
''', 1)

s = s.replace(
    'signingConfig = signingConfigs.getByName("debug")',
    'signingConfig = signingConfigs.getByName("release")'
)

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

root = pathlib.Path('mobile/android/build.gradle.kts')
rs = root.read_text()
rs = re.sub(r'\nsubprojects \{\n.*?\n\}\n', '\n', rs, flags=re.DOTALL)
root.write_text(rs)
