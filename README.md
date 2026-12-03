# Item Stat Weights

Item Stat Weights adds a compact item score to gear tooltips in **World of Warcraft: Forever**. Choose the build you want to gear for and compare upgrades even while playing another specialization. The addon runs independently of Polestar.

![An item tooltip with the Stat Weights score and a green upgrade difference](docs/item-tooltip.png)

## Install

1. Download the repository with **Code → Download ZIP** and extract it.
2. Copy the inner **ItemStatWeights** folder into `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart WoW and enable **item stat weights** in the AddOns list.

## Choose a weight profile

- Type **`/isw`** to open Settings. Click the profile button at the top to pick a specialization, boss count, and duration. The minimap button's right-click menu offers the same choices.
- Built-in profiles cover the nine Forever classes, with **one boss or three bosses** and **1, 2, or 3 minutes**. Paladins can choose Retribution or Classic Retribution. The selected profile stays active when you change talents.
- Settings let you choose white or yellow score text, inline or bottom placement, and zero, one, or two decimal places. You can hide the minimap button and still use `/isw`. **Shift + left-drag** moves the button around the minimap when it is on the map itself.

## Add your own weights

Open **`/isw` → Add custom weights**, name the profile, enter weights per stat point, and select **Save and use**. Blank fields count as zero. You can save multiple profiles. Each one appears directly in the profile menu without a boss count or duration. Select a custom profile and click **Delete selected** to remove it. Profiles and settings are saved per character.

![The custom weight editor with a profile name and fields for individual stats](docs/custom-weights.png)

## Data source and scoring

The bundled presets use [SixtySim's WoW Forever level 60 guides](https://sixtysim.com/guides/) and their pre-raid benchmarks published on November 28, 2026. The addon uses the matching Alliance or Horde table. Read the [SixtySim methodology](https://sixtysim.com/method/) for the assumptions behind the benchmarks. This project is independent of SixtySim and Blizzard.

Scores are weighted sums of item stats available to the addon. The colored number in parentheses compares the item with equipped gear. For rings and trinkets, it uses the lower-scoring equipped slot. Scores do not simulate procs, on-use abilities, set bonuses, or the rest of your loadout. Compare scores using the same profile.

## 한국어 안내

**`/isw`**로 설정을 열고 사용할 특성, 보스 수, 전투 시간을 선택할 수 있어요. 기본 가중치는 **SixtySim**의 포에버 60레벨 벤치마크를 사용합니다. **사용자 지정 가중치 추가**에서 이름과 가중치를 입력하면 나만의 프로필을 여러 개 만들어 쓸 수 있어요. 미니맵 버튼을 숨겨도 `/isw`는 계속 사용할 수 있습니다.
