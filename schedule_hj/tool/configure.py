from pathlib import Path
import re
import xml.etree.ElementTree as ET

app = Path('android/app')
main = app/'src/main'
manifest = main/'AndroidManifest.xml'
ns = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', ns)
a = '{'+ns+'}'
tree = ET.parse(manifest)
root = tree.getroot()
application = root.find('application')
application.set(a+'label','스케줄관리')
application.set(a+'allowBackup','false')
application.set(a+'icon','@drawable/schedule_icon')
for perm in ['POST_NOTIFICATIONS','RECEIVE_BOOT_COMPLETED']:
    root.insert(0, ET.Element('uses-permission',{a+'name':'android.permission.'+perm}))
ET.SubElement(root,'uses-feature',{a+'name':'android.hardware.camera.any',a+'required':'false'})
queries = root.find('queries')
if queries is None:
    queries = ET.SubElement(root,'queries')
ET.SubElement(ET.SubElement(queries,'intent'),'action',{a+'name':'android.media.action.IMAGE_CAPTURE'})
for name in ['ScheduledNotificationReceiver','ScheduledNotificationBootReceiver']:
    receiver = ET.SubElement(application,'receiver',{a+'name':'com.dexterous.flutterlocalnotifications.'+name,a+'exported':'false'})
    if 'Boot' in name:
        f = ET.SubElement(receiver,'intent-filter')
        for action in ['BOOT_COMPLETED','MY_PACKAGE_REPLACED']:
            ET.SubElement(f,'action',{a+'name':'android.intent.action.'+action})
ET.indent(tree)
tree.write(manifest, encoding='utf-8',xml_declaration=True)
res = main/'res'
(res/'drawable').mkdir(parents=True,exist_ok=True)
(res/'raw').mkdir(parents=True,exist_ok=True)
for name in ['schedule_icon','ic_notice']:
    bg = '' if name=='ic_notice' else '<path android:fillColor="#3856DE" android:pathData="M0,0H108V108H0Z"/>'
    dot = '' if name=='ic_notice' else '<path android:fillColor="#85EFDB" android:pathData="M75,72a5,5 0,1 0,10 0a5,5 0,1 0,-10 0"/>'
    (res/'drawable'/f'{name}.xml').write_text(f'''<vector xmlns:android="{ns}" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    {bg}
    <path android:strokeColor="#FFFFFF" android:strokeWidth="10" android:strokeLineCap="round" android:pathData="M70,35 C60,26 36,28 36,42 C36,57 72,49 72,66 C72,81 46,82 35,73"/>
    {dot}
</vector>''')
(res/'raw'/'keep.xml').write_text('<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@drawable/ic_notice,@drawable/schedule_icon"/>')
gradle = app/'build.gradle.kts'
src = gradle.read_text()
def replace(pattern, value):
    global src
    src,n = re.subn(pattern,lambda _:value,src,count=1)
    if not n:
        raise RuntimeError('Flutter template changed: '+pattern)
replace(r'applicationId\s*=\s*"[^"]+"','applicationId = "com.hagio.schedule_hj"')
replace(r'minSdk\s*=\s*[\w.]+','minSdk = maxOf(24, flutter.minSdkVersion)')
replace(r'compileOptions\s*\{','compileOptions {\n        isCoreLibraryDesugaringEnabled = true')
replace(r'release\s*\{','release {\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")')
src += '''
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
'''
if Path('android/app/schedule.jks').exists():
    replace(r'buildTypes\s*\{','''signingConfigs {
        create("schedule") {
            storeFile = file("schedule.jks")
            storePassword = System.getenv("KEY_PASSWORD")
            keyAlias = "schedule"
            keyPassword = System.getenv("KEY_PASSWORD")
        }
    }
    buildTypes {''')
    replace(r'signingConfig\s*=\s*signingConfigs.getByName\("debug"\)','signingConfig = signingConfigs.getByName("schedule")')
gradle.write_text(src)
(app/'proguard-rules.pro').write_text(Path('tool/proguard-rules.pro').read_text())
