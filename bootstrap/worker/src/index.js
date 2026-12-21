const UPSTREAM_URL =
  "https://raw.githubusercontent.com/minhuw/dotfiles/main/bootstrap/linux.sh";
const SOURCE_URL =
  "https://github.com/minhuw/dotfiles/blob/main/bootstrap/linux.sh";
const CACHE_TTL_SECONDS = 60;

export default {
  async fetch(request) {
    const url = new URL(request.url);

    if (url.protocol === "http:") {
      url.protocol = "https:";
      return Response.redirect(url.toString(), 301);
    }

    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method Not Allowed\n", {
        status: 405,
        headers: {
          Allow: "GET, HEAD",
          "Content-Type": "text/plain; charset=utf-8",
        },
      });
    }

    if (url.pathname === "/health") {
      return Response.json({
        ok: true,
        target: "linux",
        source: SOURCE_URL,
      });
    }

    if (url.pathname !== "/" && url.pathname !== "/linux.sh") {
      return new Response("Not Found\n", {
        status: 404,
        headers: { "Content-Type": "text/plain; charset=utf-8" },
      });
    }

    let upstream;
    try {
      upstream = await fetch(UPSTREAM_URL, {
        headers: { "User-Agent": "boost.minhuw.dev" },
        cf: {
          cacheTtl: CACHE_TTL_SECONDS,
          cacheEverything: true,
        },
      });
    } catch (error) {
      console.error(
        JSON.stringify({
          event: "bootstrap_upstream_error",
          path: url.pathname,
          message: error instanceof Error ? error.message : String(error),
        })
      );
      return new Response("Upstream unavailable\n", {
        status: 502,
        headers: { "Content-Type": "text/plain; charset=utf-8" },
      });
    }

    if (!upstream.ok) {
      console.error(
        JSON.stringify({
          event: "bootstrap_upstream_status",
          path: url.pathname,
          status: upstream.status,
        })
      );
      await upstream.body?.cancel();
      return new Response("Failed to fetch bootstrap script\n", {
        status: 502,
        headers: { "Content-Type": "text/plain; charset=utf-8" },
      });
    }

    console.log(
      JSON.stringify({
        event: "bootstrap_served",
        method: request.method,
        path: url.pathname,
      })
    );

    const headers = new Headers({
      "Content-Type": "text/x-shellscript; charset=utf-8",
      "Cache-Control": `public, max-age=${CACHE_TTL_SECONDS}`,
      "X-Content-Type-Options": "nosniff",
      "X-Bootstrap-Source": SOURCE_URL,
    });

    if (request.method === "HEAD") {
      await upstream.body?.cancel();
      return new Response(null, { status: 200, headers });
    }

    return new Response(upstream.body, {
      status: 200,
      headers,
    });
  },
};
