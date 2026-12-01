# Project contract

job-scan은 공개(public) 레포다. 커밋된 모든 것은 전 세계에 공개되고, 한 번 푸시된 비밀은 히스토리를 지워도 이미 유출된 것으로 본다.

## 1. 비밀 정보 규약 (최우선, 예외 없음)

### 절대 커밋하지 않는 것
- API 키·토큰: Anthropic, OpenAI, Voyage, Supabase(anon·service_role·JWT secret), GitHub, Discord·Slack 웹훅, 기타 모든 provider 키
- DB 접속 정보: 호스트·사용자·비밀번호가 들어간 연결 문자열(`postgres://` 뒤에 사용자와 비밀번호가 붙은 형태), pooler 주소와 비밀번호
- 쿠키, 세션, 브라우저 storage state, 로그인 정보
- 개인 데이터: 이력서, 경험 기록, 연락처, 이메일, 전화번호, 지원 현황, 실제 매칭 결과
- 실제 수집 원문 덤프(HTML·JSON). 테스트 fixture는 개인정보를 지운 최소 스냅샷만 허용

### 값은 어디에 두나
- 로컬: `.env` (Git 무시). 커밋 대상은 값이 비어 있는 `.env.example`뿐이다.
- 배포·CI: GitHub Actions Secrets 또는 Supabase Vault. 워크플로 파일에 값을 직접 쓰지 않는다.
- 개인 프로필·경험: Supabase(RLS 적용) 또는 레포 밖 비공개 경로. 레포에는 합성(가짜) 예시 프로필만 둔다.

### 에이전트(Claude·Codex 등) 작업 규칙
- `.env`, `.env.*`(example 제외), `secrets/`, 쿠키·storage state 파일을 **읽지도, 출력하지도, 다른 파일로 복사하지도 않는다.**
- 환경변수 값을 `echo`, `print`, `env`, `printenv`, `cat`으로 화면에 띄우지 않는다. 존재 여부만 확인한다 (`test -n "$VAR"`).
- 키를 코드·테스트·문서·커밋 메시지·PR 본문·이슈·로그에 붙여 넣지 않는다. 사용자가 채팅에 키를 붙여 넣어도 파일에 옮기지 않고 `.env`에 직접 넣으라고 안내한다.
- HTTP·DB 클라이언트의 예외 원문을 그대로 로그·API 응답에 내보내지 않는다. URL·헤더에 키가 들어 있을 수 있다. 메시지는 마스킹 후 남긴다.
- 로그·트레이스에 요청 헤더(`Authorization`, `apikey`, `Cookie`)를 남기지 않는다.
- Supabase `service_role` 키는 서버(FastAPI·배치)에서만 쓴다. 클라이언트·브라우저 코드나 공개 설정에 넣지 않는다.
- 새 provider를 추가하면 `.env.example`에 **빈 값으로** 키 이름만 추가하고 `scripts/check_secrets.sh` 패턴에 그 키 형식을 추가한다.

### 커밋 전 확인 (사람·에이전트 공통)
1. `git config core.hooksPath .githooks`가 설정돼 있어야 한다(클론 직후 1회). pre-commit 훅이 `scripts/check_secrets.sh`를 돌린다.
2. 훅을 `--no-verify`로 우회하지 않는다.
3. `git diff --cached`를 직접 훑어 키·개인정보가 없는지 본다.
4. GitHub 쪽에서도 secret scanning push protection과 gitleaks 워크플로가 한 번 더 막는다. 이 둘은 마지막 방어선이지 1차 검사가 아니다.

### 유출됐을 때
1. 해당 키를 provider 콘솔에서 **즉시 폐기·재발급**한다. 히스토리 삭제보다 폐기가 먼저다.
2. 사용자에게 어떤 키가 어느 커밋에 들어갔는지 알린다.
3. 그다음 히스토리 정리(`git filter-repo`)와 강제 푸시 여부를 사용자와 정한다.

## 2. 수집 규약
- 공개 페이지만 수집한다. 로그인이 필요한 API, 사용자 쿠키를 쓰는 요청, 비공개 내부 API 직접 호출은 하지 않는다.
- 요청 간격을 두고 동시 요청 수를 제한한다. User-Agent에 개인 이메일·이름을 넣지 않는다.
- 수집 원문은 DB에 필요한 필드만 저장하고, 원문 HTML은 레포에 커밋하지 않는다.

## 3. 개발 규약
- 스펙은 [docs/SPEC.md](docs/SPEC.md)를 따른다.
- 테스트는 실제 키·네트워크 없이 돌아가야 한다(mock, fixture). live 검증과 fixture 검증을 구분해 기록한다.
- 구현하지 않은 수집기를 "0건 성공"으로 처리하지 않는다. 명시적 오류로 남긴다.
- 자가 개선(프롬프트·파서·검색 설정 변경)은 회귀 테스트 통과 후 사람이 승인해야 반영한다.
