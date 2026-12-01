# 에셋 출처와 라이선스

이 애드온의 그림과 글꼴은 모두 외부에서 무료로 공개된 에셋입니다. 월드 오브 워크래프트 클라이언트의 모델·아이콘·UI 그림은 쓰지 않습니다.
(효과음만 게임에 들어 있는 기본 UI 효과음을 재생합니다.)

원본을 `tools/build_assets.py` 로 잘라 묶어 `AzerothIdle/Assets/` 에 넣었고, 일부는 색을 입히거나 크기를 바꿔 씁니다.
아래 라이선스는 2026-12-01 에 각 배포 페이지에서 확인한 내용입니다.

## 캐릭터 · 몬스터 · 동료 스프라이트

모두 **LuizMelo** 작, **CC0 (Creative Commons Zero)** — 배포 페이지: https://luizmelo.itch.io

| 팩 | 쓰는 곳 |
| --- | --- |
| Hero Knight 2 | 영웅(모험가) |
| Fantasy Warrior | 영웅(전사) |
| Huntress 2 | 영웅(사냥꾼), 화살 |
| Wizard Pack | 영웅(마법사) |
| Monsters Creatures Fantasy | 고블린, 버섯 괴물, 해골, 떠다니는 눈 |
| Monsters Creatures Fantasy 2 | 슬라임, 쥐, 박쥐, 미믹, 보물 상자 |
| Medieval Warrior Pack 2 / 3 | 도적, 약탈자 |
| Martial Hero | 검객(에드윈 밴클리프 등) |
| Evil Wizard / Evil Wizard 2 / Evil Wizard 3 | 마법사형 보스, 마법 구체 효과 |
| Fire Worm | 벌레형 몬스터·보스, 화염구 효과 |
| Medieval King Pack 2 | 왕 보스 |
| Hero Knight | 기사 보스 |
| Pet Cats Pack / Pet Dogs Pack | 동료, 탈것 |
| Tiny Platformer - Hills Asset Pack | 지면 타일 |

## 효과

| 에셋 | 작가 | 라이선스 | 출처 |
| --- | --- | --- | --- |
| Free Pixel Effects Pack | CodeManu | 퍼블릭 도메인 | https://codemanu.itch.io/pixelart-effect-pack |

## UI

| 에셋 | 작가 | 라이선스 | 출처 |
| --- | --- | --- | --- |
| UI Pack - Adventure | Kenney | CC0 | https://kenney.nl/assets/ui-pack-adventure |

그림자·빛무리 같은 단순 도형은 빌드 스크립트가 직접 그립니다.

## 아이콘

| 에셋 | 작가 | 라이선스 | 출처 |
| --- | --- | --- | --- |
| 496 pixel art icons for medieval/fantasy RPG | Henrique Lazarini (7Soul1) | CC0 | https://opengameart.org/content/496-pixel-art-icons-for-medievalfantasy-rpg |

동료·탈것·직업 아이콘은 위 스프라이트에서 만들었습니다.

## 배경

| 에셋 | 작가 | 라이선스 | 출처 |
| --- | --- | --- | --- |
| Forest Background | ansimuz | CC0 | https://opengameart.org/content/forest-background |
| Mountain at Dusk Background | ansimuz | CC0 | https://opengameart.org/content/mountain-at-dusk-background |

## 글꼴

| 에셋 | 저작권자 | 라이선스 | 출처 |
| --- | --- | --- | --- |
| 주아체 (Jua) | The Jua Project Authors | SIL Open Font License 1.1 | https://github.com/google/fonts/tree/main/ofl/jua |

라이선스 전문은 `AzerothIdle/Assets/Fonts/OFL.txt` 에 있습니다.

## 에셋 다시 만들기

위 팩들의 압축을 한 폴더에 풀고 다음을 실행하면 `AzerothIdle/Assets/` 와 `AzerothIdle/Data/Assets.lua` 가 다시 만들어집니다.
폴더 이름은 `tools/build_assets.py` 위쪽의 경로와 맞아야 합니다.

```bash
python3 tools/build_assets.py <압축을 푼 폴더> <글꼴 폴더>
```
