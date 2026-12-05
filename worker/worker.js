// Cloudflare Worker: 브라우저 대신 Anthropic API를 호출하는 중계 서버
// API 키는 Cloudflare의 비밀 변수(ANTHROPIC_API_KEY)에만 저장되고, 웹페이지에는 절대 노출되지 않습니다.

const MAX_BODY = 8 * 1024 * 1024; // 요청 최대 8MB (스크린샷 2장 정도)

export default {
  async fetch(req, env) {
    const origin = req.headers.get("Origin") || "";
    const allowed = (env.ALLOWED_ORIGIN || "").split(",").map(s => s.trim()).filter(Boolean);
    // iPhone 앱은 Origin이 없으므로 앱 전용 값(APP_KEY)으로 구분합니다
    const fromApp = !!env.APP_KEY && req.headers.get("x-app-key") === env.APP_KEY;
    const ok = fromApp || allowed.length === 0 || allowed.includes(origin);
    const cors = {
      "Access-Control-Allow-Origin": ok ? (origin || "*") : allowed[0] || "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "content-type, x-app-key",
      "Vary": "Origin",
    };

    if (req.method === "OPTIONS") return new Response(null, { headers: cors });
    if (req.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });
    if (!ok) return new Response("Forbidden origin", { status: 403, headers: cors });
    if (!env.ANTHROPIC_API_KEY) return new Response("ANTHROPIC_API_KEY is not set", { status: 500, headers: cors });

    const len = Number(req.headers.get("content-length") || 0);
    if (len > MAX_BODY) return new Response("Request too large", { status: 413, headers: cors });

    let body;
    try { body = await req.json(); } catch { return new Response("Bad JSON", { status: 400, headers: cors }); }

    // 페이지가 보낸 내용 중 필요한 것만 골라서 전달 (모델·토큰 한도는 서버가 정함)
    const messages = Array.isArray(body.messages) ? body.messages.filter(m => m && m.role === "user").slice(0, 1) : [];
    if (!messages.length) return new Response("No message", { status: 400, headers: cors });
    for (const m of messages) {
      if (!Array.isArray(m.content)) return new Response("Bad content", { status: 400, headers: cors });
      m.content = m.content.filter(c => c && (c.type === "text" || c.type === "image")).slice(0, 4);
    }

    const payload = {
      model: env.MODEL || "claude-sonnet-5-5",
      max_tokens: Math.min(Number(body.max_tokens) || 4000, Number(env.MAX_TOKENS || 8000)),
      messages,
      stream: !!body.stream,
    };

    const r = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "x-api-key": env.ANTHROPIC_API_KEY,
        "anthropic-version": "2023-06-01",
        "content-type": "application/json",
      },
      body: JSON.stringify(payload),
    });

    const headers = new Headers(cors);
    headers.set("content-type", r.headers.get("content-type") || "application/json");
    headers.set("cache-control", "no-store");
    return new Response(r.body, { status: r.status, headers });
  },
};
