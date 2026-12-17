# harual-site

하루알 안내 페이지 (`harual.co.kr`) — 지엠코퍼레이션

## 브랜치 `site-v2` (비공개 작업본)

대표님 공개 지시 전까지 `main`에 머지하지 않습니다. 현재 `harual.co.kr` 공개 화면(`main`)과 `privacy.html` · `terms.html`은 그대로 유지됩니다.

### 페이지 구성
- `/` — 홈 (`숙제 채점과 오답노트, 하루알`)
- `/grading/` — 바로 채점
- `/wrong-answer/` — 오답노트
- `/pet/` — 알에서 펫까지
- `/family/` — 가족이 함께
- `/safety/` — 아이 정보와 안전
- `/faq/` — 자주 묻는 질문 (12문항)
- `/privacy.html`, `/terms.html` — 기존 URL·법적 본문 유지

### 스토어 다운로드 버튼 1줄 전환
`assets/site-config.js` 상단 한 줄만 바꾸면 전체 페이지의 다운로드 버튼이 Google Play 링크(`https://play.google.com/store/apps/details?id=kr.co.harual.app`)로 열립니다.

```js
const STORE_LIVE = true; // 출시 전에는 false ("출시 준비 중" 표시)
```

### 대표님 공개 지시 후 체크리스트
1. 7개 소개 페이지(`/`, `/grading/`, `/wrong-answer/`, `/pet/`, `/family/`, `/safety/`, `/faq/`)의 `<meta name="robots" content="noindex, nofollow">` 제거
2. `robots.txt` 및 `sitemap.xml` 추가
3. 스토어 등록이 끝났다면 `assets/site-config.js`의 `STORE_LIVE = true`로 전환
4. `main` 머지 후 네이버 서치어드바이저 · 구글 서치콘솔 등록 및 사이트맵 제출

### 로컬 점검 실행
```powershell
powershell -ExecutionPolicy Bypass -File scripts/verify-site.ps1
```
