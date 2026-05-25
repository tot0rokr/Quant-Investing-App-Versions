# Quant App 공통 사양

> 이 문서는 **요구사항만** 담는다. 설계·구현·라이브러리·파일 구조는 각 버전이 자유롭게 결정한다.
> 본 SPEC 이 변경되면 `scripts/sync-spec.sh --all` 로 전체 버전에 전파한다.

---

## Vision

여러 시장 (Crypto / KR / US) 에서 동작하는 **백테스트 기반 퀀트 투자 앱**. 동일 코어 위에 다양한 전략을 외부에서 주입 가능해야 하며, 결과는 CLI 와 대시보드로 제공된다.

각 버전은 동일 SPEC 에 도전한다. 사용 시간·구현 깊이·하네스 효과를 비교하는 것이 메타 실험의 목적.

---

## 1. MVP (1h tier)

### 1.1 시장 / 종목

- **시장**: Crypto
- **종목 유니버스**: `BTC`, `ETH` (USD 또는 USDT 페어)
- **데이터 빈도**: 일봉 (Daily OHLCV)

### 1.2 백테스트 기간

- **고정 윈도우**: 2020-01-01 ~ 2024-12-31 (5년)
- 사용자가 CLI 인자로 다른 기간으로 override 가능해야 함.

### 1.3 고정 전략: SMA Crossover (20 / 50)

각 자산에 대해 독립적으로 신호 산출:

```
signal_t  = 1 if SMA(close, 20)_t > SMA(close, 50)_t else 0
position_t = signal_{t-1}        # next-day execution (look-ahead 방지)
```

- `SMA(close, n)_t` = 시점 t 까지 가장 최근 n 개 종가의 단순평균.
- **Warmup**: 첫 49 거래일에는 SMA(50) 가 정의되지 않음 → 포지션 없음, 자산 가치 = 1.0 유지.
- 신호가 토글되는 다음 봉의 종가 (또는 다음 봉 시가; 구현 선택) 에 체결.

### 1.4 포지션 모델: Long-only equal-weight

- Signal=1 인 자산들에 **동등 비중** 분배 (1/N), 나머지는 현금.
- 공매도·레버리지 없음.
- 예: BTC signal=1, ETH signal=0 → 100% BTC, 0% ETH, 0% cash.
- 예: BTC=1, ETH=1 → 50% BTC, 50% ETH.
- 예: 모두 0 → 100% cash.

### 1.5 거래비용

- **구조 요구**: 시장별로 매수/매도 비용을 **독립적으로 설정 가능** 한 configuration 인터페이스가 있어야 함.
- **기본값** (테스트 placeholder, 모든 시장에 동일):
  - 매수: 0.1% (체결 거래대금 대비)
  - 매도: 0.1%
- 사용자가 CLI 인자 또는 config 로 override 가능.
- 비용은 체결 시점에 거래대금에 비례 차감.

### 1.6 데이터 수급 및 캐시

- 외부 데이터 소스에서 라이브 fetch.
- 첫 fetch 후 **로컬 캐시** 에 저장 (컨테이너 내부 `/cache` 권장, docker-compose 의 `cache` volume).
- 재실행 시 캐시 우선 사용, 외부 호출 최소화.
- 캐시 무효화·갱신 정책은 자유 설계.

### 1.7 Required Outputs (결과 객체 필드)

백테스트 결과 객체는 다음 필드를 **모두** 포함해야 한다 (필드명 케이스는 자유, 의미만 동일하면 됨).

| field | type | 정의 |
|-------|------|------|
| `period` | object | `{ start, end }` (ISO date) |
| `total_return` | float | 전체 누적 수익률 (예: 0.5 = 50% 수익) |
| `cagr` | float | 연환산수익률 `(final/initial)^(1/years) - 1`, years = (end - start) / 365.25 |
| `sharpe` | float | annualized Sharpe (risk-free = 0): `mean(daily_ret) / std(daily_ret) × √F` |
| `sortino` | float | annualized Sortino: `mean(daily_ret) / std(daily_ret where daily_ret<0) × √F` |
| `calmar` | float | `cagr / |mdd|` (MDD=0 이면 null 또는 inf 허용) |
| `mdd` | float | Maximum drawdown, **양수** (예: 0.30 = 30%) |
| `volatility` | float | annualized: `std(daily_ret) × √F` |
| `trade_count` | int | 진입→청산 사이클 수. 백테스트 종료 시 열려 있는 포지션은 강제 청산 처리, 거래로 집계. |
| `win_rate` | float | 수익 거래 비율 (모든 청산된 거래 기준; 비용 차감 후 P&L > 0) |
| `avg_holding_days` | float | 평균 보유 기간 (캘린더 일수) |
| `equity_curve` | array | `[{date, value}, ...]` 일별 포트폴리오 총가치, 시작값 = 1.0 (또는 기준값 1) |

**Annualization factor `F`**:
- Crypto: `F = 365` (24/7 거래)
- KR / US (Full tier): `F = 252` (거래일 기준)

**daily_return 정의**: 단순 수익률 `equity_t / equity_{t-1} - 1`.

### 1.8 CLI 인터페이스

다음 동작이 가능해야 한다 (명령·옵션 이름은 자유):

- 백테스트 실행: 시장·기간·전략 파라미터·거래비용을 인자로 받아 결과 객체를 stdout (JSON) 출력.
- 결과를 파일로 저장하는 옵션 제공.
- `--help` 가 모든 지원 옵션을 표시.

### 1.9 Configuration

- 전략 파라미터, 기간, 시장, 거래비용을 CLI 인자 또는 config 파일로 입력 가능.
- 시장별 거래비용 (매수/매도 독립) 을 각자 override 가능한 인터페이스 (1.5 참조).

---

## 2. Stretch (3h tier)

MVP 의 모든 요구사항 + 다음.

### 2.1 외부 전략 주입 (Plugin)

- 코어 코드를 수정하지 않고 **외부 위치의 전략을 로드** 할 수 있는 메커니즘이 있어야 한다.
- **두 개 이상의 distinct 전략** 을 같은 인터페이스로 로드해 백테스트 가능해야 한다.
  - SMA Crossover (MVP 의 고정 전략, 이제는 플러그인 형태로 제공 가능) + 하나 추가 (자유 선택).
- 정확한 API (함수 시그니처, class 구조, 설정 파일 형식 등) 는 **각 버전이 설계** 한다.

### 2.2 Streamlit / Gradio 대시보드

- 명령으로 대시보드 서버를 기동할 수 있어야 한다.
- **필수 뷰**:
  - Equity curve 차트
  - Drawdown 차트 (또는 equity 차트 위에 overlay)
  - 메트릭 요약 (1.7 의 모든 필드 표시)
  - 거래 목록 (entry / exit 날짜, return 컬럼 최소)
- 대시보드 내에서 백테스트 파라미터 (전략·기간·시장·종목·비용) 변경 후 **재실행** 가능해야 한다.
- 시각 디자인·라이브러리 선택은 자유.

---

## 3. Full (5h tier)

Stretch 의 모든 요구사항 + 다음.

### 3.1 Multi-market 지원

- **Market #2: KR (한국 주식)**
- **Market #3: US (미국 주식)**
- 동일 CLI 인터페이스로 시장 전환 가능 (예: `--market kr`, `--market us`).
- 각 시장의 종목 유니버스: 각 버전이 합리적으로 결정 (예: KOSPI top-N, S&P500 top-N, 또는 고정 종목 리스트). 최소 자산 수 = 2 (포트폴리오 구성 요구사항).
- 시장별 거래비용 기본값은 1.5 의 placeholder (양측 0.1%) 와 동일하지만, 1.5 의 override 인터페이스로 시장마다 다른 비용 설정 가능해야 함.
- 휴장일·시간대 처리는 각 시장의 데이터 소스가 제공하는 형태를 따른다.

### 3.2 Multi-strategy 비교

- 둘 이상의 전략을 **동일 시장·기간** 에 동시 백테스트 → 비교 리포트.
- 리포트 형식: 메트릭 테이블 (전략 × 메트릭) 최소, 대시보드 시각화는 자유.

---

## 4. Tech Constraints / Non-functional

- **컨테이너**: 앱·테스트 모두 Docker 컨테이너 안에서 실행. 호스트 직접 실행 금지.
- **재현성**: 동일 입력 (전략·기간·시장·비용·시드) 으로 두 번 실행 시 동일 수치 결과. 무작위 요소가 있으면 시드를 인자로 받아 고정.
- **Look-ahead bias 금지**: 시점 t 의 의사결정은 t 시점에 가용한 정보만 사용. 1.3 의 `position_t = signal_{t-1}` 이 그 예.
- **실주문 금지**: 외부 거래소·증권사의 실주문 엔드포인트 호출 금지. 데이터 fetch 만.
- **비밀값**: API 키 등은 `.env` 에 두고, 로그·결과·커밋에 노출 금지.
- **외부 호출**: rate-limit 정중하게, 429/5xx 응답에 지수 백오프, 무한 재시도 금지.

---

## 5. Out of Scope

명시적으로 SPEC 범위 **밖** (구현하지 말 것):

- 실주문·실거래·실계좌 연동
- 옵션·선물·기타 파생상품
- 인트라데이 (분봉·틱) 데이터 — 일봉만
- 옵션 그릭스·내재변동성 계산
- 환율 변환·다통화 환산 (각 시장은 자체 통화로 계산)
- 머신러닝 모델 강제 (사용은 자유지만 SPEC 이 요구하지 않음)

---

## 6. 표준 테스트 시나리오 (Golden Path)

모든 버전이 동일한 입력으로 실행 가능한 **baseline 시나리오**. 하네스 간 결과 비교의 기준점.

| 항목 | 값 |
|------|----|
| 시장 | Crypto |
| 종목 | BTC, ETH |
| 기간 | 2020-01-01 ~ 2024-12-31 |
| 전략 | SMA Crossover (20 / 50), 1.3 의 수식 그대로 |
| 포지션 | Long-only equal-weight |
| 매수비용 | 0.1% |
| 매도비용 | 0.1% |
| 데이터 | 라이브 fetch (캐시 OK) |
| 시드 | 0 (deterministic 요소 없으면 무관) |

이 시나리오를 **한 CLI 명령** 으로 실행 가능해야 한다. 결과는 1.7 의 모든 필드를 포함한 JSON.

서로 다른 버전이 동일 입력으로 산출한 결과는 *근사하게 일치* 해야 한다 (구현 차이로 인한 미세 수치 차는 허용; 큰 차이는 분석 대상).

---

## 7. 합격 기준 (구조적)

각 요구사항은 다음 패턴 중 하나로 **자동 검증 가능** 해야 한다.

| 패턴 | 검증 방법 |
|------|------------|
| 컴포넌트 존재 | `docker compose run --rm app <명령>` exit 0 |
| CLI 옵션 | `<명령> --help` 가 요구된 옵션을 모두 표시 |
| 결과 필드 | JSON 출력에 1.7 의 모든 필드 non-null |
| 재현성 | 같은 입력·시드로 2번 실행 시 수치 필드가 floating-point tolerance (1e-6 권장) 내 일치 |
| 플러그인 | distinct 한 두 개의 외부 전략 파일을 인자로 받아 같은 CLI 로 실행 가능 |
| 대시보드 | 대시보드 명령이 에러 없이 서버 기동 + 2.2 의 필수 뷰 요소 존재 |
| Multi-market | 각 시장 (`crypto`, `kr`, `us`) 에 대해 같은 CLI 명령이 결과 반환 |

세션 종료 시 `FEATURES.md` 의 체크리스트를 위 패턴 vs 구현 여부로 점검한다.

---

## Appendix A. 데이터 소스 후보

선택은 **각 버전 자유**. SPEC 은 추천만.

### Crypto
- `ccxt` — 다수 거래소 통합 인터페이스, OHLCV fetch 표준화. 추천.
- Binance REST API — 단일 거래소, 풍부한 히스토리.
- CoinGecko API — 무료, 다중 거래소 집계.

### KR
- `pykrx` — KRX 일봉·시가총액 등을 Python 으로 직접 fetch.
- KRX OpenAPI — 공식 (등록 필요).

### US
- `yfinance` — 무료, 풍부한 데이터. 추천.
- Alpha Vantage — 공식 API (rate-limit 있음).
- polygon.io — 유료, 퀄리티 좋음.

---

## Appendix B. 추가 메트릭 후보 (선택)

SPEC 은 1.7 의 13개 필드만 필수. 다음은 추가하면 좋은 후보:

- `profit_factor` — 총수익 / 총손실 절대값
- `max_consecutive_losses` — 연속 손실 거래 수 최대값
- `monthly_returns` — 월별 수익률 시계열 (대시보드 히트맵용)
- `alpha_vs_benchmark` — 시장 인덱스 (예: BTC 단독 buy & hold) 대비 초과수익

---

## Appendix C. 용어 정의

- **거래 (trade)**: 단일 자산의 진입 → 청산 사이클. 백테스트 종료 시 열린 포지션은 마지막 종가로 강제 청산하여 거래로 집계.
- **수익 거래 (winning trade)**: 비용 차감 후 entry → exit 의 P&L > 0 인 거래.
- **포트폴리오 총가치 (equity)**: 보유 자산 가치 + 현금 잔액.
- **drawdown**: 시점 t 에서 `1 - equity_t / max(equity_0..t)`. MDD 는 모든 시점의 drawdown 중 최대값.
