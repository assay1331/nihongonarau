# 스크린샷 일본어 읽기

스크린샷 속 일본어 단어를 누르면 읽는 법, 뜻, 한자, 예문을 보여 주는 웹앱입니다.

```
index.html        ← GitHub Pages에 올라가는 웹페이지
worker/worker.js  ← Anthropic API를 대신 호출하는 서버 (Cloudflare Workers)
worker/wrangler.toml
```

API 키는 **Worker에만** 저장됩니다. `index.html`에는 절대 넣지 마세요. GitHub에 올라가면 누구나 볼 수 있습니다.

---

## 1. Anthropic API 키 만들기

1. https://console.anthropic.com 에 가입하고 결제 수단을 등록합니다.
2. **API Keys** → **Create Key** 로 키를 만들고 복사해 둡니다.
3. 가능하면 **월 사용 한도(Spend limit)** 를 정해 두세요. 링크가 퍼져도 비용이 한도를 넘지 않습니다.

## 2. Worker 배포하기 (Cloudflare, 무료 요금제로 충분)

컴퓨터에 Node.js가 있어야 합니다.

```bash
cd worker
npx wrangler login                      # Cloudflare 계정으로 로그인
npx wrangler secret put ANTHROPIC_API_KEY   # 1번에서 만든 키 붙여넣기
npx wrangler deploy
```

배포가 끝나면 `https://furigana-api.<계정>.workers.dev` 같은 주소가 나옵니다. 복사해 두세요.

`wrangler.toml`의 `ALLOWED_ORIGIN`을 내 GitHub Pages 주소(예: `https://my-id.github.io`)로 바꾸고 `npx wrangler deploy`를 한 번 더 실행하면, 다른 사이트에서는 이 Worker를 쓸 수 없게 됩니다.

## 3. GitHub Pages에 올리기

1. `index.html` 맨 위쪽의 아래 줄을 2번에서 받은 주소로 바꿉니다.
   ```js
   const API_URL="https://YOUR-WORKER-NAME.YOUR-ACCOUNT.workers.dev";
   ```
2. GitHub에서 새 저장소(예: `furigana`)를 만들고 `index.html`과 `README.md`, `worker` 폴더를 올립니다.
3. 저장소 **Settings → Pages** 에서 Source를 **Deploy from a branch**, Branch를 `main` / `/(root)` 로 정하고 저장합니다.
4. 1~2분 뒤 `https://<내 아이디>.github.io/furigana/` 로 접속할 수 있습니다.

## 비용과 주의할 점

- 사진 한 장을 분석할 때 AI를 2번 부르고, 단어를 열 때마다 1번 더 부릅니다. 사용량만큼 Anthropic 요금이 나옵니다.
- 링크를 받은 누구나 쓸 수 있으므로 1번의 **사용 한도 설정**을 꼭 해 두세요.
- 더 저렴하게 쓰려면 `wrangler.toml`의 `MODEL`을 더 작은 모델(예: `claude-haiku-5-5`)로 바꿀 수 있습니다. 대신 글자 위치 정확도가 떨어질 수 있습니다.
