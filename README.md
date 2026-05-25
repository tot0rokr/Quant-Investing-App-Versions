# Quant-Investing-App-Versions

여러 버전의 퀀트 투자 앱을 한 곳에서 보관·비교하기 위한 메타 repo.

각 버전은 자체 하네스(skills / agents / commands / MCP / CLAUDE.md)를 들고 있고, 동일한 `SPEC.md`에 3-5시간 타임박스로 도전한다. 어떤 하네스 구성이 정해진 시간 안에 어디까지 갈 수 있는지 측정·비교하는 실험 인프라.

## 구조

```
Quant/
├── SPEC.md               모든 버전이 도전하는 공통 사양
├── VERSIONS.md           매트릭스 (버전 × 하네스 × 결과)
├── scripts/              launch / new-version / sync-spec / compare-harness
├── templates/NEW_PROJECT/   신규 버전 청사진 + "시작 시 할 일" 문서
└── versions/             각 버전 (git submodule)
```

## 신규 버전 만들기

```sh
./scripts/new-version.sh v1-with-mcp
cd versions/v1-with-mcp
# 가설 작성, 하네스 커스터마이즈
./launch.sh
```

자세한 절차는 `templates/NEW_PROJECT/README.md` 참고.

## 격리 메커니즘

각 버전은 `HOME=$PWD/.home` 으로 `claude`를 실행해 OS-level로 격리된다. 전역 `~/.claude` 의 스킬/agents/MCP는 노출되지 않으며, 인증·git identity·bell·noti 스킬만 실제 home에서 심볼릭 링크로 가져온다.

## 비교 분석

- 버전별 `SESSION_LOG.md`: 시간, 토큰, 인상적인 하네스 효과
- 버전별 `FEATURES.md`: SPEC 체크리스트
- 루트 `VERSIONS.md`: 전체 매트릭스
- `scripts/compare-harness.sh A B`: 두 버전의 하네스 자산 diff
