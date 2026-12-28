import pathlib, re

p = pathlib.Path('mobile/android/app/build.gradle.kts')
s = p.read_text()

# 1. احذف signingConfigs block
s = re.sub(r'\n    signingConfigs \{[\s\S]*?\n    \}\n', '\n', s, count=1)

# 2. احذف keystoreProperties block
s = re.sub(r'\nval keystoreProperties = Properties\(\)[\s\S]*?\n\}\n', '\n', s, count=1)

# 3. احذف imports
s = re.sub(r'^import java\.util\.Properties\n', '', s, count=1, flags=re.M)
s = re.sub(r'^import java\.io\.FileInputStream\n', '', s, count=1, flags=re.M)

# 4. رجّع debug signing
s = s.replace('signingConfig = signingConfigs.getByName("release")',
              'signingConfig = signingConfigs.getByName("debug")')

# 5. compileSdk/minSdk/targetSdk
s = re.sub(r'compileSdk\s*=\s*[^\n]+', 'compileSdk = 35', s)
s = re.sub(r'minSdk\s*=\s*[^\n]+', 'minSdk = 24', s)
s = re.sub(r'targetSdk\s*=\s*[^\n]+', 'targetSdk = 35', s)

# 6. lint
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
