# Item Stat Weights

Item Stat Weights adds a compact item score to gear tooltips in **World of Warcraft: Forever**. Choose the build you want to gear for and compare upgrades even while playing another specialization.

![An item tooltip with the Stat Weights score and a green upgrade difference](docs/item-tooltip.png)

## Development status and comparison warnings

Item Stat Weights is in active development.

- **Hit rating:** We are still validating weights below and above hit caps. Upgrade scores can be inaccurate when items give different amounts of hit rating. For now, compare items with the same hit rating, including items that both give none.
- **Weapons:** Please avoid using the addon to compare weapons for now. Some weapon weights are missing or applied to the wrong slot. This includes base weapon speed, main-hand versus off-hand DPS, and melee versus ranged weapon contributions.

## Install

1. Download the repository with **Code → Download ZIP** and extract it.
2. Copy the inner **ItemStatWeights** folder into `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart WoW and enable **item stat weights** in the AddOns list.

## Choose a weight profile

On first login with a new character profile, choose a specialization from the cards. It starts with the **Single Boss · 3 Minutes** weights. The first-run notice also explains that hit weights near caps are still being validated. Comparisons are most reliable when both items have equal hit or neither has hit.

- Type **`/isw`** to open Settings. Click the profile button at the top to pick a specialization, boss count, and duration. The minimap button's right-click menu offers the same choices.
- Built-in profiles cover the nine Forever classes, with **one boss or three bosses** and **1, 2, or 3 minutes**. Paladins can choose Retribution or Classic Retribution. The selected profile stays active when you change talents.
- Tooltip defaults are yellow score text, inline placement, and whole numbers. Settings let you choose white or yellow, inline or bottom placement, and zero, one, or two decimal places. You can hide the minimap button and still use `/isw`. **Shift + left-drag** moves the button around the minimap when it is on the map itself.

- Protection Paladin, Protection Warrior, and Feral Tank also let you choose **Threat**, **Mitigation**, or **Balanced** before picking the fight. These modes use SixtySim's corresponding tank benchmarks.
- The minimap menu prefers opening submenus to the left where there is room.

## Add your own weights

Open **`/isw` → Add custom weights**, name the profile, enter weights per stat point, and select **Save and use**. Blank fields count as zero. You can save multiple profiles. Each one appears directly in the profile menu without a boss count or duration. Select a custom profile and click **Delete selected** to remove it. Profiles and settings are saved per character.

![The custom weight editor with a profile name and fields for individual stats](docs/custom-weights.png)

## Data source and scoring

The bundled presets use [SixtySim's WoW Forever level 60 guides](https://sixtysim.com/guides/) and their pre-raid benchmarks published on November 28, 2026. The addon uses the matching Alliance or Horde table. Read the [SixtySim methodology](https://sixtysim.com/method/) for the assumptions behind the benchmarks. This project is independent of SixtySim and Blizzard.

Scores are weighted sums of item stats available to the addon. Weapon scores include base swing speed where the active preset has a corresponding SixtySim weight. The colored number in parentheses compares the item with equipped gear. For rings and trinkets, it shows the better of the two possible swaps. Scores do not simulate procs, on-use abilities, set bonuses, or the rest of your loadout. Compare scores using the same profile.

## Hit and expertise caps

Pick your hit and expertise bands from the profile menu. The first band is the default. In `/isw`, enable **Automatically select hit and expertise bands** to use the current character sheet. Auto mode scores each item against the gear outside its replacement slot, so only the part of the item's rating that fits below a cap gets the corresponding weight. The tooltip total and comparison use the same slot baseline. Auto mode reads the currently active character stats even if you selected another build's weights.

### Validation status

The bundled SixtySim tables describe marginal stat gains at each benchmark's gear and talents. Where a benchmark lacks a separate pre-cap hit value, the addon uses estimates from its available weights. Expertise uses the benchmark's weight and a two-stage approximation for tanks attacking from the front. Results have yet to be checked across every class, build, and encounter.

One spot check used [SixtySim's Horde Classic Retribution setup](https://sixtysim.com/build/retribution_classic/?mode=edit&fight=bench3), one boss for three minutes, with 10,000 iterations per condition:

| Condition | DPS |
| --- | ---: |
| 7% hit | 956.6 |
| 7% hit and +10 Strength | 961.6 |
| 8% hit | 971.4 |
| 9% hit | 973.2 |

The observed **7% to 8%** gain corresponds to about **29.6 Strength per +1 percentage point of hit**, compared with the previous estimate of **6.11** for this profile. The **8% to 9%** gain corresponds to about **3.6 Strength**, close to SixtySim's **3.05** given the trial's noise. The addon uses the measured pre-cap value for the Horde Classic Retribution, single-boss, three-minute profile. Other pre-cap values still use estimates where separate measurements are unavailable.

## Planned scoring improvements

- Compare one-hand weapons that can go in either hand against both slots when dual wielding. Score the off-hand option with the off-hand DPS weight and show the slot used for the comparison.
- Validate base ranged weapon speed by hunter build at equal weapon DPS, then add a speed weight where the measurements support it.

## 한국어 안내

### 비교 시 주의사항

Item Stat Weights는 계속 개발 중입니다. 적중 캡 전후 가중치를 검증하고 있으므로, 당분간 적중도가 같거나 둘 다 적중도가 없는 장비끼리 비교해 주세요. 무기 기본 공속, 주무기·보조무기 DPS, 근접·원거리 무기의 점수 반영에 미완성 항목이 있으므로 **현재는 이 애드온으로 무기를 비교하지 말아 주세요.**

**`/isw`**로 설정을 열고 사용할 특성, 보스 수, 전투 시간을 선택할 수 있어요. 기본 가중치는 **SixtySim**의 포에버 60레벨 벤치마크를 사용합니다. **사용자 지정 가중치 추가**에서 이름과 가중치를 입력하면 나만의 프로필을 여러 개 만들어 쓸 수 있어요. 미니맵 버튼을 숨겨도 `/isw`는 계속 사용할 수 있습니다.

**적중·숙련**은 특성별로 구간을 고를 수 있습니다. 설정에서 자동 선택을 켜면 현재 캐릭터 능력치를 기준으로 장비 교체 시 캡을 넘는 부분을 나눠 계산합니다. 보호 성기사, 보호 전사, 야성 탱커는 **위협 / 피해 경감 / 균형**도 선택할 수 있습니다.

현재 캡 보정에는 추정값이 포함됩니다. 호드 클래식 징벌 단일 보스 3분 테스트에서 적중 7→8%는 힘 약 29.6점에 해당했고, 이전 추정값은 6.11점이었으며, 해당 호드 프리셋에는 실측값을 반영했습니다. 8→9% 결과는 SixtySim 원본과 비슷했으며, 다른 특성과 숙련 구간은 추가 검증이 필요합니다.