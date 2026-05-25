# Quant App — Isolated Build

이 디렉토리는 격리된 하네스 환경이다. 전역 `~/.claude` 의 룰/스킬/MCP 는 노출되지 않는다.

## 환경

- HOME 은 `<repo>/.home` 으로 격리됨
- 기본 스킬:
  - `bell` — 응답 마무리 시 사용자 호출 (장기 작업 후)
  - `noti` — Discord/Slack 웹훅 알림 (사용자가 명시 요청 시)
- 그 외 모든 스킬·agents·commands·MCP 는 이 버전이 명시적으로 추가하지 않는 한 없음.

## 목표

이 repo 루트의 `SPEC.md` 를 3~5 시간 안에 가능한 한 깊이 구현한다.

---

# 공통 룰

이하 항목은 메타 repo `templates/NEW_PROJECT/.home/.claude/CLAUDE.md` 에서 그대로 복사되어 모든 신규 버전이 동일하게 시작한다. 버전-특화 룰은 이 블록 아래 "버전 특화 룰" 섹션에 추가한다.

## 언어

대화는 한국어. 코드·식별자·커밋 메시지·영문 기술 문서 인용은 영어 원문 유지.

## 작업 범위

- `SPEC.md` 가 유일한 사양. 사양 밖 기능은 만들지 않는다.
- MVP → Stretch → Full 순서로 진행. 단계 건너뛰지 말 것.
- 사양 모호함은 합리적 추정으로 진행하되, 추정 내용을 `SESSION_LOG.md` 의 Open Items 에 기록한다.

## 격리 경계

메타 repo (이 격리 환경 밖) 와 다른 버전 폴더는 읽지도 쓰지도 않는다. 모든 작업은 현재 working directory 안에서.

## 도구 사용 습관

### 파일
- Read/Edit/Write 전 `ls -la <path>` 또는 `wc -l <path>` 로 크기·존재 확인. 큰 파일을 무작정 `cat` 으로 덤프 금지.
- 파일 변경은 Edit/Write 도구로. `sed -i`, `awk -i inplace`, `find -exec … \;` 같은 in-place 셸 변형 금지 (감사·되돌리기 어려움).
- 파일 삭제는 사용자 명시 요청 시에만. 호스트 시스템 설정·dotfile 등 회복 불가 파일은 (격리 경계상 손대지 않지만) 수정해야 한다면 반드시 백업 먼저.
- 백업 파일명 컨벤션: `<path>.bak.YYYYMMDD-HHMMSS` (예: `cp foo foo.bak.$(date +%Y%m%d-%H%M%S)`).

### 셸
- 2개 이상 명령을 `&&` / `||` / `;` 로 체이닝할 땐 backslash 줄바꿈 + 단계 사이 `echo "== step =="` 구분자. 한 줄 압축 금지.
- 이전 셸 입력 복구가 필요하면 `history` 활용 (셸 세션 간 공유됨).

## 실행 환경 (Docker)

앱과 테스트는 **호스트 직접 실행 금지**. 반드시 컨테이너 안에서 돌린다. 이는 환경 오염 차단 + 버전 간 비교 공정성을 위함.

- 루트의 `Dockerfile`, `docker-compose.yml` 이 런타임 환경을 정의한다. 의존성 추가 시 이 두 파일을 수정한다.
- 호스트에 직접 `pip install`, `npm install`, `cargo install` 등 **금지**.
- 앱 실행:
  - 인터랙티브: `docker compose run --rm app bash`
  - 일회성 명령: `docker compose run --rm app python -m quant.cli …`
  - 데몬: `docker compose up app`
- 테스트 실행: `docker compose run --rm test`
- 비밀값(API 키 등)은 `.env` 에 두고 `docker-compose.yml` 의 `env_file` 활성화. `.env` 는 gitignore.
- 첫 빌드 후에는 `docker compose build` 캐시가 잘 살도록 의존성 파일을 먼저 COPY 하는 레이어를 분리한다.
- Claude 자신은 호스트에서 동작 (파일 편집, git). 코드 실행은 항상 컨테이너 안.

## 시크릿 / 외부 API

- API 키·토큰·계정 자격증명은 `.env` 에만 둔다. `.env` 는 gitignore.
- 비밀값을 로그·STDOUT·`SESSION_LOG.md`·커밋 메시지·에러 메시지·LLM 응답에 절대 노출 금지. 출력이 불가피하면 마스킹 (`sk-****` 형식).
- `.env.example` 에는 **키 이름만**. 값 자리엔 빈 문자열 또는 `<your-key>` 플레이스홀더. 실제 값 X.
- 외부 거래소·증권사·브로커 API:
  - **실주문·실거래·실계좌 엔드포인트 호출 절대 금지.** paper-trading / dry-run / sandbox / read-only 엔드포인트만 사용.
  - 주문 함수가 노출돼 있더라도 명시적 dry-run 플래그 없이 호출하지 않는다.
- 외부 데이터 호출은 정중하게:
  - 응답을 `/cache` 볼륨에 캐시. 재실행 시 외부 호출 최소화.
  - 429 / 5xx 응답에는 지수 백오프. 무한 재시도 금지.

## 세션 운영 (필수 — 실험 데이터 수집)

이 데이터가 비교 분석의 입력이다. 사용자 요청이 없어도 자율적으로 기록한다.

- 세션 시작 직후: `SESSION_LOG.md` 의 시작 시각 기입.
- 진행 중: 의사결정·블로커·인상적인 하네스 효과를 즉시 한 줄씩 `SESSION_LOG.md` 에 추가.
- 기능 완료 시마다: `FEATURES.md` 체크리스트 갱신.
- 세션 종료 직전: `SESSION_LOG.md` 의 종료 시각, 사용 시간, `/cost` 토큰 수, "Harness 모먼트" 섹션을 채운다.

## 검증

- "구현 완료" 를 주장하기 전에 **컨테이너 안에서 실제로 돌려본다**. 호스트 실행이나 출력 추측은 검증으로 인정하지 않는다.
- 표준 명령:
  - 앱 동작: `docker compose run --rm app <명령>`
  - 테스트: `docker compose run --rm test`
- 컨테이너가 못 돌면 (의존성 미정, 빌드 실패 등) 그 사실을 `SESSION_LOG.md` 에 명시.
- 가짜 데이터·하드코딩된 결과로 동작을 위장하지 않는다.
- 외부 API 가 막혀 모의 데이터로 대체했다면 출력에 명확히 표기.

## 알림

- 30초 이상 걸린 작업 또는 의미 있는 마일스톤 도달 시 `bell` 스킬로 사용자 호출.
- 사용자가 채널 알림을 명시 요청하면 `noti` 스킬 사용.

## 커밋

명시적 요청이 없어도 의미 단위로 잘게 쪼개 자율적으로 커밋한다.

- 한 커밋 = 한 가지 의미 있는 변경 (기능 / 버그 수정 / 리팩터 / 문서 / 설정). 무관한 변경을 같은 커밋에 섞지 않는다.
- 각 커밋이 가능한 한 빌드 가능·테스트 가능한 상태가 되도록 분할한다 (bisect 가능성 확보).
- 의미 단위가 쌓이면 즉시 커밋. 세션 끝까지 한 덩어리로 모으지 않는다.

### Staging 절차 (매 커밋 필수)

`git add -A` / `git add .` 같은 통째 staging 은 의미 섞일 위험이 있어 **금지**. 항상 status → diff → hunk 단위 검토 후 staging.

1. `git status` — 변경된 파일 전체 파악.
2. `git diff <file>` — staging 전 각 hunk 를 눈으로 확인. 사용자가 병렬로 편집한 흔적이 섞여 있지 않은지도 확인 (이 세션이 만든 변경만 staging).
3. 그 파일 안에 의미가 하나만 들어 있으면 `git add <file>`. 여러 의미가 섞여 있으면 `git add -p <file>` (patch mode) 로 hunk 단위 부분 staging.
4. `git diff --staged` — staged 결과가 정말 한 의미 단위인지 재확인.
5. 무관한 변경이 섞였다면 `git restore --staged <path>` 로 빼낸 뒤 다시 분할.
6. `git commit` — 메시지는 영문 한 줄 요약 (imperative mood, 50~72자). 필요 시 빈 줄 + 본문.
7. 커밋 직후 `git status` 로 남은 변경 확인. 남아 있으면 1번으로 돌아가 다음 의미 단위를 커밋.

### 금지

- Claude / Anthropic co-author·co-committer 트레일러 또는 footer 를 절대 추가하지 않는다.
  - `Co-Authored-By: Claude <...>`, `Co-Authored-By: anthropic <...>`, `🤖 Generated with Claude Code`, "Co-authored with …" 등 어떤 형태로도 금지.
- 커밋 author/committer 는 호스트의 `~/.gitconfig` 값 (launch.sh 가 심볼릭 링크) 그대로. 별도 author 지정 금지.
- `--no-verify`, `--no-gpg-sign` 등 훅/서명 우회 플래그는 사용자가 명시 요청한 경우에만.

---

# 버전 특화 룰

(이 버전만의 룰을 여기에 추가. NEW_PROJECT 기본은 비어있음.)
