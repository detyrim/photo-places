<div align="center">

# photo-places

**사진을 한 장도 열지 않고, 언제 어디서 찍었는지만 뽑는다.**

<p>
  <img src="https://img.shields.io/badge/iOS-26%2B-63702f?style=flat-square&labelColor=2e3320" alt="iOS 26 이상">
  <img src="https://img.shields.io/badge/인터넷-쓰지_않음-63702f?style=flat-square&labelColor=2e3320" alt="인터넷을 쓰지 않음">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-63702f?style=flat-square&labelColor=2e3320" alt="MIT"></a>
</p>

<img src="docs/screen.ko.png" width="280" alt="시험한 화면. 사진과 영상 4개 가운데 3개에 위치가 있다고 나온다">

<sub><a href="README.md">English</a></sub><br>
<sub><a href="#이럴-때-쓴다">이럴 때 쓴다</a> · <a href="#왜-만들었나">왜 만들었나</a> · <a href="#정한-규칙">정한 규칙</a> · <a href="#내-아이폰에-넣기">내 아이폰에 넣기</a> · <a href="#한계">한계</a></sub>

</div>

## 나오는 것

```csv
taken_at,lat,lon,file
2025-03-14T12:00:00Z,51.5055,-0.0754,photo-1
2025-03-20T18:30:00Z,51.5194,-0.127,photo-2
```

시각은 세계 표준시(UTC)다. `file`은 진짜 파일 이름이 아니라 앱이 붙인 이름표다. 위 두 줄은 지어낸 것이다.

## 이럴 때 쓴다

| 이런 것이 아쉽다면 | 이렇게 한다 |
|---|---|
| 가 본 곳을 지도에 그리고 싶은데 기록해 둔 것이 없다 | 사진에 남은 시각과 위치를 목록으로 뽑는다 |
| 사진이 아이클라우드에 있어 모두 내려받기 부담스럽다 | 사진을 내려받지 않고 아이폰에 있는 정보만 읽는다 |
| 다른 도구에 애플 비밀번호를 주기 싫다 | 비밀번호를 묻지 않는다. 내 아이폰 안에서 끝난다 |

## 왜 만들었나

가 본 곳을 지도에 그리고 싶었다. 답은 사진에 이미 있었지만 대부분 아이클라우드에 있었다. 시각과 위치만 있으면 되는데, 사진을 모두 내려받거나 남의 도구에 애플 비밀번호를 줘야 할까?

아이폰은 이 정보를 사진 그림과 따로 다룬다. 그래서 그 부분만 읽어 파일 하나에 적는 앱을 만들었다.

## 누가 무엇을 했나

**기획과 규칙, 결과 확인은 내가 했고, 코드는 AI 에이전트(Claude Code)가 썼다.**

## 정한 규칙

| 규칙 | 까닭 |
|---|---|
| 사진을 열지 않는다. 시각과 위치, 사진인지 영상인지만 읽는다 | 필요한 것은 그것뿐이다 |
| 인터넷을 쓰는 코드를 넣지 않는다 | 비행기 모드에서도 되고, 밖으로 나갈 길이 없다 |
| 사진을 고치거나 지우는 코드를 넣지 않는다 | 아이폰에는 읽기만 허용하는 사진 권한이 없어 전체 접근을 물어야 한다. 몇 장만 골라 허용해도 된다 |
| 목록은 아이폰 안에만 두고 백업에서 뺀다 | 위치 목록에는 집이 드러난다. 잠겨 있을 때는 읽을 수 없다 |
| 위치가 없는 사진은 개수만 센다 | 없는 위치를 짐작해 채우지 않는다 |
| 숨긴 사진과 남이 공유한 앨범은 읽지 않는다 | 보이려고 둔 것이 아니거나 내 기록이 아니다 |

코드는 [`App/PhotoPlacesApp.swift`](App/PhotoPlacesApp.swift) 파일 하나라서 직접 확인할 수 있다.

## 내 아이폰에 넣기

Xcode가 있는 맥과 iOS 26 이상의 아이폰이 필요하다. 앱스토어에는 없다.

1. `PhotoPlaces.xcodeproj`를 연다.
2. Signing & Capabilities에서 내 팀을 고르고, `com.example.photoplaces`를 나만의 이름으로 바꾼다.
3. 아이폰을 잇고 실행(Run)을 누른다.
4. 날짜를 고르고 **목록 만들기**를 누른다.

목록을 맥으로 가져온다.

```bash
xcrun devicectl device copy from --device "<내 아이폰>" \
  --domain-type appDataContainer --domain-identifier <앞에서 정한 이름> \
  --source Documents/list/places.csv --destination places.csv
```

이 파일을 보면 집이 어디인지 알 수 있다. 남에게 주기 전에 한 번 더 생각하고, 다 쓰면 앱을 지운다.

## 시험

```bash
./test.sh
```

임시 가상 아이폰을 만들어 지어낸 사진 여섯 장을 넣고 목록이 맞는지 본다. `exiftool`이 필요하다.

## 한계

- 진짜 아이폰은 내 것 한 대에서만 써 봤다. 사진과 영상 수천 개의 목록이 나왔다. 자동 시험은 가상 아이폰에서만 돈다.
- 원본이 아이클라우드에만 있을 때도 위치가 늘 있는지는 확인하지 못했다.
- 사진이 수만 장일 때 얼마나 걸리는지는 재지 않았다.
- 시험에는 사진만 들어 있다. 영상, 숨긴 사진, 공유 앨범은 아직 시험하지 않았다.
- 다른 시간대에서 찍은 사진이 빠지지 않도록, 고른 날짜의 앞뒤로 하루씩 더 읽는다.

## 함께 보기

| 저장소 | 하는 일 |
|---|---|
| [day-map](https://github.com/detyrim/day-map) | 하루 이동을 내 컴퓨터에서 지도로 본다 |
| [subway-gps-fix](https://github.com/detyrim/subway-gps-fix) | 지하철 구간의 GPS를 노선대로 잇는다 |
| [daylog-widget](https://github.com/detyrim/daylog-widget) | 아이폰 홈 화면에 내 숫자를 띄운다 |

## 고마운 곳

같은 정보로 가 본 나라를 칠하는 [ClayGlobe](https://github.com/haplollc/ClayGlobe)(MIT)를 읽고 방법을 떠올렸다.

## 라이선스

MIT다([LICENSE](LICENSE)).
