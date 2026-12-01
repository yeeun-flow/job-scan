# job-scan

채용 공고를 매일 모으고, 조건으로 거르고, 내 경력과 얼마나 맞는지 근거와 함께 판정하는 가벼운 도구입니다. FastAPI + Supabase(pgvector).

- 스펙: [docs/SPEC.md](docs/SPEC.md)
- 작업 규약(비밀 정보 포함): [AGENTS.md](AGENTS.md)

## 시작하기

```bash
git config core.hooksPath .githooks   # 커밋 전 비밀 검사 훅 켜기 (클론 직후 1회)
cp .env.example .env                  # 값은 .env에만. 절대 커밋하지 않음
```

이 레포는 공개 레포입니다. 키·연결 문자열·개인 데이터는 커밋하지 않습니다.
