// The toys on the page. Each one moves only while something happens to it, then comes to rest.
(() => {
  const $ = id => document.getElementById(id), root = document.documentElement
  const system = matchMedia("(prefers-color-scheme: light)"), still = matchMedia("(prefers-reduced-motion: reduce)")
  const clamp = (v, a = 0, b = 1) => Math.min(Math.max(v, a), b)
  const jitter = n => { const v = Math.sin(n * 127.1 + 311.7) * 43758.5453; return v - Math.floor(v) }
  const look = () => root.dataset.theme || (system.matches ? "light" : "dark")
  let ink = {}
  function readInk() {
    const s = getComputedStyle(root), c = n => s.getPropertyValue(n).trim()
    const rgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16))
    ink = { dark: look() === "dark", text: c("--text"), muted: c("--muted"), line: c("--line"), fill: c("--fill"), bg: c("--bg"), on: c("--on") }
    ink.textRGB = rgb(ink.text); ink.fillRGB = rgb(ink.fill)
  }
  readInk()

  // ---- Sound, off until asked for ----
  let air = null, loud = false
  function tone(from, to, long, gain, type = "sine") {
    if (!loud) return
    const t = air.currentTime, o = air.createOscillator(), g = air.createGain()
    o.type = type; o.frequency.setValueAtTime(from, t); o.frequency.exponentialRampToValueAtTime(to, t + long)
    g.gain.setValueAtTime(gain, t); g.gain.exponentialRampToValueAtTime(.0001, t + long)
    o.connect(g).connect(air.destination); o.start(t); o.stop(t + long)
  }
  function hiss(long, gain, pitch) {
    if (!loud) return
    const n = Math.ceil(air.sampleRate * long), b = air.createBuffer(1, n, air.sampleRate), d = b.getChannelData(0)
    for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / n) ** 2
    const s = air.createBufferSource(), f = air.createBiquadFilter(), g = air.createGain()
    s.buffer = b; f.type = "lowpass"; f.frequency.value = pitch; g.gain.value = gain
    s.connect(f).connect(g).connect(air.destination); s.start()
  }
  const thud = heavy => { tone(150 - heavy * 80, 38, .18 + heavy * .35, .25 + heavy * .3); hiss(.06 + heavy * .2, .12 + heavy * .2, 900) }
  const plip = () => { const f = 500 + Math.random() * 400; tone(f, f * 2.1, .07, .07) }
  $("sound").addEventListener("click", () => {
    air ||= new AudioContext(); air.resume(); loud = !loud
    $("sound").textContent = loud ? "mute" : "unmute"
    $("sound").setAttribute("aria-label", loud ? "Mute sound" : "Unmute sound")
    thud(.2)
  })

  // ---- One clock for all toys ----
  const toys = []
  let ticking = false, before = 0
  function toy(canvas, { size, step, draw, seen }) {
    const t = { canvas, step, draw, awake: false, near: false, met: false }
    t.fit = () => { if (canvas.clientWidth) { size(canvas.clientWidth, canvas.clientHeight); draw() } }
    t.wake = () => {
      if (still.matches) { for (let i = 0; i < 900 && step(1 / 60); i++); draw(); return }
      t.awake = true
      if (!ticking) { ticking = true; before = 0; requestAnimationFrame(tick) }
    }
    new ResizeObserver(t.fit).observe(canvas)
    new IntersectionObserver(([e]) => {
      t.near = e.isIntersecting
      if (!t.near) return
      if (!t.met) { t.met = true; seen?.() }
      if (t.awake) t.wake()
    }, { threshold: .15 }).observe(canvas)
    toys.push(t)
    return t
  }
  function tick(now) {
    const dt = before ? Math.min((now - before) / 1000, .034) : 1 / 60
    before = now; ticking = false
    for (const t of toys) if (t.awake && t.near) { t.awake = t.step(dt); t.draw(); if (t.awake) ticking = true }
    if (ticking) requestAnimationFrame(tick)
  }
  const redraw = () => { readInk(); for (const t of toys) t.fit() }

  // ---- Printing in dots ----
  const BAYER = [0, 32, 8, 40, 2, 34, 10, 42, 48, 16, 56, 24, 50, 18, 58, 26, 12, 44, 4, 36, 14, 46, 6, 38, 60, 28, 52, 20, 62, 30, 54, 22, 3, 35, 11, 43, 1, 33, 9, 41, 51, 19, 59, 27, 49, 17, 57, 25, 15, 47, 7, 39, 13, 45, 5, 37, 63, 31, 55, 23, 61, 29, 53, 21].map(v => (v + .5) / 64)
  const DOT = 2
  function press(canvas) {
    const out = canvas.getContext("2d"), plate = document.createElement("canvas"), g = plate.getContext("2d", { willReadFrequently: true })
    return {
      g,
      size(w, h) { for (const c of [canvas, plate]) { c.width = Math.ceil(w / DOT); c.height = Math.ceil(h / DOT) } },
      // Draws in greys and red, then leaves only dots: of paper on black, or of ink on paper.
      print(scene) {
        const { width: w, height: h } = plate
        g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, w, h); g.setTransform(1 / DOT, 0, 0, 1 / DOT, 0, 0)
        scene(g)
        const im = g.getImageData(0, 0, w, h), d = im.data
        for (let i = 0, y = 0; y < h; y++) for (let x = 0; x < w; x++, i += 4) {
          const t = BAYER[(y & 7) * 8 + (x & 7)], r = d[i], e = d[i + 1]
          const red = r > e * 1.7 + 20, v = red ? r / 255 : e / 255
          const on = d[i + 3] > 110 && (red || ink.dark ? v > t : v < t), c = red ? ink.fillRGB : ink.textRGB
          d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2]; d[i + 3] = on ? 255 : 0
        }
        out.putImageData(im, 0, 0)
      }
    }
  }
  const metal = (g, x0, y0, x1, y1, a = "#333", b = "#eee", c = "#555") => { const m = g.createLinearGradient(x0, y0, x1, y1); m.addColorStop(0, ink.dark ? a : "#555"); m.addColorStop(.4, ink.dark ? b : "#b4b4b4"); m.addColorStop(1, ink.dark ? c : "#333"); return m }
  const RED = "#ff0000"
  function bookmark(g, x, y, k) {
    g.fillStyle = RED; g.beginPath()
    g.moveTo(x, y); g.lineTo(x + 66 * k, y); g.lineTo(x + 66 * k, y + 89 * k); g.arc(x + 55 * k, y + 89 * k, 11 * k, 0, Math.PI)
    g.lineTo(x + 44 * k, y + 70 * k); g.lineTo(x + 33 * k, y + 58 * k); g.lineTo(x, y + 82 * k); g.fill()
  }

  // ---- The wet stamp ----
  {
    const canvas = $("drip"), g = canvas.getContext("2d"), sheet = $("sheet"), slab = sheet.querySelector(".slab"), shot = sheet.querySelector(".shot")
    let W = 0, H = 0, k = 1, drips = [], drops = [], stains = []
    function place() {
      const top = slab.offsetTop + slab.offsetHeight - 9, h = shot.offsetTop - top + 1
      canvas.style.top = top + "px"
      if (canvas.style.height !== h + "px") canvas.style.height = h + "px"
    }
    const drip = toy(canvas, {
      size(w) {
        place()
        const r = Math.min(devicePixelRatio || 1, 2); H = canvas.clientHeight
        canvas.width = w * r; canvas.height = H * r; g.setTransform(r, 0, 0, r, 0, 0)
        if (w === W) return
        W = w; k = clamp(W / 1100, .5, 1); drips = []; stains = []; drops = []
        for (let x = 22 * k, n = 0; x < W - 22 * k; n++) {
          const r2 = (3.5 + jitter(n * 7 + 2) * 6) * k
          drips.push({ x, r: r2, len: 0, v: 0, aim: jitter(n * 3 + 11) > .62 ? (16 + jitter(n * 5 + 1) * 52) * k : 0 })
          x += (22 + jitter(n * 13 + 4) * 34) * k
        }
        drip?.wake()
      },
      step(dt) {
        let moving = false
        for (const d of drips) {
          const was = d.len
          d.len += (d.aim - d.len) * Math.min(dt * (1.1 + d.r * .12), 1)
          if (d.len > 78 * k) { drops.push({ x: d.x, y: d.len, r: d.r * 1.15, v: 60 }); d.len *= .35; d.aim = (10 + Math.random() * 30) * k; moving = true }
          if (Math.abs(d.len - was) > .02) moving = true
        }
        for (const d of drops) {
          d.v += 1500 * dt; d.y += d.v * dt
          if (d.y > H - 2) { d.gone = true; plip(); stains.push({ x: d.x, w: d.r * (2 + Math.random() * 1.6) }); if (stains.length > 40) stains.shift() }
        }
        drops = drops.filter(d => !d.gone)
        return moving || drops.length > 0
      },
      draw() {
        g.clearRect(0, 0, W, H); g.fillStyle = ink.fill
        for (const d of drips) if (d.len > 1) {
          const { x, r, len } = d, neck = r * .62, foot = Math.min(len * .55, r * 3), ball = Math.max(len - r, r * .3)
          g.beginPath(); g.moveTo(x - r * 2.6, 0)
          g.bezierCurveTo(x - r, 0, x - neck, foot * .5, x - neck, foot)
          g.bezierCurveTo(x - neck, ball - r, x - r, ball - r * .6, x - r, ball)
          g.arc(x, ball, r, Math.PI, 0, true)
          g.bezierCurveTo(x + r, ball - r * .6, x + neck, ball - r, x + neck, foot)
          g.bezierCurveTo(x + neck, foot * .5, x + r, 0, x + r * 2.6, 0); g.fill()
        }
        for (const d of drops) { g.beginPath(); g.moveTo(d.x, d.y - d.r * 3.4); g.quadraticCurveTo(d.x + d.r * .6, d.y - d.r, d.x + d.r, d.y); g.arc(d.x, d.y, d.r, 0, Math.PI); g.quadraticCurveTo(d.x - d.r * .6, d.y - d.r, d.x, d.y - d.r * 3.4); g.fill() }
        for (const s of stains) { g.beginPath(); g.ellipse(s.x, H, s.w, 3.2, 0, Math.PI, 0); g.fill() }
      }
    })
    new ResizeObserver(place).observe(sheet)
    const feed = (e, much) => {
      const x = e.clientX - slab.getBoundingClientRect().left
      for (const d of drips) { const near = 1 - Math.abs(d.x - x) / (70 * k); if (near > 0) d.aim = Math.min(d.aim + near * much * k, 110 * k) }
      drip.wake()
    }
    slab.addEventListener("pointermove", e => feed(e, 5))
    slab.addEventListener("pointerdown", e => { thud(.35); feed(e, 90) })
  }

  // ---- The scale ----
  {
    const canvas = $("scale"), p = press(canvas), OURS = 6.67
    const THINGS = {
      song: { mb: 9.6, say: () => "9.6 MB. The song is heavier." },
      floppy: { mb: 1.474, most: 5, say: n => n < 5 ? `${n} ${n > 1 ? "floppies hold" : "floppy holds"} ${(n * 1.474).toFixed(1)} MB. bloodmark is still heavier.` : "5 floppies hold 7.4 MB, so bloodmark would come on five." },
      obsidian: { mb: 504, say: () => "504 MB. That's about 75 bloodmarks. Sorry, bloodmark." }
    }
    let W = 0, H = 0, L = 0, k = 1, th = -.3, thv = 0, kind = "song", load = []
    const app = { up: 0, v: 0, turn: 0, spin: 0 }
    const hang = side => { const y = 92 * k + side * Math.sin(th) * L; return { x: W / 2 + side * Math.cos(th) * L, y, pan: y + 134 * k } }
    function put() {
      const t = THINGS[kind]
      load.push({ up: 260 + Math.random() * 30, v: 0, n: load.length })
      $("weight").textContent = t.say(load.length)
      scale.wake()
    }
    const scale = toy(canvas, {
      seen: put,
      size(w, h) { W = w; H = h; k = h / 404; L = Math.min(w * .31, 250 * k); p.size(w, h) },
      step(dt) {
        const t = THINGS[kind]
        for (const b of load) if (!b.down) {
          b.v += 1700 * dt; b.up -= b.v * dt
          if (b.up <= 0) {
            b.up = 0; b.down = true
            const heavy = kind === "obsidian" ? 1 : kind === "song" ? .4 : .1
            thud(heavy); thv += heavy * 1.5
            if (kind === "obsidian") { app.v = 560; app.spin = 7.5 }
          }
        }
        const right = load.filter(b => b.down).length * t.mb, aim = .31 * Math.tanh(3.2 * (right - OURS) / (right + OURS))
        thv += ((aim - th) * 30 - thv * 3.4) * dt; th += thv * dt
        if (Math.abs(th) > .36) { th = Math.sign(th) * .36; thv *= -.3 }
        if (app.v || app.up) {
          app.up += app.v * dt; app.v -= 980 * dt; app.turn += app.spin * dt
          if (app.up <= 0) { app.up = app.v = app.spin = app.turn = 0; thud(.25) }
        }
        return Math.abs(thv) > .003 || Math.abs(aim - th) > .002 || load.some(b => !b.down) || app.up > 0
      },
      draw() {
        if (!W) return
        p.print(g => {
          const cx = W / 2, top = 92 * k, floor = H - 14 * k
          // The stand.
          g.fillStyle = metal(g, cx - 9 * k, 0, cx + 9 * k, 0); g.fillRect(cx - 6 * k, top, 12 * k, floor - top - 14 * k)
          g.beginPath(); g.ellipse(cx, floor - 16 * k, 24 * k, 9 * k, 0, 0, 7); g.fill()
          g.fillStyle = metal(g, cx - 92 * k, 0, cx + 92 * k, 0, "#222", "#ddd", "#333")
          g.beginPath(); g.moveTo(cx - 92 * k, floor); g.quadraticCurveTo(cx - 80 * k, floor - 18 * k, cx, floor - 20 * k); g.quadraticCurveTo(cx + 80 * k, floor - 18 * k, cx + 92 * k, floor); g.fill()
          // The beam, with its needle.
          g.save(); g.translate(cx, top); g.rotate(th)
          g.fillStyle = metal(g, 0, -10 * k, 0, 12 * k, "#aaa", "#fff", "#333")
          g.beginPath(); g.moveTo(-L, -3 * k); g.quadraticCurveTo(-L * .4, -5 * k, 0, -15 * k); g.quadraticCurveTo(L * .4, -5 * k, L, -3 * k); g.lineTo(L, 3 * k); g.quadraticCurveTo(L * .4, 5 * k, 0, 11 * k); g.quadraticCurveTo(-L * .4, 5 * k, -L, 3 * k); g.fill()
          g.fillStyle = RED; g.beginPath(); g.moveTo(-3.5 * k, 0); g.lineTo(0, 74 * k); g.lineTo(3.5 * k, 0); g.fill()
          g.beginPath(); g.arc(0, 0, 7 * k, 0, 7); g.fill(); g.restore()
          const size = Math.min(L * .46, 88 * k)
          for (const side of [-1, 1]) {
            const { x, y, pan } = hang(side)
            g.strokeStyle = ink.dark ? "#ddd" : "#222"; g.lineWidth = DOT
            g.beginPath(); g.moveTo(x - size, pan); g.lineTo(x, y); g.lineTo(x + size, pan); g.stroke()
            const s = size / 88
            if (side < 0) {
              g.save(); g.translate(x, pan - 41 * s - app.up * k); g.rotate(app.turn)
              g.fillStyle = metal(g, -38 * s, -38 * s, 38 * s, 38 * s, "#999", "#555", "#222"); g.beginPath(); g.roundRect(-38 * s, -38 * s, 76 * s, 76 * s, 17 * s); g.fill()
              g.strokeStyle = ink.dark ? "#fff" : "#000"; g.lineWidth = 2.5; g.stroke()
              bookmark(g, -18 * s, -27 * s, .54 * s); g.restore()
            } else for (const b of load) {
              g.save(); g.translate(x, pan - b.up * k)
              if (kind === "song") record(g, 50 * s); else if (kind === "obsidian") rock(g, 84 * s); else floppy(g, b.n, s)
              g.restore()
            }
            g.fillStyle = metal(g, x - size, 0, x + size, 0, "#444", "#fff", "#555")
            g.beginPath(); g.moveTo(x - size - 4 * k, pan); g.lineTo(x + size + 4 * k, pan); g.quadraticCurveTo(x + size * .7, pan + 22 * k, x, pan + 23 * k); g.quadraticCurveTo(x - size * .7, pan + 22 * k, x - size - 4 * k, pan); g.fill()
          }
        })
      }
    })
    function record(g, r) {
      g.translate(0, -r)
      const c = g.createConicGradient(.6, 0, 0);[[0, "#333"], [.1, "#ddd"], [.2, "#333"], [.5, "#2a2a2a"], [.6, "#ccc"], [.7, "#333"], [1, "#333"]].forEach(s => c.addColorStop(...s))
      g.fillStyle = c; g.beginPath(); g.arc(0, 0, r, 0, 7); g.fill()
      g.strokeStyle = ink.dark ? "#fff" : "#000"; g.lineWidth = 2.5; g.stroke()
      g.lineWidth = 1.5; for (const q of [.84, .68, .52]) { g.beginPath(); g.arc(0, 0, r * q, 0, 7); g.stroke() }
      g.fillStyle = RED; g.beginPath(); g.arc(0, 0, r * .36, 0, 7); g.fill()
      g.fillStyle = ink.dark ? "#000" : "#fff"; g.beginPath(); g.arc(0, 0, r * .07, 0, 7); g.fill()
    }
    function floppy(g, n, s) {
      const q = 27 * s
      g.translate([0, -38, 38, -19, 19][n] * s, n > 2 ? -3 * q + 2 : -q); g.rotate([.03, -.05, .06, .05, -.04][n])
      g.fillStyle = metal(g, -q, -q, q, q, "#888", "#666", "#3a3a3a"); g.fillRect(-q, -q, q * 2, q * 2)
      g.strokeStyle = ink.dark ? "#fff" : "#000"; g.lineWidth = 2; g.strokeRect(-q, -q, q * 2, q * 2)
      g.fillStyle = ink.dark ? "#fff" : "#e4e4e4"; g.fillRect(-q * .45, -q, q * .95, q * .62)
      g.fillStyle = "#222"; g.fillRect(q * .1, -q * .9, q * .22, q * .42)
      g.fillStyle = RED; g.fillRect(-q * .7, q * .08, q * 1.4, q * .92)
    }
    // A lump of obsidian, which is volcanic glass.
    function rock(g, r) {
      const P = [[-1, 0], [-.86, -.62], [-.42, -1.22], [.14, -1.42], [.66, -1.02], [1, -.44], [.92, 0], [-.1, -.72], [.4, -.38], [-.46, -.3]]
      for (const [a, b, c, v] of [[0, 1, 9, "#777"], [1, 2, 7, "#eee"], [1, 7, 9, "#444"], [2, 3, 7, "#999"], [3, 4, 7, "#3a3a3a"], [4, 8, 7, "#ccc"], [4, 5, 8, "#555"], [5, 6, 8, "#222"], [7, 8, 9, "#2c2c2c"], [9, 8, 6, "#666"], [0, 9, 6, "#1c1c1c"]]) {
        g.fillStyle = v; g.beginPath(); for (const i of [a, b, c]) g.lineTo(P[i][0] * r, P[i][1] * r); g.fill()
      }
      g.strokeStyle = ink.dark ? "#fff" : "#000"; g.lineWidth = 2.5; g.beginPath(); for (let i = 0; i < 7; i++) g.lineTo(P[i][0] * r, P[i][1] * r); g.closePath(); g.stroke()
    }
    const picks = [...document.querySelectorAll("[data-weigh]")]
    for (const b of picks) b.addEventListener("click", () => {
      const next = b.dataset.weigh
      if (next !== kind || load.length >= (THINGS[kind].most || 1)) load = []
      kind = next
      for (const o of picks) o.setAttribute("aria-pressed", o === b)
      put()
    })
  }

  // ---- The graph, and the links that follow a name ----
  {
    const NOTES = {
      red: ["Red ink", "Twelve grams of {verm}, thirty of {oil}."],
      batch: ["Batch six", "Too much oil. It went brown, unlike {red}."],
      oil: ["Linseed oil", "Cold pressed and aged. Thins {red} and {black}."],
      verm: ["Vermilion", "The pigment in {red}. Grind it twice."],
      black: ["Black ink", "Soot and {oil}. Dries slower than {red}."],
      poster: ["Spring poster", "Two colors: {black}, then {red}, on {news}."],
      press: ["Hand press", "Needs {pack} under the sheet. Made for the {poster}."],
      stamp: ["Rubber stamps", "Cut from an eraser. Tried out on {news}."],
      news: ["Newsprint", "Soaks up everything and forgives nothing. Good for a first {poster}."],
      pack: ["Packing", "Three sheets of {news} behind the {press}."]
    }
    const canvas = $("graph"), g = canvas.getContext("2d"), name = $("name"), list = $("mentions")
    const ids = Object.keys(NOTES), names = Object.fromEntries(ids.map(i => [i, NOTES[i][0]]))
    const linked = i => [...NOTES[i][1].matchAll(/{(\w+)}/g)].map(m => m[1])
    const edges = []
    for (const a of ids) for (const b of linked(a)) if (!edges.some(e => e.includes(a) && e.includes(b))) edges.push([a, b])
    const at = Object.fromEntries(ids.map((i, n) => [i, { x: Math.cos(n * 2.4) * (20 + n * 14), y: Math.sin(n * 2.4) * (20 + n * 11), vx: 0, vy: 0, r: 5 + Math.sqrt(edges.filter(e => e.includes(i)).length) * 2.6 }]))
    let W = 0, H = 0, on = "red", heat = 1, held = null, over = null
    const graph = toy(canvas, {
      size(w, h) { const r = Math.min(devicePixelRatio || 1, 2); W = w; H = h; canvas.width = w * r; canvas.height = h * r; g.setTransform(r, 0, 0, r, 0, 0); heat = Math.max(heat, .6); graph?.wake() },
      step(dt) {
        heat *= Math.exp(-dt * 1.1)
        const far = Math.min(W, H) * .25, f = dt * 60
        for (const a of ids) for (const b of ids) if (a < b) {
          const p = at[a], q = at[b], dx = q.x - p.x || .1, dy = q.y - p.y || .1, d = Math.hypot(dx, dy), s = Math.min(far * far * .034 / (d * d), .6) * heat * f
          p.vx -= dx * s * .5; p.vy -= dy * s * .5; q.vx += dx * s * .5; q.vy += dy * s * .5
        }
        for (const [a, b] of edges) {
          const p = at[a], q = at[b], dx = q.x - p.x, dy = q.y - p.y, d = Math.hypot(dx, dy) || 1, s = (d - far) / d * .035 * heat * f
          p.vx += dx * s; p.vy += dy * s; q.vx -= dx * s; q.vy -= dy * s
        }
        for (const i of ids) {
          const p = at[i]
          if (i === held) { p.vx = p.vy = 0; continue }
          p.vx -= p.x * .011 * heat * f; p.vy -= p.y * .02 * heat * f
          const slow = Math.pow(.86, f); p.vx *= slow; p.vy *= slow
          p.x = clamp(p.x + p.vx * f, -W / 2 + 64, W / 2 - 64); p.y = clamp(p.y + p.vy * f, -H / 2 + 16, H / 2 - 34)
        }
        return held !== null || heat > .02
      },
      draw() {
        g.clearRect(0, 0, W, H); g.save(); g.translate(W / 2, H / 2)
        for (const pass of [false, true]) for (const [a, b] of edges) {
          const hot = a === on || b === on
          if (hot !== pass) continue
          const p = at[a], q = at[b], bend = (jitter(a.length * 31 + b.charCodeAt(0) * 7) - .5) * 26
          g.strokeStyle = hot ? ink.fill : ink.muted; g.globalAlpha = hot ? 1 : .45; g.lineWidth = hot ? 2.2 : 1
          g.beginPath(); g.moveTo(p.x, p.y); g.quadraticCurveTo((p.x + q.x) / 2 + bend, (p.y + q.y) / 2 + bend, q.x, q.y); g.stroke()
        }
        g.globalAlpha = 1; g.textAlign = "center"; g.textBaseline = "middle"
        for (const i of ids) {
          const p = at[i], r = p.r + (i === over ? 2 : 0), n = i.charCodeAt(0)
          // A blot, not a circle.
          g.fillStyle = i === on ? ink.fill : ink.text; g.beginPath()
          for (let a = 0; a < 12; a++) { const t = a / 12 * Math.PI * 2, q = r * (.88 + jitter(n * 17 + a) * .26); g.lineTo(p.x + Math.cos(t) * q, p.y + Math.sin(t) * q) }
          g.fill()
          const y = p.y + r + 15
          g.font = (i === on ? "700 " : "") + "14px Mono, monospace"
          const w = g.measureText(names[i]).width + 12
          if (i === on) {
            g.fillRect(p.x - w / 2, y - 10, w, 20)
            for (let x = 0, m = 0; x < w; x += 7, m++) { g.fillRect(p.x - w / 2 + x, y - 10 - jitter(m * 5 + 1) * 2.5, Math.min(7, w - x), 3); g.fillRect(p.x - w / 2 + x, y + 8 + jitter(m * 9 + 2) * 2.5, Math.min(7, w - x), 3) }
            g.fillStyle = ink.on
          } else { g.fillStyle = ink.bg; g.globalAlpha = .8; g.fillRect(p.x - w / 2, y - 9, w, 18); g.globalAlpha = 1; g.fillStyle = i === over ? ink.text : ink.muted }
          g.fillText(names[i], p.x, y + 1)
        }
        g.restore()
      }
    })
    function write(renamed) {
      list.textContent = ""
      const from = ids.filter(i => linked(i).includes(on))
      for (const i of from) {
        const li = document.createElement("li"), b = document.createElement("button")
        b.type = "button"; b.textContent = names[i]; b.addEventListener("click", () => { pick(i); name.focus({ preventScroll: true }) })
        li.append(b)
        for (const bit of NOTES[i][1].split(/({\w+})/)) {
          const to = bit[0] === "{" && bit.slice(1, -1)
          if (!to) { li.append(bit); continue }
          const m = document.createElement(to === on ? "mark" : "span"); m.textContent = `[[${names[to]}]]`; li.append(m)
        }
        list.append(li)
      }
      const n = from.length, notes = `${n} ${n === 1 ? "note" : "notes"}`
      $("count").textContent = !n ? "No note mentions it yet." : renamed ? `Link rewritten in ${notes}.` : `Mentioned in ${notes}.`
    }
    function pick(i) { on = i; name.value = names[i]; write(); graph.draw() }
    name.addEventListener("input", () => { names[on] = name.value.replace(/[[\]|#^\\/:]/g, "").trim() || "Untitled"; write(true); graph.draw(); tone(900, 700, .03, .03, "square") })
    const where = e => { const b = canvas.getBoundingClientRect(); return { x: e.clientX - b.left - W / 2, y: e.clientY - b.top - H / 2 } }
    const hit = e => { const m = where(e); let best = null, d = 34; for (const i of ids) { const q = Math.min(Math.hypot(at[i].x - m.x, at[i].y - m.y), Math.hypot((at[i].x - m.x) * .5, at[i].y + at[i].r + 15 - m.y) * 1.6); if (q < d) { d = q; best = i } } return best }
    // A finger on a note drags it. Anywhere else it scrolls the page.
    canvas.addEventListener("touchstart", e => { if (hit(e.touches[0])) e.preventDefault() }, { passive: false })
    canvas.addEventListener("pointerdown", e => { const i = hit(e); if (!i) return; held = i; canvas.setPointerCapture(e.pointerId); canvas.classList.add("held"); pick(i); plip(); graph.wake() })
    canvas.addEventListener("pointermove", e => {
      if (held) { const m = where(e); at[held].x = clamp(m.x, -W / 2 + 20, W / 2 - 20); at[held].y = clamp(m.y, -H / 2 + 12, H / 2 - 30); heat = Math.max(heat, .7); graph.wake(); return }
      const i = hit(e); if (i !== over) { over = i; canvas.classList.toggle("on", !!i); graph.draw() }
    })
    for (const t of ["pointerup", "pointercancel"]) canvas.addEventListener(t, () => { held = null; canvas.classList.remove("held") })
    canvas.addEventListener("pointerleave", () => { if (over) { over = null; graph.draw() } })
    write()
    document.fonts.ready.then(() => graph.draw())
  }

  // ---- The globe ----
  {
    const PLACES = [
      ["Mainz", 50, 8.27, "Gutenberg's town. He printed his Bible here around 1455."],
      ["Cheongju", 36.64, 127.49, "Jikji was printed near here in 1377, with movable metal type."],
      ["Venice", 45.44, 12.33, "Aldus Manutius printed the first italics here, around 1500."],
      ["Mexico City", 19.43, -99.13, "The first press in the Americas started here in 1539."]
    ]
    const canvas = $("globe"), g = canvas.getContext("2d"), tags = $("tags"), rad = Math.PI / 180, MW = 512, MH = 256
    let land = null, N = 0, W = 0, im = null, lon = -70, lat = 12, spin = 0, fly = null, at = 0, held = null
    const globe = toy(canvas, {
      seen: () => visit(0, true),
      size(w) { W = w; N = Math.ceil(w / DOT); canvas.width = canvas.height = N; im = g.createImageData(N, N) },
      step(dt) {
        if (held) return true
        if (fly) {
          fly.t = Math.min(fly.t + dt / 1.5, 1)
          const e = 1 - (1 - fly.t) ** 3; lon = fly.lon + fly.dlon * e; lat = fly.lat + fly.dlat * e
          if (fly.t === 1) fly = null
          return !!fly
        }
        lon -= spin * dt; spin *= Math.exp(-dt * 1.6)
        return Math.abs(spin) > 1
      },
      draw() {
        if (!land || !N) return
        const d = im.data, R = N / 2 - 3, sl = Math.sin(lat * rad), cl = Math.cos(lat * rad); d.fill(0)
        const dot = (i, c) => { d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2]; d[i + 3] = 255 }
        for (let py = 0, i = 0; py < N; py++) for (let px = 0; px < N; px++, i += 4) {
          const x = (px - N / 2 + .5) / R, y = (N / 2 - py - .5) / R, q = x * x + y * y
          if (q > 1) { if (q < 1 + 3 / R) dot(i, ink.textRGB); continue }
          const z = Math.sqrt(1 - q), Y = y * cl + z * sl, Z = z * cl - y * sl
          const u = ((lon + Math.atan2(x, Z) / rad + 540) % 360 + 360) % 360 / 360, v = .5 - Math.asin(clamp(Y, -1, 1)) / Math.PI
          const solid = land[Math.min(v * MH | 0, MH - 1) * MW + (u * MW | 0)]
          const lit = clamp(-x * .5 + y * .5 + z * .72)
          const much = ink.dark ? (solid ? .22 + lit * .78 : lit * lit * .14) : (solid ? 1.02 - lit * .5 : .02 + (1 - lit) * .3)
          if (much > BAYER[(py & 7) * 8 + (px & 7)]) dot(i, ink.textRGB)
        }
        PLACES.forEach((p, n) => {
          const a = (p[2] - lon) * rad, la = p[1] * rad, x = Math.cos(la) * Math.sin(a), c = Math.cos(la) * Math.cos(a), y = Math.sin(la) * cl - c * sl, z = Math.sin(la) * sl + c * cl
          const cx = N / 2 + x * R, cy = N / 2 - y * R, tag = tags.children[n], r = n === at ? 4.5 : 3
          const shows = z > .12 && (n === at || Math.abs(p[2] - PLACES[at][2]) > 12)
          tag.style.visibility = shows ? "visible" : "hidden"; tag.className = n === at ? "at" : ""
          const wide = tag.offsetWidth; tag.style.transform = `translate(${clamp(cx * DOT + 14, 0, W - wide)}px,${cy * DOT - 11}px)`
          p.x = cx * DOT; p.y = cy * DOT; p.z = z
          if (z > .05) for (let b = -6; b <= 6; b++) for (let e = -6; e <= 6; e++) { const q = Math.hypot(e, b); if (q <= r + 1.4) { const i = ((cy + b | 0) * N + (cx + e | 0)) * 4; q <= r ? dot(i, ink.fillRGB) : d[i + 3] = 0 } }
        })
        g.putImageData(im, 0, 0)
      }
    })
    const buttons = PLACES.map((p, n) => {
      const b = document.createElement("button"), s = document.createElement("span")
      b.type = "button"; b.textContent = s.textContent = p[0]; b.addEventListener("click", () => visit(n)); $("places").append(b); tags.append(s)
      return b
    })
    function visit(n, first) {
      at = n; spin = 0
      const dlon = ((PLACES[n][2] - lon + 540) % 360 + 360) % 360 - 180
      fly = { t: 0, lon, lat, dlon, dlat: PLACES[n][1] * .6 - lat }
      buttons.forEach((b, i) => b.setAttribute("aria-pressed", i === n)); $("place").textContent = PLACES[n][3]
      if (!first) hiss(.5, .05, 500)
      globe.wake()
    }
    canvas.addEventListener("pointerdown", e => { held = { x: e.clientX, y: e.clientY, far: 0, t: e.timeStamp }; fly = null; spin = 0; canvas.setPointerCapture(e.pointerId); globe.wake() })
    canvas.addEventListener("pointermove", e => {
      if (!held) return
      const k = 115 / (W / 2), dx = e.clientX - held.x, dy = e.clientY - held.y, dt = Math.max(e.timeStamp - held.t, 4) / 1000
      lon -= dx * k * .6; lat = clamp(lat + dy * k * .6, -75, 75); spin = spin * .6 + clamp(dx * k * .6 / dt, -500, 500) * .4
      held = { x: e.clientX, y: e.clientY, far: held.far + Math.abs(dx) + Math.abs(dy), t: e.timeStamp }
    })
    canvas.addEventListener("pointerup", e => {
      if (!held) return
      const tap = held.far < 5; if (e.timeStamp - held.t > 90) spin = 0
      held = null
      if (tap) { const b = canvas.getBoundingClientRect(), x = e.clientX - b.left, y = e.clientY - b.top, n = PLACES.findIndex(p => p.z > .05 && Math.hypot(p.x - x, p.y - y) < 22); if (n >= 0) visit(n) }
      globe.wake()
    })
    canvas.addEventListener("pointercancel", () => { held = null })
    const map = new Image()
    map.onload = () => {
      const c = document.createElement("canvas"); c.width = MW; c.height = MH
      const m = c.getContext("2d"); m.drawImage(map, 0, 0)
      const d = m.getImageData(0, 0, MW, MH).data; land = new Uint8Array(MW * MH)
      for (let i = 0; i < land.length; i++) land[i] = d[i * 4] > 127 ? 1 : 0
      globe.fit()
    }
    map.src = "world.png"
  }

  // ---- The plug ----
  {
    const canvas = $("plug"), p = press(canvas), desk = $("desk"), typed = $("typed"), pull = $("pull"), say = $("power")
    const N = 18
    let W = 0, H = 0, rope = [], isIn = true, held = null, rest = 0, kept = "", typing = 0
    const K = 1.3, LOW = 34 * K, beside = matchMedia("(min-width: 56rem)")
    const socket = () => ({ x: W * .66, y: H * .33 }), from = () => beside.matches ? { x: 0, y: H * .62 } : { x: W * .1, y: 0 }
    const plug = toy(canvas, {
      size(w, h) {
        if (w !== W || h !== H) { W = w; H = h; const s = socket(), a = from(); rope = Array.from({ length: N }, (_, i) => { const t = i / (N - 1), x = a.x + (s.x - a.x) * t, y = a.y + (s.y + LOW - a.y) * t; return { x, y, px: x, py: y } }); rest = Math.max(Math.hypot(s.x - a.x, s.y + LOW - a.y) * 1.25, H * .95) / (N - 1) }
        p.size(w, h); plug?.wake()
      },
      step(dt) {
        const s = socket(), a0 = from(), end = rope[N - 1]; let most = 0
        for (const q of rope) { const vx = (q.x - q.px) * .965, vy = (q.y - q.py) * .965; q.px = q.x; q.py = q.y; q.x += vx; q.y += vy + 1500 * dt * dt }
        for (let n = 0; n < 24; n++) {
          rope[0].x = a0.x; rope[0].y = a0.y
          if (held) { end.x = held.x; end.y = held.y } else if (isIn) { end.x = s.x; end.y = s.y + LOW }
          for (let i = 1; i < N; i++) {
            const a = rope[i - 1], b = rope[i], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1, m = (d - rest) / d / 2
            if (d < rest) continue
            a.x += dx * m; a.y += dy * m; b.x -= dx * m; b.y -= dy * m
          }
          // The last of the cord is stiff, so the plug doesn't fold back over it.
          for (let i = N - 5; i < N && !isIn; i++) {
            const a = rope[i - 2], b = rope[i], dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1, m = (d - rest * 1.9) / d / 2
            if (d < rest * 1.9) { a.x += dx * m; a.y += dy * m; b.x -= dx * m; b.y -= dy * m }
          }
          if (!isIn && !held && end.y > H - 38) end.y = H - 38
          for (const q of rope) if (q.y > H - 8) { q.y = H - 8; q.x += (q.px - q.x) * .3 }
        }
        for (const q of rope) most = Math.max(most, Math.abs(q.x - q.px), Math.abs(q.y - q.py))
        return !!held || most > .06
      },
      draw() {
        if (!W) return
        p.print(g => {
          const s = socket(), e = rope[N - 1], b = rope[N - 3]
          const edge = ink.dark ? "#fff" : "#000", gap = ink.dark ? "#000" : "#fff"
          g.save(); g.translate(s.x, s.y); g.scale(K, K)
          g.fillStyle = metal(g, -50, -58, 50, 58, "#555", "#999", "#444"); g.beginPath(); g.roundRect(-50, -58, 100, 104, 12); g.fill()
          g.strokeStyle = edge; g.lineWidth = 2; g.stroke()
          g.fillStyle = ink.dark ? "#000" : "#333"; g.beginPath(); g.arc(0, -6, 34, 0, 7); g.fill(); g.stroke()
          g.fillStyle = "#fff"; for (const q of [-12, 12]) { g.beginPath(); g.arc(q, -6, 4.5, 0, 7); g.fill() }
          g.restore()
          g.strokeStyle = RED; g.lineWidth = 5; g.lineJoin = g.lineCap = "round"; g.beginPath(); g.moveTo(rope[0].x, rope[0].y)
          for (let i = 1; i < N - 1; i++) g.quadraticCurveTo(rope[i].x, rope[i].y, (rope[i].x + rope[i + 1].x) / 2, (rope[i].y + rope[i + 1].y) / 2)
          g.lineTo(e.x, e.y); g.stroke()
          // The plug points along its cord, or up into the socket.
          g.save(); g.translate(e.x, e.y); g.rotate(isIn || held ? 0 : Math.atan2(e.y - b.y, e.x - b.x) + Math.PI / 2); g.scale(K, K)
          g.fillStyle = ink.dark ? "#eee" : "#222"; if (!isIn) for (const q of [-12, 12]) g.fillRect(q - 3, -58, 6, 22)
          g.fillStyle = metal(g, -26, 0, 26, 0, "#aaa", "#fff", "#888"); g.beginPath(); g.moveTo(-27, -38); g.lineTo(27, -38); g.lineTo(23, -14); g.quadraticCurveTo(10, 0, 7, 2); g.lineTo(-7, 2); g.quadraticCurveTo(-10, 0, -23, -14); g.closePath()
          g.strokeStyle = gap; g.lineWidth = 8; g.stroke(); g.fill(); g.strokeStyle = edge; g.lineWidth = 2; g.stroke(); g.restore()
        })
      }
    })
    function power(now) {
      if (now === isIn) return
      isIn = now; clearInterval(typing)
      desk.classList.toggle("off", !now); pull.textContent = now ? "Pull the plug" : "Plug it back in"
      if (now) {
        thud(.2); typed.disabled = false; say.textContent = "Your text is back."
        if (still.matches) typed.value = kept
        else { let n = 0; const by = Math.max(1, Math.ceil(kept.length / 28)); typing = setInterval(() => { n += by; typed.value = kept.slice(0, n); tone(1100, 800, .02, .02, "square"); if (n >= kept.length) clearInterval(typing) }, 26) }
      } else {
        if (typed.value.length >= kept.length || !typing) kept = typed.value
        typing = 0; typed.value = ""; typed.disabled = true; say.textContent = "The power went out before the save was done."
        tone(420, 40, .35, .2, "sawtooth"); const e = rope[N - 1]; e.px = e.x - 5; e.py = e.y - 3
      }
      plug.wake()
    }
    pull.addEventListener("click", () => power(!isIn))
    const where = e => { const b = canvas.getBoundingClientRect(); return { x: e.clientX - b.left, y: e.clientY - b.top } }
    const near = m => Math.hypot(m.x - rope[N - 1].x, m.y - rope[N - 1].y + 24) < 56
    canvas.addEventListener("touchstart", e => { if (near(where(e.touches[0]))) e.preventDefault() }, { passive: false })
    canvas.addEventListener("pointerdown", e => { const m = where(e); if (near(m)) { held = m; canvas.setPointerCapture(e.pointerId); plug.wake() } })
    canvas.addEventListener("pointermove", e => {
      if (!held) return
      held = where(e); held.x = clamp(held.x, 30, W - 30); held.y = clamp(held.y, 50, H - 8)
      const s = socket(), d = Math.hypot(held.x - s.x, held.y - s.y - LOW)
      if (isIn && d > 26) power(false)
    })
    for (const t of ["pointerup", "pointercancel"]) canvas.addEventListener(t, () => {
      if (!held) return
      const s = socket(), d = Math.hypot(held.x - s.x, held.y - s.y - LOW); held = null
      if (!isIn && d < 44) power(true)
      plug.wake()
    })
  }

  // ---- Dark and light ----
  // They turn as they do in the app (app/pour.blood): red ink runs down the window until it covers
  // it, the colours change behind it, and it runs off at the bottom.
  {
    const turn = $("turn"), word = turn.querySelector("span"), note = $("note"), POUR = 950, COVERED = .46, LAG = .42
    let aim = look(), running = false
    function show() {
      const src = `note-${look()}.webp`, img = note.querySelector("img")
      if (root.dataset.theme && !img.currentSrc.endsWith(src)) { note.querySelector("source")?.remove(); img.src = src }
    }
    function label() { word.textContent = aim === "dark" ? "light" : "dark"; turn.setAttribute("aria-label", `Switch to ${word.textContent}`) }
    function set(to) { root.dataset.theme = to; try { localStorage.setItem("theme", to) } catch { } show(); redraw() }
    const fallen = (part, late) => { const t = clamp((part - late * LAG) / (1 - LAG)); return t * (.35 + .65 * t) }
    const lateness = n => { const a = jitter(Math.floor(n / 5) * 31 + 7), b = jitter((Math.floor(n / 5) + 1) * 31 + 7); return clamp((a + (b - a) * (n % 5) / 5) * .55 + jitter(n * 17 + 3) * .45) }
    function pour() {
      running = true; hiss(.9, .18, 420)
      const c = document.createElement("canvas"), g = c.getContext("2d"), k = Math.min(devicePixelRatio || 1, 2), w = innerWidth, h = innerHeight
      c.id = "pour"; c.width = w * k; c.height = h * k; c.setAttribute("aria-hidden", "true")
      document.body.append(c); g.scale(k, k); g.fillStyle = look() === "dark" ? "#b32136" : "#991124"
      let at = 0, last = 0, turned = false
      requestAnimationFrame(function frame(now) {
        if (last) at += Math.min(now - last, 34) / POUR
        last = now
        if (!turned && at >= COVERED) { at = COVERED; turned = true; set(aim) }
        if (at >= 1) { c.remove(); running = false; if (aim !== look()) pour(); return }
        g.clearRect(0, 0, w, h)
        const down = Math.min(at / COVERED, 1), off = Math.max((at - COVERED) / (1 - COVERED), 0)
        for (let x = 0, n = 0; x < w; n++) {
          const wide = 18 + jitter(n * 13 + 5) * 44, bottom = (h + wide) * fallen(down, lateness(n)), top = (h + wide) * fallen(off, lateness(n + 400)) - wide
          if (bottom > 0 && top < h) { g.beginPath(); g.roundRect(x - .5, top, wide + 1, bottom - top, wide / 2); g.fill() }
          x += wide
        }
        requestAnimationFrame(frame)
      })
    }
    turn.addEventListener("click", () => { aim = aim === "dark" ? "light" : "dark"; label(); if (still.matches) set(aim); else if (!running) pour() })
    system.addEventListener("change", () => { if (!root.dataset.theme) { aim = look(); label(); redraw() } })
    label(); show()
    // The other picture is fetched ahead, so it's there when the ink runs off.
    addEventListener("load", () => { new Image().src = `note-${look() === "dark" ? "light" : "dark"}.webp` })
  }
})()
