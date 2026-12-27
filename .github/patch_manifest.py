import pathlib
p = pathlib.Path('mobile/android/app/src/main/AndroidManifest.xml')
s = p.read_text()
if 'android.permission.INTERNET' not in s:
    s = s.replace('<application',
                  '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
if 'android.permission.CAMERA' not in s:
    s = s.replace('<application',
                  '<uses-permission android:name="android.permission.CAMERA"/>\n    <application', 1)
if 'usesCleartextTraffic' not in s:
    s = s.replace('<application',
                  '<application android:usesCleartextTraffic="true"', 1)
p.write_text(s)
print('manifest patched:', 'INTERNET' in s, 'CAMERA' in s, 'cleartext' in s)
