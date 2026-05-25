# Quant app runtime — Python 베이스라인.
# 다른 언어를 쓰는 버전은 베이스 이미지와 의존성 설치 단계를 교체한다.
FROM python:3.12-slim

# 퀀트 라이브러리(lxml, scipy, lightgbm 등)가 흔히 필요로 하는 빌드 도구
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        git \
        curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# 의존성 캐시 레이어 — 활성화하려면 아래 주석 해제
# COPY requirements.txt .
# RUN pip install --no-cache-dir -r requirements.txt

COPY . .

CMD ["bash"]
