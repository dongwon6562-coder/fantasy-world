# 함께 다니는 동료

정이 든 콘라트, 루카, 이졸데 가운데 한 사람이 플레이어를 따라나선다. 바깥에서 가져온 것은 없고 활과 화살, 화살통, 도끼, 소리를 모두 계산으로 만들었다.

순서(`bv`는 `bpy`가 든 파이썬, `gv`는 numpy, scipy가 든 파이썬, `tts`는 Supertonic이 든 파이썬):

1. `gear.py`(bv): 활의 몸과 날개, 뿔활, 화살, 화살통, 나무꾼의 도끼, 사슴 가죽 신 → `game/company/models/gear.glb`. 시위는 게임에서 그린다
2. `sounds.py`(gv): 활 당기기와 놓기, 화살이 꽂히는 소리, 부싯돌 → `game/company/sounds`
3. 말소리: 글은 `game/people/talk/company/<사람>/<사람>.json`. `art/people/voice.py`(tts)에 `game/people/residents/<사람>.json`의 `voice`와 같은 목소리, PITCH, SPEED를 준다. 이미 만든 대사는 건너뛰므로 고친 줄은 `_mouth.json`에서 지우고 다시 돌린다

게임 쪽(`game/company`):

- `company.gd` 지금 누가 함께인지, 함께 싸운 횟수와 들은 이야기를 기억한다. 대화에서 고를 말(`co_`로 시작), 먼저 꺼내는 말, 헤어지기, 저장한 곳에서 이어 가기
- `companion.gd` 동료의 몸. 플레이어가 밟은 자리를 되밟아 따라오고, 싸우고, 불가에 앉는다. 사람마다의 무기와 솜씨는 `MAKE`. `events/guest.gd`를 이어받아 하루 일과를 대신한다
- `fighter.gd` 무기를 차고, 뽑고, 휘두르고, 막고, 쏘는 몸짓. 손이 갈 자리를 `PersonBody.grasp`에 적으면 팔이 따라온다
- `arrow.gd` 날아가는 화살, `campfire.gd` 모닥불과 짚자리(모형은 고블린 천막의 것)

몬스터는 `beasts/brute.gd`의 `_choose_prey`가 플레이어와 동료 가운데 노릴 상대를 고른다. 동료마다 눈을 끄는 정도(`lure`)가 달라 콘라트가 가장 많이 맞선다.

새 동료를 더하려면 `MAKE`에 한 줄, 대사와 목소리, `notebook/notes.gd`의 글이면 된다.

## 활과 사냥 (`game/hunt`)

- `company/stave.gd` 동료와 플레이어가 함께 쓰는 활. 시위를 당긴 만큼 날개가 휜다
- `bow.gd` 플레이어의 활: 꺼내기, 당기기, 겨누기, 숙이기. 두 손의 모양은 `art/people/player_arm.py`의 `draw`와 `grip`
- `shaft.gd` 날아가는 화살. 짐승, 사람, 몬스터, 도시 사람에게 맞고 땅과 나무에 박힌다. 사냥감은 `quarry` 그룹의 `pierced`로 응한다
- `herd.gd` 야생 사슴 두 무리의 하루, 길 찾기, 귀와 눈과 코, 달아나기, 손질하기. `deer.gd` 한 마리의 몸과 상처. 60m보다 멀면 몸 없이 자리와 발자국만 옮긴다
- `tracks.gd`, `tracks.gdshader` 발자국, 핏자국, 누운 자리 900개를 한 번에 그린다. 투명한 것은 나무 그림자를 받지 못하므로 볕은 빼고 하늘빛만 받게 했다
- `hunt_talk.gd` 이졸데의 활과 화살, 소피의 신을 두고 나누는 말
