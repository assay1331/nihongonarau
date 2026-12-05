# iPhone 앱 (일본어 읽기)

웹 버전과 같은 디자인의 iPhone 앱입니다.

- **글자 인식**: Apple Vision (휴대폰 안에서 처리, 무료, 글자 위치 정확)
- **단어 나누기 · 히라가나**: iOS 기본 형태소 분석 (무료)
- **뜻 · 한자 · 예문**: 단어를 눌렀을 때만 Claude에게 물어봄 (Cloudflare Worker 경유)
- **최근 기록**: 휴대폰 안에 저장 (최대 30개)

Mac 없이 **GitHub Actions(클라우드 Mac)** 가 빌드해서 **TestFlight**로 올립니다.

## 처음 한 번만 하는 설정 (iPhone Safari로 가능)

1. **Apple Developer Program 가입** — https://developer.apple.com/programs/enroll/ (연 99달러, 승인까지 보통 1~2일)
2. **팀 ID 확인** — https://developer.apple.com/account → Membership details → *Team ID* (10자리)
3. **번들 ID 등록** — https://developer.apple.com/account/resources/identifiers/list → `+` → App IDs → App
   - Description: `Nihongonarau`
   - Bundle ID: Explicit, `com.assay1331.nihongonarau`
4. **App Store Connect에 앱 만들기** — https://appstoreconnect.apple.com/apps → `+` → 신규 앱
   - 플랫폼 iOS, 이름 `일본어 읽기`(다른 앱과 겹치면 바꾸기), 언어 한국어
   - 번들 ID: 3번에서 만든 것, SKU: `nihongonarau`
5. **API 키 만들기** — App Store Connect → 사용자 및 액세스 → 통합 → App Store Connect API → 팀 키 `+`
   - 이름 `github`, 액세스 **관리(Admin)** ← 인증서를 자동으로 만들려면 Admin이 필요합니다
   - 만든 뒤 **Issuer ID**와 **키 ID**를 적어 두고, **API 키 다운로드**(.p8, 한 번만 받을 수 있음)
6. **GitHub에 비밀 값 넣기** — https://github.com/assay1331/nihongonarau/settings/secrets/actions → New repository secret
   | 이름 | 값 |
   |---|---|
   | `APPLE_TEAM_ID` | 2번의 팀 ID |
   | `ASC_ISSUER_ID` | 5번의 Issuer ID |
   | `ASC_KEY_ID` | 5번의 키 ID |
   | `ASC_KEY_P8` | .p8 파일 내용 전체 (`-----BEGIN PRIVATE KEY-----` 부터 끝까지) |

## 빌드하기

https://github.com/assay1331/nihongonarau/actions → **iOS TestFlight** → **Run workflow**

15~20분 뒤 App Store Connect → 앱 → TestFlight에 빌드가 나타납니다.
iPhone에 **TestFlight** 앱을 설치하고, App Store Connect의 TestFlight → 내부 테스트에 내 계정을 추가하면 설치할 수 있습니다.

`ios/` 폴더를 고쳐서 올릴 때마다 자동으로 새 빌드가 만들어집니다.
