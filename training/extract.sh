#!/bin/zsh
# videos/ 안의 동영상에서 1초에 3장씩 사진을 잘라 frames/ 에 넣는다 (긴 쪽 640px).
# 이미 자른 동영상은 건너뜀. 사용: ./extract.sh
cd "${0:A:h}"
for v in videos/*.(mov|MOV|mp4|MP4)(N); do
  name="${${v:t}:r}"
  existing=(frames/"$name"_*.jpg(N))
  if (( $#existing )); then echo "건너뜀: $name"; continue; fi
  ffmpeg -loglevel error -i "$v" -vf "fps=3,scale='if(gt(iw,ih),640,-2)':'if(gt(iw,ih),-2,640)'" -q:v 3 frames/"$name"_%04d.jpg
  echo "$name: $(ls frames/"$name"_*.jpg | wc -l | tr -d ' ')장"
done
echo "전체: $(ls frames/*.jpg 2>/dev/null | wc -l | tr -d ' ')장"
