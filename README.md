<p align="center">
  <img src="icon/icon.png" width="120" alt="눈을감자 아이콘">
</p>

<h1 align="center">눈을감자</h1>

<p align="center">
  공중화장실 칸 문을 열 때, 보고 싶지 않은 건 미리 가려 주는 아이폰 앱
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-black?logo=apple">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white">
  <img src="https://img.shields.io/badge/Core%20ML-YOLOv3%20Tiny-34C759">
  <img src="https://img.shields.io/badge/Vision-AVFoundation-555">
</p>

---

> 만들면서 내린 기술 결정과 문제 해결 과정은 [눈을감자 기술 결정 정리](https://indigo-comte-2bb.notion.site/42c8b946e39881afb6e2fd02745bf9b6)에 따로 정리했어요.

## 만화로 보는 눈을감자

<p align="center"><img src="docs/comic/comic.gif" width="360" alt="소개 만화 (2.5초마다 다음 장으로 넘어가요)"></p>

<details>
<summary>한 장씩 크게 보기</summary>

<table>
  <tr><td width="33%"><img src="docs/comic/01.png" alt="소개 만화 1/10"></td><td width="33%"><img src="docs/comic/02.png" alt="소개 만화 2/10"></td><td width="33%"><img src="docs/comic/03.png" alt="소개 만화 3/10"></td></tr>
  <tr><td width="33%"><img src="docs/comic/04.png" alt="소개 만화 4/10"></td><td width="33%"><img src="docs/comic/05.png" alt="소개 만화 5/10"></td><td width="33%"><img src="docs/comic/06.png" alt="소개 만화 6/10"></td></tr>
  <tr><td width="33%"><img src="docs/comic/07.png" alt="소개 만화 7/10"></td><td width="33%"><img src="docs/comic/08.png" alt="소개 만화 8/10"></td><td width="33%"><img src="docs/comic/09.png" alt="소개 만화 9/10"></td></tr>
  <tr><td width="33%"><img src="docs/comic/10.png" alt="소개 만화 10/10"></td></tr>
</table>

</details>

## 무엇을 하나요

칸 문을 열기 전에 폰 화면만 보세요. 변기 안쪽은 처음부터 무지개 무늬로 가려져 있고, 깨끗할 때만 알려 줘요.

| 결과 | 뜻 |
|---|---|
| **SAFE** | 깨끗해요. "안쪽 보기"를 누르면 가림막이 걷혀요 |
| **CAUTION** | 애매해요. 이유를 알려 주고, 어두우면 플래시를 켜요. 3초가 지나도 애매하면 WARNING |
| **WARNING!!!!!!!!** | 뚜껑을 닫고 물부터 내리세요 |

그 밖에

- **소리**: 물소리, 노크 대신 헛기침 소리 (실제 녹음, CC0)
- **읽을거리**: 공중화장실엔 샴푸가 없어서, 집에서 괜히 정독하던 샴푸·린스 뒷면을 읽는 화면

## 어떻게 판단하나요

1. **찾기**: Apple이 제공하는 Core ML 모델(YOLOv3 Tiny)로 카메라 화면에서 변기(COCO `toilet`)를 찾아요. 못 찾으면 화면 가운데를 가려요.
2. **가리기**: 찾은 상자의 아래쪽에 맞춰 무지개 타원 가림막을 그려요. 변기 테두리는 보이고 안쪽만 가려져요.
3. **판정**: 가려진 안쪽 가운데 영역의 색을 분석해서 갈색·노란색 비율로 판정해요. 기준값은 `CameraModel.swift`의 `Tuning`에 모여 있어요.

화면에 보이는 영상은 폰 안에서만 처리하고 저장하거나 보내지 않아요.

## 겪은 문제와 해결

### 1. “더러운 변기 찾기”는 틀리면 큰일이에요
- **문제**: 처음 생각은 “더러우면 경고”였는데, 이러면 판정이 한 번만 틀려도 사용자가 그대로 보게 돼요.
- **해결**: 방향을 뒤집었어요. **처음부터 무조건 가려 두고, 깨끗하다고 확신할 때만** SAFE로 걷어요. 틀려도 “괜히 가려진 것”으로 끝나게 했어요.

### 2. 한 프레임 판정이 계속 깜빡였어요
- **문제**: 조명, 손떨림, 그림자 때문에 프레임마다 SAFE와 WARNING이 오갔어요.
- **해결**: 판정을 프레임마다 내지 않고 최근 결과를 모아서 내요 (`CameraModel.swift`의 `Tuning`).
  - SAFE: 최근 **8번 연속** 깨끗할 때만
  - WARNING: 최근 판정 중 **3번 이상** “뭔가 있음”
  - 그 사이는 **CAUTION**으로 먼저 안내하고, 3초가 넘으면 WARNING
  - 변기를 잠깐 놓쳐도 15프레임 동안은 마지막 위치를 유지해서 가림막이 튀지 않게 함

### 3. CAUTION이 왜 떴는지 몰랐어요
- **문제**: 애매하다는 표시만 있으면 사용자는 뭘 해야 할지 몰라요.
- **해결**: 이유를 나눠서 알려 줘요. 너무 어두움(→ 플래시 자동 켜기), 너무 가까움(상자가 화면의 92% 넘음), 흔들림(상자 중심이 프레임마다 5% 넘게 이동), 뚜껑 닫힘(밝기 편차가 작은 평평한 판).

### 4. 변기 위치를 직접 학습시킬 데이터가 없었어요
- **해결**: 새로 학습하지 않고, Apple이 공개한 **YOLOv3 Tiny** Core ML 모델의 COCO `toilet` 클래스를 썼어요. 위에서 내려다보는 각도라 상자 전체가 아니라 **상자 아래쪽 타원**을 안쪽으로 보고 가렸어요. 못 찾으면 화면 가운데를 가려서 “안 가려지는” 경우를 없앴어요.

### 5. 합성한 물소리가 너무 티 났어요
- **문제**: 처음엔 맥의 `say` 명령과 합성음으로 소리를 만들려 했는데, `say`는 원하는 형식으로 파일 저장이 안 되고 합성 물소리는 어색했어요.
- **해결**: 출처 표기 없이 앱에 넣을 수 있는 **CC0 실제 녹음**으로 바꾸고, 출처는 `SOUND_CREDITS.txt`에 적었어요. 물소리는 공중화장실 소음에 묻히지 않게 음량을 키웠어요.

## 구조

```
ToiletSafe/
├── ToiletSafe/
│   ├── CameraModel.swift   # 카메라, 변기 찾기, 색 판정
│   ├── CheckView.swift     # 가림막과 SAFE/CAUTION/WARNING 화면
│   ├── SoundView.swift     # 물소리·헛기침
│   └── ReadView.swift      # 제품 뒷면 읽을거리
├── icon/                   # 앱 아이콘 만드는 스크립트
├── SOUND_CREDITS.txt       # 소리 출처
└── project.yml             # XcodeGen 설정
```

## 빌드

```bash
brew install xcodegen
xcodegen generate
open ToiletSafe.xcodeproj
```

`project.yml`의 팀 ID를 본인 것으로 바꾼 뒤 실기기로 실행하세요. 카메라가 필요해서 시뮬레이터에서는 동작하지 않아요.
