# 스케줄관리 · Android

휴대폰 안에 일정과 촬영 사진을 저장하는 한국어 앱입니다. 주간 달력의 점은 일정이 있는 날을 표시합니다. 상단의 연월을 누르면 다른 날짜로 이동합니다. 돋보기로 전체 기간의 제목과 메모를 검색할 수 있습니다. 일정 항목을 누르면 수정하거나 삭제할 수 있습니다.

## 처음 APK 만들기

PC에 Flutter를 설치할 필요가 없습니다. ZIP 파일은 프로젝트 원본입니다.

1. ZIP을 풀고 [GitHub 새 저장소 만들기](https://github.com/new)에서 이름을 schedule_hj로 정합니다. 개인용이면 Private을 권장합니다. Add README를 켜고 Create repository를 누릅니다.
2. 저장소에서 Add file → Upload files를 엽니다. 압축을 푼 폴더 안의 lib, test, tool 폴더와 pubspec.yaml을 함께 끌어다 놓고 Commit changes를 누릅니다. 바깥 폴더째 올리지 마세요. README.md와 .gitignore도 원하시면 함께 올리세요.
3. Add file → Create new file에서 파일 이름에 아래 경로를 그대로 입력합니다.

       .github/workflows/android.yml

4. 압축을 푼 폴더 안의 .github → workflows → android.yml을 메모장으로 열고 내용 전체를 복사해 GitHub 편집기에 붙여 넣습니다. Commit changes를 누릅니다. 이미 해당 파일을 같은 위치에 올렸다면 3~4단계를 건너뜁니다.
5. Actions → Android APK에서 진행 상태를 확인합니다. 초록색 체크가 뜨면 해당 실행을 클릭하고 하단 Artifacts에서 schedule_hj-Android를 내려받습니다. 압축을 풀면 schedule_hj.apk가 나옵니다.
6. APK를 Android 휴대폰으로 옮겨 열고 설치합니다. 설치 권한이 필요한 경우 본인 저장소에서 직접 만든 APK인지 확인한 뒤 해당 파일 앱에만 허용합니다. 설치 후 권한은 다시 끌 수 있습니다.

이후 push할 때마다 실행됩니다. 같은 버전을 다시 만들려면 Actions → Android APK → Run workflow를 누릅니다. 실패한 경우 빨간색 단계의 오류 내용을 확인합니다. 비밀 키나 암호는 공유하지 마세요.

## 기존 일정을 유지하려면

기본 APK는 GitHub 실행 환경의 임시 디버그 키로 서명한 테스트용 release 빌드입니다. 다음 실행에서 키가 달라지면 기존 앱 위에 설치할 수 없습니다. **앱을 삭제하면 저장한 일정과 사진도 삭제됩니다.** 중요한 일정을 입력하기 전에 아래 방법으로 고정 키를 구성하세요.

Java JDK의 keytool이 있는 Windows PC에서 PowerShell을 열고 저장소 바깥의 안전한 개인 폴더에서 아래 명령을 한 번 실행합니다. Flutter는 필요 없습니다.

    keytool -genkeypair -keystore schedule.jks -storetype PKCS12 -alias schedule -keyalg RSA -keysize 3072 -validity 10000
    [Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path .\schedule.jks).Path)) | Set-Clipboard

GitHub 저장소 Settings → Secrets and variables → Actions → New repository secret에서 아래 두 값을 각각 등록합니다.

- ANDROID_KEYSTORE_BASE64에 클립보드 내용을 붙여 넣습니다.
- ANDROID_KEY_PASSWORD에 생성 시 설정한 암호를 넣습니다.

등록 후 클립보드를 지우고 키 파일과 암호를 안전하게 별도 보관하세요. 키는 저장소에 올리지 마세요. 신뢰할 수 있는 사람에게만 저장소 쓰기 권한을 주세요. 이후 같은 키를 유지하고 Actions를 다시 실행하세요.

## 기능 및 점검

- 앱 표시 이름은 스케줄관리, 프로젝트는 schedule_hj입니다. 조직 com.ym은 Kotlin 네임스페이스 생성에 사용하고 설치 ID는 com.hagio.schedule_hj로 지정했습니다.
- GitHub Actions가 최신 stable Flutter의 Android 템플릿을 생성합니다. tool/configure.py가 Manifest와 Gradle, S 아이콘 및 ProGuard 규칙을 적용합니다. WorkManager는 사용하지 않습니다.
- 사진은 시스템 카메라 앱에 촬영을 요청합니다. 직접 카메라에 접근하지 않아 CAMERA 권한을 요청하지 않습니다. 따로 사진첩이나 전체 저장소 권한도 요구하지 않습니다. 일정마다 사진 한 장을 첨부할 수 있습니다.
- 알림 선택 시 알림 권한을 요청합니다. 재부팅 시 예약 복원을 위해 RECEIVE_BOOT_COMPLETED를 사용합니다. 절전 모드에서는 알림이 지연될 수 있습니다. 알림 권한을 거부했다면 휴대폰 설정에서 허용한 뒤 일정을 다시 저장하세요.
- 일정과 첨부 파일은 앱 전용 공간에 보관합니다. 별도 서버 동기화나 내보내기 기능은 없습니다.
- 첫 설치 후 15분 뒤 시험용 일정을 만들고 10분 전 알림과 사진을 설정하세요. 앱을 다시 열어 저장 여부를 확인하고 알림 수신, 수정, 검색, 삭제를 확인하세요.
