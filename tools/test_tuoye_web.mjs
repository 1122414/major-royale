// node --test tools/test_tuoye_web.mjs。执行正式加载页的脚本，模拟引擎的分片请求与宿主存储。
import assert from "node:assert/strict"
import { createHash, webcrypto } from "node:crypto"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { runInNewContext } from "node:vm"
import { gzipSync } from "node:zlib"

const html = readFileSync(new URL("../tuoye/web/shell.html", import.meta.url), "utf8")
const script = html.split("<script>")[1].split("    begin().catch")[0]
const text = "鹿背夜市"
const zip = gzipSync(text)
const chunks = [zip.subarray(0, 20), zip.subarray(20)]
const parts = chunks.map((bytes, i) =>
  "index.pck." + i + ".bin?v=" + createHash("sha256").update(bytes).digest("hex").slice(0, 16))
const pieces = {"index.pck": {parts, size: zip.length, chunkSize: 20}}

function page(fetch, options = {}) {
  const elements = {}
  const window = {fetch, crypto: webcrypto, DecompressionStream, AbortController, ...options}
  window.top = window.self = window
  const context = {
    window, document: {querySelector(id) {
      return elements[id] ??= {value: 0, hidden: true, addEventListener() {}}
    }},
    AbortController, Blob, DecompressionStream, Response, clearTimeout,
    setTimeout: (fn, ms) => setTimeout(fn, Math.min(ms, 100)).unref(),
    $GODOT_CONFIG: {}, $GODOT_THREADS_ENABLED: false
  }
  runInNewContext(script.replace("{} /* TUOYE_PARTS */", JSON.stringify(pieces)) +
    "\nthis.launch = begin; this.load = loadParts", context)
  return {window, elements, context}
}

for (const fault of ["截短", "等长损坏", "过长", "HTTP 503", "传输中断"]) {
  test(fault + "后仅重新获取坏片，绕开坏缓存", async () => {
    const calls = [0, 0]
    const {context, elements} = page(async (url, init) => {
      const i = parts.indexOf(url)
      calls[i]++
      if (i === 0 || calls[i] > 1) {
        if (i === 1) assert.equal(init.cache, "reload")
        return new Response(chunks[i])
      }
      if (fault === "截短") return new Response(chunks[i].subarray(1))
      if (fault === "过长") return new Response(zip)
      if (fault === "等长损坏") return new Response(new Uint8Array(chunks[i].length))
      if (fault === "HTTP 503") return new Response("", {status: 503})
      return new Response(new ReadableStream({start(controller) {
        controller.enqueue(chunks[i].subarray(0, 2))
        init.signal.addEventListener("abort", () => controller.error(init.signal.reason))
      }}))
    })
    await assert.rejects(context.load("index.pck"), /下载中断/)
    assert.ok(elements["#progress"].value < 100)
    const result = await Promise.all([context.load("index.pck"), context.load("index.pck")])
    for (const response of result) assert.equal(await response.text(), text)
    assert.deepEqual(calls, [1, 2])
    assert.equal(elements["#progress"].value, 100)
  })
}

test("普通请求保留参数，无法流式解压时使用原包，退出后恢复 fetch", async () => {
  const original = async (file, init) => new Response(file + init.method)
  const {context, window} = page(original, {DecompressionStream: undefined})
  const response = await context.load("music.ogg", {method: "GET"})
  assert.equal(await response.text(), "music.oggGET")
  context.Engine = class {
    static getMissingFeatures() { return [] }
    async startGame() { assert.equal(window.fetch, original) }
  }
  await context.launch()
  assert.equal(window.fetch, original)
})
