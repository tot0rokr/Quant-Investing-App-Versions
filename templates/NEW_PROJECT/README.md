# NEW_PROJECT — 신규 버전 시작 절차

이 디렉토리는 새 버전을 만들 때 그대로 복사되는 청사진이자, **새 버전을 시작할 때 따라야 할 절차서**다. 메타 repo의 `scripts/new-version.sh`가 자동으로 일부 단계를 수행하지만, 그 외 단계는 사람이 의식적으로 따라야 한다.

---

## 0. 버전 생성

메타 repo 루트에서:

```sh
./scripts/new-version.sh <vN-tag>
```

이 스크립트가 자동으로 수행하는 것:

- `templates/NEW_PROJECT/` 를 `versions/<vN-tag>/` 로 복사
- `bell`, `noti` 스킬을 `.home/.claude/skills/` 로 심볼릭 링크 (이 두 개만)
- 서브모듈로 git 초기화 + 첫 커밋
- 메타 repo의 `.gitmodules` 에 등록
- 메타의 `SPEC.md` 를 버전 폴더로 복사

## 1. 가설 작성

이 버전이 시험하는 하네스 차이를 `README.md` 의 상단에 1~2문장으로 적는다. 예:

> v1-with-grep-skill: search-skill을 추가했을 때 코드 탐색에 쓰는 시간이 줄어드는지 측정한다.

## 2. 하네스 커스터마이즈

NEW_PROJECT 기본은 **bell + noti 두 스킬뿐**. 이 버전에 추가할 것을 배치한다.

- 추가 스킬 → `.home/.claude/skills/<name>/SKILL.md`
- 추가 agents → `.home/.claude/agents/<name>.md`
- 추가 commands → `.home/.claude/commands/<name>.md`
- 추가 output-styles → `.home/.claude/output-styles/<name>.md`
- 추가 MCP 서버 → repo 루트의 `.mcp.json` 에 등록
- 추가 hooks / permissions → `.home/.claude/settings.json` 수정
- 프로젝트 룰 추가 → `.home/.claude/CLAUDE.md` 수정

모두 git add 하여 하네스 자체를 버전 관리한다. 런타임 산출물은 `.gitignore` 에 의해 자동 제외된다.

## 3. SPEC 동기화 확인

```sh
../../scripts/sync-spec.sh <vN-tag>
```

메타의 SPEC.md 가 이 버전 폴더와 일치하는지 확인.

## 4. 격리 환경 진입

```sh
./launch.sh
```

세션 시작 직후, 첫 메시지에서 다음을 확인한다:

- `pwd`, `echo $HOME` → HOME 이 `…/versions/<vN-tag>/.home` 이어야 함
- `ls ~/.claude/skills` → 추가한 스킬 + `bell` + `noti` 만 보여야 함 (글로벌 스킬 노출 X)
- `/mcp` → 글로벌 MCP (atlassian, mango-bsp-kb 등) 가 안 보여야 함

## 5. 타임박스 시작

시작 시각을 `SESSION_LOG.md` 에 적고 3~5 시간 안에 `SPEC.md` 의 구현을 진행한다.

## 6. 세션 종료 후

- `SESSION_LOG.md`: 시간 / 토큰 / 인상적인 하네스 효과 / 블로커
- `FEATURES.md`: 완성한 기능 체크리스트
- 메타 repo `VERSIONS.md` 에 한 줄 추가
- 버전 서브모듈 내부 변경사항 커밋
- 메타 repo 에서도 서브모듈 포인터 업데이트 커밋
