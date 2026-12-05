# 변기 안쪽 찾기 모델 (ToiletBowl)

1. 폰으로 찍은 변기 동영상을 `videos/`에 넣는다. 파일 이름은 `장소_번호` 로 한다(예: `강남역_1.mov`, `집_2.mov`). 검증은 장소 단위로 나뉜다.
2. `./extract.sh` 를 실행하면 1초에 3장씩 사진이 `frames/`에 생긴다.
3. `python3 label.py` 를 실행하면 브라우저가 열린다. 변기 안쪽(물 고인 구멍 + 안쪽 벽, 테두리 시트 바로 안쪽까지)에 상자를 그린다.
   - `→` 또는 `Space`: 저장하고 다음 사진으로 간다. 그린 상자가 다음 사진에 그대로 이어지니 조금씩만 고치면 된다.
   - `X`: 변기 안쪽이 안 보이는 사진(뚜껑 닫힘, 흔들림)을 건너뛴다.
4. `swift train.swift` 를 실행한다(반복 2000번, 몇 분 걸림). 검증 정답률은 학습에 안 쓴 동영상으로 잰 값이다.
5. `ToiletBowl.mlmodel` 을 `../ToiletSafe/` 에 복사하고 `xcodegen generate` 후 빌드한다.
   - 앱은 ToiletBowl 이 들어 있으면 그 상자를 그대로 가림 영역으로 쓰고, 없으면 YOLOv3Tiny 를 쓴다.
   - 관련 코드: `CameraModel.usesBowlModel`, `CameraModel.maskRect`.
