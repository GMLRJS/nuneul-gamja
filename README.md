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

> 만들면서 내린 기술 결정과 문제 해결 과정은 [눈을감자 기술 결정 정리](https://indigo-comte-2bb.notion.site/42c8b946e39881afb6e2fd02745bf9b6)에 따로 정리했습니다.

## 만화로 보는 눈을감자

<p align="center"><img src="docs/comic/comic.gif" width="360" alt="소개 만화 (1.5초마다 다음 장으로 넘어갑니다)"></p>

## 하는 일

칸 문을 열기 전에 폰 화면만 보면 됩니다. 변기 안쪽은 처음부터 무지개 무늬로 가려져 있고, 깨끗할 때만 알려 줍니다.

| 결과 | 뜻 |
|---|---|
| **SAFE** | 깨끗합니다. "안쪽 보기"를 누르면 가림막이 걷힙니다 |
| **CAUTION** | 애매합니다. 이유를 알려 주고, 어두우면 플래시를 켭니다. 3초가 지나도 애매하면 WARNING |
| **WARNING!!!!!!!!** | 뚜껑을 닫고 물부터 내리십시오 |

그 밖에

- **소리**: 물소리, 노크 대신 헛기침 소리 (실제 녹음, CC0)
- **읽을거리**: 집에서 괜히 정독하던 샴푸·린스 뒷면을 읽는 화면
- **게임 3개**
  - 칸 고르기: 칸 문 중 하나를 골라 엽니다. 깨끗하면 SAFE, 테러 칸이면 끝납니다. 파리·냄새·휴지 단서가 있지만 가짜도 섞여 있습니다.
  - 노크 대답: 밖에서 두드린 박자를 그대로 따라 두드립니다. 틀리거나 늦으면 문이 열립니다.
  - 명사수: 소변기 안 파리를 시간 안에 다 맞힙니다. 단계마다 파리가 늘고, 너무 빨리 움직이면 나한테 튀어서 끝납니다.

## 판단 방식

1. **찾기**: 직접 학습한 Core ML 모델(ToiletBowl)로 카메라 화면에서 변기 안쪽을 찾습니다. 이 모델이 앱에 없으면 Apple이 제공하는 YOLOv3 Tiny로 변기 전체(COCO `toilet`)를 찾습니다. 못 찾으면 화면 가운데를 가립니다.
2. **가리기**: 찾은 변기 안쪽에 맞춰 무지개 타원 가림막을 그립니다. YOLOv3 Tiny를 쓸 때는 상자의 아래쪽을 안쪽으로 봅니다.
3. **판정**: 가려진 안쪽 가운데 영역의 색을 분석해서 갈색·노란색 비율로 판정합니다. 기준값은 `Check/Tuning.swift`에 모여 있습니다.

화면에 보이는 영상은 폰 안에서만 처리하고 저장하거나 보내지 않습니다.

## 겪은 문제와 해결

### 1. “더러운 변기 찾기”는 틀리면 큰일입니다
- **문제**: 처음 생각은 “더러우면 경고”였는데, 이러면 판정이 한 번만 틀려도 사용자가 그대로 보게 됩니다.
- **해결**: 방향을 뒤집었습니다. **처음부터 무조건 가려 두고, 깨끗하다고 확신할 때만** SAFE로 걷습니다. 틀려도 “괜히 가려진 것”으로 끝나게 했습니다.

### 2. 한 프레임 판정이 계속 깜빡였습니다
- **문제**: 조명, 손떨림, 그림자 때문에 프레임마다 SAFE와 WARNING이 오갔습니다.
- **해결**: 판정을 프레임마다 내지 않고 최근 결과를 모아서 냅니다 (`Check/VerdictJudge.swift`).
  - SAFE: 최근 **8번 연속** 깨끗할 때만
  - WARNING: 최근 판정 중 **3번 이상** “뭔가 있음”
  - 그 사이는 **CAUTION**으로 먼저 안내하고, 3초가 넘으면 WARNING
  - 변기를 잠깐 놓쳐도 15프레임 동안은 마지막 위치를 유지해서 가림막이 튀지 않게 함

### 3. CAUTION이 왜 떴는지 몰랐습니다
- **문제**: 애매하다는 표시만 있으면 사용자는 뭘 해야 할지 모릅니다.
- **해결**: 이유를 나눠서 알려 줍니다. 너무 어두움(→ 플래시 자동 켜기), 너무 가까움(상자가 화면의 92% 넘음), 흔들림(상자 중심이 프레임마다 5% 넘게 이동), 뚜껑 닫힘(밝기 편차가 작은 평평한 판).

### 4. 변기 위치를 직접 학습시킬 데이터가 없었습니다
- **해결**: 처음에는 새로 학습하지 않고, Apple이 공개한 **YOLOv3 Tiny** Core ML 모델의 COCO `toilet` 클래스를 썼습니다. 위에서 내려다보는 각도라 상자 전체가 아니라 **상자 아래쪽 타원**을 안쪽으로 보고 가렸습니다. 못 찾으면 화면 가운데를 가려서 “안 가려지는” 경우를 없앴습니다. 그 뒤에 직접 찍은 사진으로 변기 안쪽만 찾는 모델(ToiletBowl)을 학습해 바꿨고, 학습 도구는 [`training/`](training/)에 있습니다.

### 5. 합성한 물소리가 너무 티 났습니다
- **문제**: 처음엔 맥의 `say` 명령과 합성음으로 소리를 만들려 했는데, `say`는 원하는 형식으로 파일 저장이 안 되고 합성 물소리는 어색했습니다.
- **해결**: 출처 표기 없이 앱에 넣을 수 있는 **CC0 실제 녹음**으로 바꾸고, 출처는 `SOUND_CREDITS.txt`에 적었습니다. 물소리는 공중화장실 소음에 묻히지 않게 음량을 키웠습니다.

## 구조

```
ToiletSafe/
├── ToiletSafe/
│   ├── ToiletSafeApp.swift    # 시작과 탭
│   ├── LaunchOptions.swift    # 스크린샷·시험용 실행 옵션
│   ├── Check/                 # 확인 탭
│   │   ├── CameraModel.swift    # 카메라를 켜고 프레임마다 아래를 차례로 부름
│   │   ├── ToiletFinder.swift   # 변기 찾기 (Core ML)
│   │   ├── ToiletTracker.swift  # 찾은 위치를 부드럽게 잇기
│   │   ├── BowlAnalyzer.swift   # 한 프레임의 색 보기
│   │   ├── VerdictJudge.swift   # 여러 프레임을 모아 판정
│   │   ├── Tuning.swift         # 판정 기준값
│   │   └── CheckView.swift …    # 가림막과 SAFE/CAUTION/WARNING 화면
│   ├── Games/                 # 칸 고르기, 노크 대답, 명사수 (규칙과 화면을 나눔)
│   ├── Read/                  # 제품 뒷면 읽을거리
│   └── Sound/                 # 물소리·헛기침
├── training/                  # 변기 안쪽 모델 학습 도구
├── icon/                      # 앱 아이콘 만드는 스크립트
├── appstore/                  # 앱스토어 문구, 스크린샷, 개인정보처리방침
├── SOUND_CREDITS.txt          # 소리 출처
└── project.yml                # XcodeGen 설정
```

## 빌드

```bash
brew install xcodegen
xcodegen generate
open ToiletSafe.xcodeproj
```

`project.yml`의 팀 ID를 본인 것으로 바꾼 뒤 실기기로 실행하십시오. 카메라가 필요해서 시뮬레이터에서는 동작하지 않습니다.
