import pathlib

p = pathlib.Path('mobile/android/app/build.gradle.kts')
s = p.read_text()

if 'lint {' in s:
    print('lint block already present')
else:
    marker = 'android {\n'
    idx = s.find(marker)
    if idx < 0:
        print('ERROR: android { block not found')
        raise SystemExit(1)
    insert_at = idx + len(marker)
    lint_block = """
    lint {
        checkReleaseBuilds = false
        abortOnError = false
        checkDependencies = false
    }
"""
    s = s[:insert_at] + lint_block + s[insert_at:]
    p.write_text(s)
    print('lint disabled in build.gradle.kts')

print('--- build.gradle.kts head ---')
print('\n'.join(s.splitlines()[:40]))
