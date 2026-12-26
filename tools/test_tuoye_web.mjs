// node --test tools/test_tuoye_web.mjs。执行正式加载页的脚本，模拟引擎的分片请求与宿主存储。
import assert from "node:assert/strict"
import { createHash, webcrypto } from "node:crypto"
import { readFileSync } from "node:fs"
import { test } from "node:test"
import { runInNewContext } from "node:vm"
import { gzipSync } from "node:zlib"
import { setImmediate as flush, setTimeout as wait } from "node:timers/promises"

const html = readFileSync(new URL("../tuoye/web/shell.html", import.meta.url), "utf8")
const script = html.split("<script>")[1].split("    begin().catch")[0]
const text = "鹿背夜市"
const zip = gzipSync(text)
const chunks = [zip.subarray(0, 20), zip.subarray(20)]
const parts = chunks.map((bytes, i) =>
  "index.pck." + i + ".bin?v=" + createHash("sha256").update(bytes).digest("hex").slice(0, 16))
const pieces = {"index.pck": {parts, size: zip.length, chunkSize: 20}}
const music = Object.fromEntries(["a","b"].map(id => [id, {
  url: "music_" + id + ".ogg?v=" + createHash("sha256").update(new Uint8Array([1,2,3])).digest("hex").slice(0,16),
  size: 3
}]))

function page(fetch, options = {}) {
  const elements = {}
  const window = {fetch, crypto: webcrypto, DecompressionStream, AbortController, ...options}
  window.top = window.self = window
  const context = {
    window, document: {querySelector(id) {
      return elements[id] ??= {value: 0, hidden: true, addEventListener() {}}
    }},
    AbortController, Blob, DecompressionStream, Response, clearTimeout,
    setTimeout: fn => setTimeout(fn, 100),
    $GODOT_CONFIG: {}, $GODOT_THREADS_ENABLED: false
  }
  runInNewContext(script.replace("{} /* TUOYE_PARTS */", JSON.stringify(pieces))
    .replace("{} /* TUOYE_MUSIC */", JSON.stringify(music)) +
    "\nthis.launch = begin; this.load = loadParts; this.connect = connectSave; this.part = downloadPart", context)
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

test("排队不计入传输超时，成功和失败都会释放下载位", {timeout: 2000}, async () => {
  const pending = []
  let started
  const allStarted = new Promise(resolve => { started = resolve })
  const {context} = page(() => new Promise(resolve => {
    pending.push(resolve)
    if (pending.length === 6) started()
  }))
  const results = Promise.allSettled(Array.from({length: 6}, () => context.part(parts[0], 20)))
  assert.equal(pending.length, 4)
  pending[0](new Response("", {status: 503}))
  pending[1](new Response(chunks[0]))
  await allStarted
  assert.equal(pending.length, 6)
  for (const resolve of pending.slice(2)) resolve(new Response(chunks[0]))
  assert.deepEqual((await results).map(r => r.status), ["rejected", ...Array(5).fill("fulfilled")])
})

function host(get, set) {
  const db = {doc: () => ({get, set})}
  return {claude: {use: async key => key === "db" ? db : {isOwner: async () => true}}}
}

test("音乐静音中止浏览器请求，重开时丢弃先前的响应", async () => {
  const pending = [], heard = []
  const {window} = page((file, init) => new Promise(resolve => pending.push({file, init, resolve})))
  const play = id => window.tuoyeMusic.load(id, bytes => heard.push([...bytes]))
  const a = play("a"), b = play("b")
  window.tuoyeMusic.cancel()
  assert.ok(pending.every(req => req.init.signal.aborted))
  const next = play("a")
  assert.equal(pending[2].file, music.a.url)
  pending[0].resolve(new Response("old"))
  pending[1].resolve(new Response("old"))
  pending[2].resolve(new Response(new Uint8Array([1, 2, 3])))
  await Promise.all([a, b, next])
  assert.deepEqual(heard, [[1, 2, 3]])
})

test("网页音乐拒绝错误状态、过短、过长与等长坏缓存，第二次绕过缓存", async () => {
  for (const [status, body] of [[404, "x"], [206, "x"], [200, "x"], [200, "long"], [200, "bad"]]) {
    const cache = [], sizes = []
    const {window} = page((file, init) => {
      cache.push(init.cache)
      return cache.length === 1 ? new Response(body, {status}) : new Response(new Uint8Array([1,2,3]))
    })
    for (let n=0; n<2; n++) await window.tuoyeMusic.load("a", data => sizes.push(data.length))
    assert.deepEqual(sizes, [0, 3])
    assert.deepEqual(cache, ["default", "reload"])
  }
})

test("按写入成功的顺序轮换备份，失败可重试，同内容不重复保存", async () => {
  const saves = []
  const {context, window} = page(null, host(async () => ({data: () => ({current: "A", previous: "Z"})}),
    async ({current, previous}) => {
      saves.push([current, previous])
      if (current === "B") throw new Error("离线")
    }))
  await context.connect()
  const progress = window.tuoyeProgress
  for (const value of ["A", "B", "C", "C", "D"]) progress.write(value)
  await flush()
  assert.deepEqual(saves, [["B", "A"], ["C", "A"], ["D", "C"]])
  progress.write("B")
  await flush()
  assert.equal(progress.current, "D")
  progress.write("B")
  await flush()
  assert.deepEqual(saves.slice(3), [["B", "D"], ["B", "D"]])
})

test("从备份恢复后首次保存失败仍保留好档", async () => {
  const backups = []
  const {context, window} = page(null, host(async () => ({data: () => ({current: "坏", previous: "好"})}),
    async ({previous}) => {
      backups.push(previous)
      if (backups.length === 1) throw new Error()
    }))
  await context.connect()
  window.tuoyeProgress.write("一", true)
  window.tuoyeProgress.write("二")
  window.tuoyeProgress.write("三")
  await flush()
  assert.deepEqual(backups, ["好", "好", "二"])
})

test("写入迟迟不返回时提示未保存，不越过旧请求，最新进度确认后清除提示", async () => {
  const saves = []
  let complete
  const {context, window} = page(null, host(async () => ({data: () => ({current: "A"})}),
    async ({current, previous}) => {
      saves.push([current, previous])
      if (current === "B") return new Promise(resolve => { complete = resolve })
      if (current === "D") throw new Error("离线")
    }))
  await context.connect()
  const progress = window.tuoyeProgress
  const notice = context.document.querySelector("#saveWarning")
  progress.write("B")
  progress.write("C")
  await wait(125)
  assert.equal(notice.hidden, false)
  assert.match(notice.textContent, /仍在保存/)
  assert.deepEqual(saves, [["B", "A"]])
  complete()
  await flush()
  assert.equal(notice.hidden, true)
  assert.deepEqual(saves, [["B", "A"], ["C", "B"]])
  progress.write("D")
  await flush()
  assert.equal(notice.hidden, false)
  assert.match(notice.textContent, /保存失败/)
  progress.write("E")
  await flush()
  assert.equal(notice.hidden, true)
  assert.deepEqual(saves.at(-1), ["E", "C"])
})

for (const retry of [true, false]) {
  test("读档超时后" + (retry ? "重试" : "临时试玩") + "，旧响应不能覆盖新进度", async () => {
    let late, calls = 0, reads = 0, writes = 0
    const {context, elements, window} = page(async name => {
      calls++
      return new Response(chunks[parts.indexOf(name)])
    }, host(async () => {
      if (++reads === 1) return new Promise(resolve => { late = resolve })
      return {data: () => ({current: "原档"})}
    }, async () => { writes++ }))
    context.Engine = class {
      static getMissingFeatures() { return [] }
      async startGame() {
        assert.equal(await (await window.fetch("index.pck")).text(), text)
      }
    }
    const done = context.launch()
    await flush()
    assert.equal(calls, 2)
    assert.equal(reads, 1)
    await wait(120)
    assert.equal(elements["#retry"].hidden, false)
    elements[retry ? "#retry" : "#temporary"].onclick()
    await done
    assert.equal(calls, 2)
    assert.equal(window.tuoyeProgress.current, retry ? "原档" : "")
    window.tuoyeProgress.write("新档")
    late({data: () => ({current: "迟到的旧档"})})
    await flush()
    assert.equal(window.tuoyeProgress.current, "新档")
    assert.equal(writes, Number(retry))
  })
}
