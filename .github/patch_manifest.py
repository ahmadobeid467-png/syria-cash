import pathlib, re

p = pathlib.Path('mobile/android/app/src/main/AndroidManifest.xml')
s = p.read_text()

# اجمع كل ما يجب إضافته تحت <manifest ...>
inserts = []
if 'android.permission.INTERNET' not in s:
    inserts.append('    <uses-permission android:name="android.permission.INTERNET"/>')
if 'android.permission.CAMERA' not in s:
    inserts.append('    <uses-permission android:name="android.permission.CAMERA"/>')
if 'android.hardware.camera' not in s:
    inserts.append('    <uses-feature android:name="android.hardware.camera" android:required="false"/>')

if inserts:
    # أدخل بعد أول <manifest ...> (سطر الافتتاح فقط)
    s = re.sub(r'(<manifest[^>]*>)', r'\1\n' + '\n'.join(inserts), s, count=1)

if 'usesCleartextTraffic' not in s:
    s = s.replace('<application',
                  '<application android:usesCleartextTraffic="true"', 1)

p.write_text(s)

print('--- MANIFEST AFTER PATCH ---')
print(s)
print('--- END MANIFEST ---')

# تحقق ذاتي أن XML صالح (يفشل الـ build مبكراً إن كان معطوباً)
import xml.etree.ElementTree as ET
ET.fromstring(s)
print('MANIFEST XML: OK')
