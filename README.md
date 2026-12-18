# BayzUI - Professions (`BayzUI-Professions`)

## CurseForge

- **Project ID / 프로젝트 ID:** `1729781`
- **Project page / 프로젝트 페이지:** [BayzUI-Professions](https://www.curseforge.com/wow/addons/allprofessionrecipes)

**[한국어](#한국어) · [English](#english)**

WoW Forever (`Interface: 16001`) · `/bzpr`

---

## 한국어

### 개요

**12개 전문 기술, 2,232개 제조법**(야영 제조법 포함)의 재료 · 필요 숙련도 · 배우는 곳을 보여 주는 도감입니다. 전문 기술 창 옆에 **배우지 않은 전문 기술 탭**과 **안 배운 제조법 탭**을 붙여 주고, 전문 기술이 하나도 없어도 `/bzpr`로 단독 창을 열어 볼 수 있습니다. 가방 아이템을 보조키 + 클릭 한 번으로 마력 추출 · 자물쇠 따기 · 두루마리 해독하는 기능도 있습니다.

전문 기술: 연금술 · 대장기술 · 마법부여 · 기계공학 · 가죽세공 · 재봉술 · 채광(제련) · 요리 · 응급치료 · 약초 채집 · 무두질 · 낚시(야영 설비)

### 화면 미리보기

![제조법 도감](docs/images/ui_ko.png)

![설정창](docs/images/settings_ko.png)

> 실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.

### 설치

1. `BayzUI-Professions` 폴더를 `Interface/AddOns/` 폴더에 넣습니다.
2. 캐릭터 선택 화면의 **애드온** 목록에서 켭니다.
3. 전문 기술 창을 열면 옆에 탭이 붙습니다. 단독 창은 `/bzpr`.

### 사용법

| 번호 | 부분 | 설명 |
|---|---|---|
| ① | 전문 기술 전환 바 / 탭 | 단독 창에서는 왼쪽 아이콘으로 12개 전문 기술을 오갑니다. 기본 전문 기술 창을 열면 같은 탭이 창 옆(왼쪽·아래·오른쪽 선택)에 붙고, **두루마리 아이콘 탭**은 지금 열린 전문 기술에서 **아직 배우지 않은 제조법**만 모아 보여 줍니다. |
| ② | 검색 | 한·영 제조법 이름, 재료 이름, 배우는 지역, 주문/아이템 ID로 찾습니다. |
| ③ | 필터 ▼ | 즐겨찾기만 · 이득 나는 것만(이득 큰 순) · 포에버 신규만 · 주화로 사는 것만(상인의 호의 등) · 평판이 필요한 것만 · 숙련 225 이하만 · 배운 것 숨기기 · 지금 배울 수 있는 것만 · 모든 전문 기술에서 검색 · 다른 진영 제조법 숨기기 · 획득처 모르는 제조법 숨기기 (배우는 곳이 게임에서 확인되지 않은 제조법은 이름 뒤에 "(획득처 미확인)", 한국어 이름이 없는 미출시 제조법은 목록에 나오지 않음) |
| ④ | 제조법 목록 | 분류별로 접고 펼칩니다. 오른쪽 숫자는 필요 숙련도이며 내 숙련 기준 색(빨강 배울 수 없음 · 주황 · 노랑 · 초록 · 회색)으로 표시됩니다. 이름 뒤 `*`는 포에버 신규 제조법입니다. 왼쪽 **별**을 누르면 맨 위 **즐겨찾기** 묶음에 모입니다. 경매장에서 재료를 사서 만들어 팔면 남는 제조법은 숫자 앞에 **초록색 이득**(예: `+1g 20s`)이 나옵니다. |
| ⑤ | 상세 정보 | 숙련 단계(주황/노랑/초록/회색), 제작 수량, 배우는 곳(교관, 진영별 판매 상인과 좌표 · 상인의 호의 가격, 드랍 지역, 퀘스트), 재료와 개수. BayzUI 사용자가 게임에서 확인한 교관과 도안 상점·드롭도 “교관 (게임에서 확인)”·“판매 (게임에서 확인)”·“드롭 (게임에서 확인)”으로 나옵니다. 경매장 시세로 한 번 만들 때의 **제작 이득/손해**(판매가에서 수수료 5%를 뺀 값 · 재료비)와, 상인의 호의로 사는 도안은 **호의 얻는 법**도 나옵니다. |
| ⑥ | 지도에서 찾기 | `BayzUI - Map Finder`로 도안 판매 상인 · 전문가 · 퀘스트 · 획득처를 월드맵에서 찾습니다. 목록의 제조법이나 재료를 **우클릭**해도 같습니다. 배우는 곳에 좌표가 있으면 그 자리에 웨이포인트를 찍고 화면에 방향 화살표(판매자 이름 표시)가 뜹니다. 위치가 없는 제조법은 채팅창에 획득처를 알려 줍니다. |
| ⑦ | 재료 툴팁 | 가방·상점 아이템 툴팁에 그 재료가 쓰이는 제조법 수를 전문 기술별로 표시합니다. **Shift**를 누르면 제조법 이름과 숙련도 목록이 나옵니다. |
| ⑧ | 제조법 아이템 툴팁 | 도안·제조법 아이템 툴팁에 **배움 / 배울 수 있음 (숙련 N 필요) / 숙련 부족**과, 이미 배운 **내 다른 캐릭터**(이름 성, 직업 색)를 표시합니다. 각 캐릭터로 전문 기술 창을 한 번 열면 배운 제조법이 저장됩니다. |

**제작 비용 툴팁**: 제조법으로 만드는 아이템(물약·붕대·옷감 등)의 툴팁에 `제작 비용: 재료값 · 경매장 가격 (제작이 얼마 쌈/비쌈)`이 나옵니다. 재료값은 경매장 시세(상점이 더 싸면 상점 가격)로 더하고, 한 번에 여러 개 만드는 제조법은 1개 값으로 나눕니다. 시세가 없는 재료가 있으면 `이상 (시세 없는 재료 N)`이 붙습니다. 마법부여처럼 아이템이 없는 제조법은 전문 기술 창 제조법 목록의 주문 툴팁과 제조법 상세에 한 번 만드는 재료값이 나옵니다. 평판이 필요한 제조법은 상세에 `평판: 세력 - 등급 (지금 등급)`이 나옵니다. 그 전문 기술이 없는 캐릭터에도 보이며, 설정 창 ④ 아래에서 끌 수 있습니다.

**상인의 호의**: 호의로 사는 도안은 경매장의 **잘못 놓인 보급품** 상자에 가장 싼 물품 묶음을 채워 반납하는 길 가운데 호의 1당 가장 싼 것과, 지금 가진 호의를 뺀 필요한 상자 수 · 비용을 보여 줍니다. **[호의 얻는 법]** 단추에 마우스를 올리면 상자별 비용 · 받는 호의가 나오고(내 레벨로 반납할 수 없는 상자는 회색), 누르면 반납 NPC를 지도에서 찾습니다. 상자 하나에 받는 호의는 반납할 때 게임에서 읽어 맞춥니다.

툴팁에 이 애드온이 줄을 추가하면 그 아래 오른쪽에 `BayzUI - Professions`가 작은 회색 글씨로 한 번만 표시됩니다.

#### 전문 기술 올리기 (`/bzpr level`)

전문 기술 창 옆의 **올리기 탭**(초록 + 아이콘)을 누르면 창 오른쪽에 붙습니다.

- **목표까지 경로**: 지금 숙련도에서 목표(기본은 최고 숙련도 300, `-`·`+`로 5씩, Shift는 25씩)까지 구간마다 무엇을 몇 개 만들지 보여 줍니다. 숙련도마다 **재료비 ÷ 오를 확률**이 가장 낮은 제조법을 고르고(주황은 반드시, 노랑부터는 회색에 가까울수록 확률이 낮아짐), 75·150·225에서 다음 단계를 배울 때를 알려 줍니다. 상급자에게 배울 수 있는 제조법도 넣을지 고를 수 있고(`배우기` 표시), 상급자 제조법으로는 오르지 않는 구간은 상점·드롭 도안으로 채웁니다(`도안 구하기` 표시).
- **단계마다 자세히**: 위쪽 막대에 지금 숙련도 · 배운 단계 상한 · 목표가, 요약 줄에 예상 제작 횟수 · 경매장/상점 비용 · 보유 재료로 아낀 금액이 나옵니다. 단계 아래 줄에는 한 번에 드는 재료, 노랑·초록으로 바뀌는 숙련도, 지금 가방 재료로 만들 수 있는 횟수, 오를 확률(시작 → 끝)이 나옵니다. 툴팁에는 이 단계 재료 합계와 보유량, 배우는 곳(게임에서 확인한 상급자 포함)이 나오고, 오른쪽 클릭하면 배우는 곳을 지도에서 찾습니다.
- **장보기 목록**: 경로 전체에 필요한 재료 합계에서 가방·은행에 있는 것을 빼고, `직접 만들기 · 경매장에서 사기 · 상점에서 사기 · 시세 없음 · 가방·은행에 충분함`으로 나눠 살 개수 · 개당 가격 · 소계를 보여 줍니다. 툴팁에는 쓰이는 단계, 시세를 읽은 시각, 파는 상인(게임에서 확인)이 나옵니다. 두루마리처럼 같은 전문 기술로 만드는 편이 싼 재료는 `만들기`로 나오고, 앞 단계에서 만든 것은 뒤 단계에 먼저 씁니다.
- **경매장 시세**: 경매장을 열 때 모은 최저 즉시 구매가로 계산합니다(BayzUI - Tooltip이나 BayzUI - Bags가 있으면 그 시세를 쓰고, 없으면 이 애드온이 직접 읽음). 상점에서 파는 재료는 상점가가 더 싸면 상점가로 셉니다.
- **전문 기술 창 연동**: 단계를 누르거나 **다음** 버튼을 누르면 전문 기술 창에서 그 제조법을 고르고 만들 개수를 채웁니다. 숙련도가 오르거나 가방이 바뀌면 바로 다시 계산합니다.
- **필요한 도구 먼저**: 마법막대·대장장이 망치 같은 도구가 필요한 단계인데 가방과 은행에 그 도구(더 좋은 마법막대도 됨)가 없으면, 그 단계 바로 앞에 도구를 하나 만드는 단계가 들어갑니다. 만들 수 있는 제조법이 없으면 장보기 목록에 도구가 들어가고 단계 위에 안내가 나옵니다. 도구가 없는 동안은 도구 만들기가 지금 단계입니다.
- **한 번 눌러 만들기**: 맨 아래 **만들기** 버튼을 누를 때마다 지금 단계의 제조법을 만듭니다. 물건은 남은 개수를 한 번에 만들고, 마법부여는 한 번씩 겁니다. 마법부여 대상은 전문 기술 창의 `선택 대상`에서 고른 물건이고, 고르지 않았으면 지난번 물건이나 가방에서 귀속된 가장 싼 물건(착용 장비 제외)에 겁니다. 같은 마법부여를 덮어쓸지 묻는 창은 다음 누름이 '예'를 누릅니다(다른 마법부여면 직접 누름). 옆의 **단축키 정하기**로 키나 마우스 휠을 정하면, 이 창이 전문 기술 창 옆에 열려 있는 동안만 그 키 하나로 계속 만들 수 있습니다(닫으면 원래 키로 돌아옴, 오른쪽 클릭으로 지움). 한 번 누를 때 한 번씩만 만들고 저절로 반복하지는 않습니다.

#### 원클릭 아이템 실행 (기본 `Alt`)

가방 아이템 위에서 보조키를 누른 채 **좌클릭**하면 바로 실행합니다.

- **마력 추출** (마법부여)
- **자물쇠 따기** (도적 — 내 가방 상자, 거래창 아래 칸 상자)
- **대장기술 해골 열쇠 · 카드가의 잠금 해제 두루마리** 사용
- **포에버 두루마리 해독**
- **사냥꾼 야수 먹이 주기**

보조키는 설정창에서 `Alt` / `Alt + Ctrl` / `Alt + Shift` / `끄기` 중에서 고릅니다.

### 설정창 (`/bzpr config`)

| 번호 | 항목 | 설명 | 기본값 |
|---|---|---|---|
| ① | 언어 | 상자를 누르고 목록에서 자동(게임 언어) 또는 8개 언어를 고릅니다. 게임과 다른 문자의 언어를 고르면 일부 글자가 깨질 수 있습니다. | 자동 |
| ② | 전문기술 창 탭 부착 위치 | 왼쪽 / 아래 / 오른쪽 | 왼쪽 |
| ③ | 탭 아이콘 크기 | 16~48 | 30 |
| ④ | 아이템 툴팁에 사용처(제조법 목록) 표시 | 재료 툴팁 | 켬 |
| ⑤ | 가방 아이템 빠른 실행 키 | Alt / Alt + Ctrl / Alt + Shift / 끄기 | Alt |
| ⑥ | 설정 초기화 · 후원하기 | 모든 설정을 처음으로 되돌립니다. | - |

④ 아래에 **아이템 툴팁에 제작 비용 표시**(기본 켬)가 있습니다.

필터 기본값: 배운 것 숨기기 켬, 다른 진영 제조법 숨기기 켬, 나머지 끔.

### 명령어 (`/bzpr`, `/apr`, `/제조법`, `/전문기술`)

| 명령어 | 설명 |
|---|---|
| `/bzpr` | 단독 제조법 창 열기/닫기 |
| `/bzpr level` (`올리기`) | 전문 기술 올리기 창 열기/닫기 |
| `/bzpr config` (`settings`, `설정`) | 설정창 |
| `/bzpr side` · `bottom` · `left` | 탭 부착 위치 오른쪽 · 아래 · 왼쪽 |
| `/bzpr icon 16~48` | 탭 아이콘 크기 |
| `/bzpr quick <alt\|ctrl\|shift\|off>` | 빠른 실행 보조키 (`ctrl` = Alt+Ctrl, `shift` = Alt+Shift) |
| `/bzpr lang <auto\|ko\|en\|de\|fr\|es\|ru\|cn\|tw>` | 표시 언어 변경 |
| `/bzpr reset` | 모든 설정 초기화 (캐릭터별 배운 제조법 기록은 유지) |
| `/bzpr help` | 도움말 |

### 저장 데이터

- `BayzUI_ProfessionsDB`: 설정, 필터, 접힌 분류, 단독 창 위치, 캐릭터별 배운 제조법(제조법 아이템 툴팁용), 올리기 목표 숙련도, 이 애드온이 직접 읽은 경매장 시세(BayzUI - Tooltip이 없을 때만).

### 다른 BayzUI 애드온과 함께 쓰기

- **BayzUI - Tooltip**: 이 애드온이 재료 툴팁의 “제조법 재료” 줄이나 제조법 아이템의 배움 상태를 보여 주면, BayzUI - Tooltip은 같은 아이템에서 자기 “재료 사용처” 줄과 도안 수집 상태 줄을 생략합니다. 같은 정보가 두 번 나오지 않습니다.
- **BayzUI - Map Finder**: 지도에서 찾기와 우클릭 위치 검색에 필요합니다.

<!-- bayzui-pad-share -->
### 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임(유틸리티 바, 퀘스트 목록 등)으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 다른 버튼을 쓰려면 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기"에 지정합니다(BayzUI-MapFinder가 설치돼 있을 때).

### 기록 공유
- 모든 BayzUI 애드온이 함께 쓰는 기록 공유가 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare` 또는 `/공유`: `on` / `off` 켜기·끄기, `channel on` / `channel off` 서버 채널 사용, `status` 현재 상태와 기록 수.
- 같은 기록을 되풀이해 보내지 않고, 상대에게 없는 기록만 주고받습니다. `/bzshare` 창의 사람 탭에서 상대가 쓰는 공유 버전과 BayzUI 애드온 버전을 볼 수 있습니다.

---

## English

### Overview

A recipe guide for **12 professions and 2,232 recipes** (camping recipes included) with reagents, skill levels and where to learn them. It attaches **unlearned-profession tabs** and a **missing-recipes tab** to the profession window, and `/bzpr` opens a standalone window even if you know no professions. It also adds one-click Disenchant, Pick Lock and scroll deciphering on bag items.

Professions: Alchemy · Blacksmithing · Enchanting · Engineering · Leatherworking · Tailoring · Mining (smelting) · Cooking · First Aid · Herbalism · Skinning · Fishing (camp gear)

### Screenshots

![Recipe guide](docs/images/ui_en.png)

![Settings window](docs/images/settings_en.png)

> In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.

### Installation

1. Copy the `BayzUI-Professions` folder into `Interface/AddOns/`.
2. Enable it in the **AddOns** list on the character select screen.
3. Open a profession window to see the tabs, or `/bzpr` for the standalone window.

### How to use

| No. | Part | Description |
|---|---|---|
| ① | Profession switcher / tabs | In the standalone window the icons on the left switch between the 12 professions. With the default profession window open, the same tabs attach to its side (left, bottom or right); the **scroll tab** lists only the **recipes you have not learned yet** in the open profession. |
| ② | Search | By Korean/English recipe name, reagent name, zone, spell or item ID. |
| ③ | Filter ▼ | Favorites only · Profitable only (most profit first) · Forever new only · Bought with currency only (Merchant's Favor and the like) · Needs reputation only · Skill 225 or less · Hide learned · Learnable now only · Search all professions · Hide other faction's recipes · Hide recipes with no known source (recipes with no confirmed way to learn them carry "(source unknown)"; unreleased ones without a Korean name are not listed) |
| ④ | Recipe list | Fold by category. The number is the required skill, coloured against your skill (red not yet · orange · yellow · green · grey). `*` after the name marks a Forever-new recipe. Click the **star** on the left to gather a recipe under **Favorites** at the top. Recipes that make money when you buy the reagents and sell the result at the auction house show the **profit in green** before the number (e.g. `+1g 20s`). |
| ⑤ | Details | Skill steps (orange/yellow/green/grey), quantity created, where to learn (trainer, faction vendors with coordinates and Merchant's Favor price, drop zones, quests) and reagents. Trainers, recipe shops and drops BayzUI users saw in the game show as “Taught in the game”, “Sold in the game” and “Dropped in the game”. Also the **craft profit / loss** of one craft at auction prices (sale less the 5% cut · reagents) and, for recipes paid with Merchant's Favor, **how to get the favor**. |
| ⑥ | Find on Map | Uses `BayzUI - Map Finder` to show recipe vendors, trainers, quests and sources on the World Map. **Right-clicking** a recipe or reagent does the same. When the place to learn has coordinates, a waypoint goes there and a direction arrow shows the seller's name; recipes with no place get their source in chat. |
| ⑦ | Reagent tooltip | Bag and vendor tooltips show how many recipes per profession use the item. Hold **Shift** for recipe names and skill levels. |
| ⑧ | Recipe item tooltip | Recipe items show **Learned / Can learn (requires skill N) / Skill too low** and which of **your other characters** already know it (first name and surname, class colour). Open the profession window once on each character to save its learned recipes. |

**Craft cost tooltip**: items a recipe makes (potions, bandages, cloth and more) show `Craft cost: reagents · Auction price (crafting saves / costs more)`. Reagents count at auction prices (vendor price when lower), and recipes that make several are divided per item. Reagents without a price add `or more (N reagents without a price)`. Recipes that make no item (enchants) show the reagent cost of one craft on their spell tooltip in the profession window's recipe list and in the recipe details. Recipes that need a reputation show `Reputation: faction - standing (now standing)` in the details. It shows on every character, with or without the profession, and can be turned off under ④ in the settings.

**Merchant's Favor**: recipes paid with favor show the cheapest way per favor to earn it — a **waylaid crate** from the auction house filled with its cheapest bundle and handed in — and the crates and cost needed for the favor you still lack. Hover **[Get favor]** for every crate's cost and favor (crates your level cannot hand in yet are grey); click it to find the trade representative on the map. The favor a crate gives is read from the game when you hand one in.

When this addon adds lines to a tooltip, `BayzUI - Professions` appears once below them on the right in small grey text.

#### Level up (`/bzpr level`)

The **Level up tab** (green + icon) beside the profession window opens a window on its right.

- **Path to a target**: from your skill to the target (by default the highest skill, 300; `-`/`+` by 5, Shift by 25), what to make and how many in each range. At each skill it takes the recipe with the lowest **material cost ÷ chance of a skill-up** (orange always, from yellow on the chance falls towards grey) and marks where to train the next rank (75, 150, 225). Recipes a trainer teaches can be included (`learn` tag); ranges no trainer recipe covers are filled with vendor or drop recipes (`get recipe` tag).
- **Step details**: a bar with your skill, training cap and target, and a summary (about how many crafts, auction / vendor cost, what your bags save). Under each step: the materials of one craft, where it turns yellow / green, how many your bags allow now and the skill-up chance (start → end). The tooltip lists the step's materials with what you have and where to learn it (trainers seen in the game too); right-click finds that on the map.
- **Shopping list**: the materials for the whole path, less what your bags and bank hold, grouped as `Make · Buy at the auction house · Buy from vendors · No price · Enough in bags and bank` with the count, price each and subtotals. The tooltip shows the steps that use it, when the price was read and the vendors seen selling it. Materials the same profession makes for less (bolts of cloth) show as `make`, and what an earlier step made is used first.
- **Auction prices**: the lowest buyout read when the auction house is open (BayzUI - Tooltip's or BayzUI - Bags' prices when installed, otherwise this addon reads them). Vendor materials count at the vendor price when that is lower.
- **Profession window**: clicking a step, or the **Next** button, picks the recipe in the profession window and fills in the count. It recalculates as your skill rises or your bags change.
- **Tools first**: when a step needs a tool (an enchanting rod, a blacksmith hammer ...) and neither the bags nor the bank hold one (a better rod also counts), a step that makes one comes right before it. Without a recipe for it, the tool goes on the shopping list with a note above the step. While the tool is missing, making it is the current step.
- **One press, one craft**: each press of **Craft** at the bottom makes the current step's recipe: items all the step still needs at once, enchants one at a time. An enchant goes on the item picked as the target in the profession window; without one, on the last item or the cheapest bound item in the bags (never worn gear). When the game asks to replace the same enchant, the next press says yes (a different enchant you answer yourself). **Set a key** beside it takes a key or the mouse wheel that presses Craft only while this window is open beside the profession window (closed, the key works as before; right-click clears it). Each press crafts once; nothing repeats by itself.

#### One-click item actions (default `Alt`)

Hold the modifier and **left-click** a bag item:

- **Disenchant** (Enchanting)
- **Pick Lock** (Rogue — your lockboxes and the trade window's bottom slot)
- Use **Blacksmithing skeleton keys / Khadgar's unlocking scrolls**
- **Decipher Forever scrolls**
- **Feed Pet** (Hunter)

Choose the modifier in settings: `Alt` / `Alt + Ctrl` / `Alt + Shift` / `Off`.

### Settings window (`/bzpr config`)

| No. | Option | Description | Default |
|---|---|---|---|
| ① | Language | Click the box and pick Auto (game language) or one of 8 languages from the list. A script different from your client may show missing characters. | Auto |
| ② | Tab position | Left / Bottom / Right | Left |
| ③ | Tab icon size | 16–48 | 30 |
| ④ | Show recipes that use an item in its tooltip | Reagent tooltip | On |
| ⑤ | One-click item action key | Alt / Alt + Ctrl / Alt + Shift / Off | Alt |
| ⑥ | Reset Settings · Support | Restores every setting. | - |

Under ④ is **Show the craft cost in item tooltips** (on by default).

Filter defaults: Hide learned on, Hide other faction's recipes on, the rest off.

### Slash commands (`/bzpr`, `/apr`, `/제조법`, `/전문기술`)

| Command | Description |
|---|---|
| `/bzpr` | Open/close the standalone recipe window |
| `/bzpr level` | Open/close the Level up window |
| `/bzpr config` (`settings`) | Settings |
| `/bzpr side` · `bottom` · `left` | Attach tabs right · bottom · left |
| `/bzpr icon 16-48` | Tab icon size |
| `/bzpr quick <alt\|ctrl\|shift\|off>` | Quick-action modifier (`ctrl` = Alt+Ctrl, `shift` = Alt+Shift) |
| `/bzpr lang <auto\|ko\|en\|de\|fr\|es\|ru\|cn\|tw>` | Change display language |
| `/bzpr reset` | Reset all settings (learned recipes saved per character are kept) |
| `/bzpr help` | Help |

### Saved data

- `BayzUI_ProfessionsDB`: settings, filters, collapsed categories, standalone window position, learned recipes per character (for recipe item tooltips), Level up targets, auction prices this addon read itself (only without BayzUI - Tooltip).

### Working with other BayzUI addons

- **BayzUI - Tooltip**: when this addon shows the “Reagent for” lines on a reagent or the learned status on a recipe item, BayzUI - Tooltip leaves out its own “Used In” and recipe collection lines for that item, so nothing shows twice.
- **BayzUI - Map Finder**: needed for Find on Map and right-click map search.

### Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen (Utility Bar, quest list and more). Press it again or B to go back.
- To use another button, set Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

### Record sharing
- Record sharing, used by all BayzUI addons, is **on by default**. Quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare`: `on` / `off` to turn it on or off, `channel on` / `channel off` for the server channel, `status` for the current state and record counts.
- Records are not sent again and again: players exchange only what the other side does not have yet. The Players tab of the `/bzshare` window shows each player's sharing version and BayzUI addon versions.

---

## Support / 후원

If you find this addon useful, you can support its development.

애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요.

[Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

<a href="https://buymeacoffee.com/qqhrqqhr2"><img src="docs/images/bmc_qr.png" alt="Buy Me a Coffee 후원 QR 코드" width="220" /></a>

---

## Data credits / 데이터 출처

- Classic recipe learning sources (trainers, vendors, drops and quests) come in part from **Classic-DB** of the CMaNGOS project ([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3). See `LICENSE-DATA.md` and `LICENSE-DATA-NOTICE.md`.
- 클래식 제조법 습득처(기술 전문가·상인·드롭·퀘스트) 상당수는 CMaNGOS 프로젝트의 **Classic-DB**([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3)에서 가져왔습니다. `LICENSE-DATA.md`, `LICENSE-DATA-NOTICE.md`를 참고하세요.

---

## License / 라이선스

- **Code:** GNU General Public License v3.0 (`LICENSE`). Bundled Classic-DB data is also licensed under **GNU GPL v3.0** (`LICENSE-DATA.md`, `LICENSE-DATA-NOTICE.md`).
- **코드:** GNU General Public License v3.0 (`LICENSE`). 포함된 Classic-DB 데이터 역시 **GNU GPL v3.0**(`LICENSE-DATA.md`, `LICENSE-DATA-NOTICE.md`)을 따릅니다.
- **Notice:** World of Warcraft content and materials are trademarks and copyrights of Blizzard Entertainment. This addon is not affiliated with Blizzard Entertainment.
- **고지:** World of Warcraft의 콘텐츠와 자료는 Blizzard Entertainment의 상표 및 저작물이며, 이 애드온은 Blizzard Entertainment와 무관합니다.

---

## Part of the BayzUI Suite (19 Modular Addons)

All **BayzUI** addons share a unified look, combat-safe architecture, gamepad navigation, and optional cross-addon integrations:

| Addon | Focus | Slash |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | Categorized bags & empty bag groups, alt bank viewer, AH price history, gold ledger & quick junk bar for WoW Forever. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | Find BiS & instant gear upgrades for DPS/Tank/Heal with drop sources, crafting, quests, wishlist & 3-color bag arrows. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | Compact party & raid grid for one-click class buffs and instant poison/disease/curse/magic dispels, combat-safe. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | Shared offline database for the BayzUI suite: items, Forever drops, raids, dungeons, quests, recipes & NPC spots. | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | Smart one-button druid shapeshift automatically choosing aquatic, travel, cat, bear or indoor form with zero taint. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D dungeon & raid routes with live in-dungeon position tracking, shortest-path nav, loot & LFG search. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | Clean dedicated flight master map displaying taxi points, travel times and flight costs without world map icon clutter. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready). | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | Drag, Ctrl+Wheel resize and permanently save positions for default WoW UI frames with combat-safe layout restoration. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | Auto-sorted LFG dungeon chat board, easy recruitment poster, watch/ignore player notes & 100% silent addon layer swap. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | Offline world map database for NPCs, mobs, quests, hunter pets, herb/ore heatmaps, road routing & 3D waypoint arrow. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) **(this addon)** | Browse learned & unlearned profession recipes in one tabbed window, track alt crafters and inspect reagent usage tooltips. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | Real-time 9-language chat translator (EN/KO/ZH/JA/RU/DE/FR/ES) with WoW terms, gamer slang dictionary & spam filter. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | Sleek player, target, focus, pet, party & raid unit frames with threat glow, castbars, heal prediction & raid readiness. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | Auto-grouped utility action bar for potions, food, hearthstone, class buffs, professions & cooldowns with clean styling. | `/bzub, /bzbar` |
