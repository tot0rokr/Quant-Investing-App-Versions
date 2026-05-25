# Memory — Quant Meta Repo

이 파일은 메타 repo 수준에서 기억해야 할 **사실·결정·근거**를 누적한다.
각 버전 서브모듈은 격리 경계 룰상 이 파일을 보지 못한다. 메타-레벨 분석·SPEC 진화·다음 버전 계획 시에만 참고한다.

토픽 단위로 섹션을 추가한다. 시간순이 아니라 의미별로 분류.

---

## SPEC 결정

### 시장 / 종목 유니버스
- **KR (국장) + US (미장) + Crypto** 세 시장 모두 대상.
- **각개격파 방식**: 한 번에 셋 다 하지 않고, 한 시장씩 단계별로 정복.
- 함의: 시장-agnostic 데이터 어댑터 인터페이스가 필요. 추가 시장 비용 최소화.

### 전략 패밀리
- **단일 전략 고정 X**. 전략을 선택·동적 교체 가능한 **플러그인 구조**.
- 데이터·hook 인터페이스로 **외부에서 알고리즘 삽입 가능**.
- **API 계약은 SPEC 에서 규정하지 않음** — 각 버전이 자유롭게 설계.
  - 이유: 하네스별로 어떤 API 가 자연스럽게 도출되는지 비교하는 게 실험 목적에 더 부합.
  - SPEC 은 "외부 전략 주입 가능" 이라는 의미론적 요구만 명시.

### 기간 / 데이터 소스
- **최근 5년** 고정 윈도우 (예: 2020-01-01 ~ 2024-12-31).
- 고정 윈도우 = 버전 간 결과 직접 비교 가능.
- 시장별 데이터 소스는 SPEC 의 Appendix 후보 목록만 제공, 선택은 각 버전 자유.

### UI / 인터페이스
- **CLI + Streamlit/Gradio 대시보드** 둘 다.
- CLI 는 모든 작업의 진입점 (백테스트 / 데이터 fetch / 리포트 생성).
- Streamlit/Gradio 는 결과 시각화·전략 비교 인터랙티브 탐색 (Stretch tier 부터).

### 시장 정복 순서
- **Crypto → KR → US**
  - MVP: Crypto (가장 접근 쉬움 — 24/7, API 풍부, 휴장일·시간대 처리 불필요)
  - Stretch: 여전히 Crypto, 플러그인·대시보드 추가
  - Full: KR 추가, 이후 US 추가

### MVP 고정 전략 (SMA Crossover)
- **수식**:
  - `signal_t = 1 if SMA(close, 20)_t > SMA(close, 50)_t else 0`
  - `position_t = signal_{t-1}` (next-day execution, look-ahead bias 방지)
- 모든 자산 독립적으로 신호 산출 → 신호 1 인 자산들을 동등가중으로 long.

### 포지션 모델
- **Long-only equal-weight**.
- Signal=1 인 자산들에 동등 비중 분배, 나머지는 현금. 공매도 없음.
- 함의: MVP 에서 portfolio construction 은 매우 단순 — "선택된 자산 수로 나눈 비중".

### 거래비용
- **구조 요구**: 시장별로 매수/매도 비용을 *독립적으로 설정 가능* 해야 함 (configuration 인터페이스 요구사항).
- **현재 기본값**: 모든 시장에 동일하게 매수 0.1% / 매도 0.1% (테스트용 placeholder).
- 함의: SPEC 에는 "기본값 = 0.1% 양측" 이지만, 시장별 override 가 가능한 구조여야 함.
- KR 의 실제 수수료·거래세·농어촌특별세, US 의 슬리피지, Crypto 의 taker fee 등 시장별 차이는 실제 사용 시 사용자가 override 하여 반영 가능.

### 종목 유니버스 (시장별)
- **Crypto (MVP)**: BTC + ETH 2종목. USD/USDT 페어.
  - 2-자산 동등가중 포트폴리오 메커니즘 입증에 충분.
  - 데이터 fetch 가벼움.
- **KR (Full)**: TBD — Full tier 진입 시 결정 (KOSPI top-N? 고정 종목 리스트?)
- **US (Full)**: TBD — Full tier 진입 시 결정

### 데이터 fixture 전략
- **라이브 fetch + 로컬 캐시** (docker-compose `/cache` 볼륨).
  - 1회차: 외부 API 에서 fetch → 캐시 저장.
  - 2회차+: 캐시에서 읽음, 외부 호출 없음.
- 함의: 하네스가 "데이터 흐름·캐싱 로직" 까지 올바르게 구현하는지도 평가 대상이 됨.
- repo 에 데이터 스냅샷 동봉하지 않음 (repo 크기·git LFS 부담 회피).
- 첫 fetch 가 느려 세션 시간 압박이 있을 수 있으니, 캐시 hit/miss 동작이 명확해야 함.

### 백테스트 리포팅 표준
- 결과 객체는 다음 13개 필드를 모두 포함해야 함 (구조적 요구):
  - **기간**: `period` (start / end ISO date)
  - **수익**: `total_return`, `cagr`
  - **위험조정**: `sharpe`, `sortino`, `calmar`
  - **드로다운**: `mdd` (max drawdown)
  - **변동성**: `volatility` (annualized)
  - **거래**: `trade_count`, `win_rate`, `avg_holding_days`
  - **시계열**: `equity_curve` (배열, 일별 포트폴리오 가치)
- Annualization factor:
  - Crypto: √365 (24/7 거래)
  - 전통시장 (KR/US): √252 (거래일 기준)
- 함의: 메트릭 정의가 SPEC 에 정확히 명시되어야 cross-version 비교 의미가 있음.

### 단계 구분 (MVP / Stretch / Full)
- **기능 깊이 축 우세**:
  - MVP (1h): Market #1 + 단일 고정 전략 + CLI 리포트
  - Stretch (3h): + 플러그인 인터페이스 + 대시보드 (여전히 1 시장)
  - Full (5h): + Market #2, #3 + 다전략 비교
- 시장 추가는 Full 에 몰아넣음 — 단일 시장에서 핵심 기능을 먼저 완성하는 게 비교 공정성에 유리.

### 합격 기준 스타일
- **구조적 요구만**: "컴포넌트 X 가 존재", "결과 객체에 필드 Y 포함", "CLI 명령 Z 가 exit 0".
- 수치 임계값 (Sharpe > 0.5 등) 은 제외 — 월드 채점 어려움, 시장 상황·구현 차이로 변동 큼.
- 합격 기준이 모두 *자동화 가능* 해야 함 (yes/no 또는 has/has-not).

---

## 작업 운영 결정

### 격리 경계 확장
- 메타 repo 의 `MEMORY.md`, `SPEC.md`, plan 파일 등은 격리 경계상 버전 세션은 보지 못한다.
- 버전 세션은 자기 `SPEC.md` 사본 (sync-spec.sh 가 복사) 만 본다.
- 그러므로 *왜* 그런 SPEC 결정을 했는지의 근거는 SPEC 안에 충분히 자체완결되어야 한다 (또는 굳이 알 필요 없는 것).

---

## 하네스 실험 관찰

(각 버전 세션이 끝난 후 메타-레벨 인사이트가 쌓이면 여기에)
