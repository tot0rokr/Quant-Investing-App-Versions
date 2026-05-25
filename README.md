# Quant Investing App — Multi-Harness Lab

여러 하네스(skills / agents / MCP / CLAUDE.md) 조합을 **같은 SPEC** 으로 3-5시간 타임박스 안에 구현해 비교하는 메타 repo.

각 버전 = 하나의 하네스 구성. 어떤 조합이 정해진 시간 안에 어디까지 가는지 측정·비교한다.

---

## 처음 사용한다면 — 5분 둘러보기

이 순서로 읽으면 전체 그림이 잡힘:

1. **`SPEC.md`** — 모든 버전이 도전할 공통 요구사항 (= 무엇을 만드는가)
2. **`templates/NEW_PROJECT/README.md`** — 신규 버전 시작 절차 (= 어떻게 한 사이클을 도는가)
3. **`templates/NEW_PROJECT/.home/.claude/CLAUDE.md`** — 모든 버전에 적용되는 공통 룰 (= 빌드 세션 안에서의 행동 룰)
4. **`MEMORY.md`** — 메타-레벨 결정·근거 (격리 경계상 빌드 세션은 못 봄)
5. **`VERSIONS.md`** — 누적 결과 매트릭스

---

## 한 번의 실험 흐름 (TL;DR)

```sh
# 1. 신규 버전 스캐폴드 (메타 repo 루트에서)
./scripts/new-version.sh v1-with-grep-skill

# 2. 이 버전이 시험할 하네스 가설을 README 에 1-2줄
$EDITOR versions/v1-with-grep-skill/README.md

# 3. 추가 스킬·agents·MCP 를 .home/.claude/<...> 또는 .mcp.json 에 배치
#    (NEW_PROJECT 의 baseline 은 bell + noti 두 스킬만)

# 4. 격리 환경 진입 (시작 시각을 SESSION_LOG.md 에 적고 타이머 시작)
cd versions/v1-with-grep-skill
./launch.sh
#    -> Claude 가 SPEC.md 기반으로 3-5h 구현 진행
#    -> 첫 메시지로 격리 확인: pwd, echo $HOME, ls ~/.claude/skills, /mcp

# 5. 세션 종료 후, 격리 환경 *밖* (호스트 셸) 에서:
#    a. versions/<v>/SESSION_LOG.md 마무리 (종료 시각, /cost 토큰, harness 모먼트)
#    b. versions/<v>/FEATURES.md 체크리스트 갱신
#    c. 그 변경을 versions/<v>/ 안에서 git commit
#    d. 메타 repo VERSIONS.md 에 한 줄 추가 + 서브모듈 포인터 갱신 commit
```

---

## 디렉토리 구조

```
Quant/
├── README.md                  ← 이 파일
├── SPEC.md                    ← 모든 버전이 도전할 공통 요구사항
├── MEMORY.md                  ← 메타-레벨 결정·근거 (빌드 세션 격리 경계 밖)
├── VERSIONS.md                ← 버전 × 결과 매트릭스
├── templates/NEW_PROJECT/     ← 신규 버전 청사진 + "시작 절차" README
├── scripts/
│   ├── new-version.sh         ← 새 버전 스캐폴드 + 서브모듈 등록 + SPEC sync
│   ├── launch.sh              ← HOME=$PWD/.home claude 격리 실행
│   ├── sync-spec.sh           ← SPEC.md 를 모든 버전에 전파
│   └── compare-harness.sh     ← 두 버전의 .home/.claude diff
└── versions/                  ← 각 버전 (git submodule)
    └── v0-bare/               ← 베이스라인 (bell + noti 만)
```

---

## 격리 메커니즘 (왜 `./launch.sh` 가 필요한가)

각 버전은 `HOME=$PWD/.home` 으로 `claude` 를 실행해 OS-level 로 격리된다.

- 글로벌 `~/.claude` 의 스킬·agents·MCP·CLAUDE.md 는 노출되지 않음.
- 실제 home 에서 **bell, noti 스킬 + 인증 + git identity + ssh** 만 심볼릭 링크로 들어옴.
- 그 외 사용하고 싶은 모든 것은 `versions/<v>/.home/.claude/<...>` 또는 `versions/<v>/.mcp.json` 에 **명시적으로** 배치해야 함.

즉, 각 버전의 하네스는 자기 디렉토리 안에 자체완결적으로 들어 있음 → git 으로 추적 가능, 비교 가능.

---

## 첫 실험 — `v0-bare` 로 베이스라인 잡기

다른 버전과 비교할 기준선이 필요하다. v0-bare 는 이미 스캐폴드 되어 있다:

```sh
cd versions/v0-bare
./launch.sh
```

세션 시작 직후 다음으로 격리 확인:

| 명령 | 기대 결과 |
|------|-----------|
| `pwd` | `/home/junho/Quant/versions/v0-bare` |
| `echo $HOME` | `.../v0-bare/.home` (실제 home 아님) |
| `ls ~/.claude/skills` | `bell`, `noti` **두 개만** (글로벌 스킬 안 보임) |
| `/mcp` | 비어 있거나 프로젝트 `.mcp.json` 의 것만 (글로벌 MCP 안 보임) |

위가 모두 맞으면 SPEC.md 기반 구현을 시작. 3-5h 후 세션 종료.

---

## 자주 하는 작업

### SPEC 을 수정한 후 모든 버전에 전파

```sh
$EDITOR SPEC.md
./scripts/sync-spec.sh --all
# 각 버전 안에서 SPEC.md 가 갱신됨 — 변경을 그 안에서 직접 커밋해야 함
```

### 두 버전의 하네스 차이 보기

```sh
./scripts/compare-harness.sh v0-bare v1-with-grep-skill
# .home/.claude 의 runtime 산출물 제외하고 diff
```

### 같은 버전을 다시 실행하고 싶다

`./launch.sh` 를 다시 실행. 단 첫 세션의 conversation history (`/.home/.claude/projects/...`) 가 남아 이어받을 수 있음. 완전 새 시작이 필요하면 `claude --new` 또는 그 디렉토리 정리.

### 한 버전을 폐기하고 같은 이름으로 다시 만들고 싶다

```sh
git submodule deinit -f versions/v1-foo
git rm -f versions/v1-foo
rm -rf .git/modules/versions/v1-foo versions/v1-foo
./scripts/new-version.sh v1-foo
```

---

## 결과 기록·비교

각 버전이 자체 추적하는 파일:

- **`SESSION_LOG.md`**: 시작·종료 시각, 사용 시간, `/cost` 토큰, "Harness 모먼트" — 무엇이 도움됐고 무엇이 방해됐는지
- **`FEATURES.md`**: SPEC 7번 (합격 기준) 의 항목별 ✅ / 🟡 / ❌

메타 레벨:

- **`VERSIONS.md`**: 모든 버전을 한 줄씩 — 가설·추가 스킬·시간·기능 완성도·메모
- **`MEMORY.md`**: SPEC 결정 근거, 하네스 실험 메타 인사이트 (격리 경계 밖)

---

## 다음으로 할 것

지금 시점 기준 자연스러운 순서:

1. **(권장)** `versions/v0-bare/` 에서 한 번 `./launch.sh` 돌려서 격리가 실제로 동작하는지 인터랙티브 확인
2. SPEC 본문 다시 한 번 검토, 모호한 부분 발견하면 수정 후 `sync-spec.sh --all`
3. 첫 진짜 실험: `./scripts/new-version.sh v1-...` 로 하네스 가설 시험
4. 메타 repo 원격 push (`git push origin main`) — 외부 백업 + 다른 머신과 공유

문제 발생하면 `MEMORY.md` 와 `SPEC.md` 의 "Open Items" 에 기록.
