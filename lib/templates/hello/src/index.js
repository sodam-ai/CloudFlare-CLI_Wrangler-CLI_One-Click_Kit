export default {
  async fetch() {
    // 아래 인사말을 바꾸고 다시 올리면 인터넷 화면이 바뀝니다.
    return new Response("안녕하세요! 내 첫 Cloudflare Worker 입니다.", {
      headers: { "content-type": "text/plain; charset=utf-8" },
    });
  },
};
