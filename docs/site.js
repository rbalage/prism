/* Prism site — gallery, live menu bar mock, temperature groups, reveals. */
(function () {
  "use strict";

  const $ = (sel, root) => (root || document).querySelector(sel);
  const $$ = (sel, root) => Array.from((root || document).querySelectorAll(sel));
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const rand = (a, b) => a + Math.random() * (b - a);

  const PANELS = [
    { id: "overview", label: "Overview", desc: "Six live tiles and a system strip: CPU, memory, network, disk, GPU and battery or power at a glance." },
    { id: "dashboard", label: "Dashboard", desc: "A tight combined view: CPU histogram, memory pressure and composition rings, disk, network sparkline and battery." },
    { id: "cpu", label: "CPU", desc: "Usage ring, load averages, P/E core counts, 60-second history, per-core bars and the top five processes." },
    { id: "memory", label: "Memory", desc: "Memory and swap rings, pressure, App / Wired / Compressed / Cached / Free breakdown and history." },
    { id: "disk", label: "Disk", desc: "Every mounted volume with type, usage and free space — plus read/write history, SMART status and totals." },
    { id: "network", label: "Network", desc: "Download and upload rates, mirrored bandwidth history, active interfaces, public IP and latency." },
    { id: "gpu", label: "GPU", desc: "Device, renderer and tiler usage, VRAM, temperature, frequency and 60-second history." },
    { id: "battery", label: "Battery", desc: "Charge and health rings, state-coloured history, power, temperature, capacity and a full report window." },
    { id: "sensors", label: "Sensors", desc: "Grouped temperatures with icons and average rows, expandable per-core CPU sensors and external SSD SMART temps, plus fan control." },
    { id: "power", label: "Power", desc: "Chip, CPU, GPU, ANE, System, All and RAM power with clocks, activity and a UPS card when one is attached." },
    { id: "weather", label: "Weather", desc: "Six cities or a custom location: current conditions, next 5 hours, next 4 days, sun and moon phase." },
    { id: "clock", label: "Clock", desc: "Large local time, date and zone, five world clocks and a month calendar with today marked." },
    { id: "rules", label: "Rules", desc: "Five alert rules with hold times, cooldown, live state, individual toggles and editable thresholds." }
  ];

  /* Header shadow */
  const header = $(".site-header");
  if (header) {
    const onScroll = () => header.classList.toggle("is-scrolled", window.scrollY > 14);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
  }

  /* Scroll reveal with sibling stagger */
  const revealEls = $$("[data-reveal]");
  if (revealEls.length) {
    if (reduceMotion.matches || !("IntersectionObserver" in window)) {
      revealEls.forEach((el) => el.classList.add("is-in"));
    } else {
      const counts = new Map();
      revealEls.forEach((el) => {
        const parent = el.parentElement;
        const idx = counts.get(parent) || 0;
        counts.set(parent, idx + 1);
        if (idx > 0) el.style.setProperty("--reveal-delay", Math.min(idx * 70, 420) + "ms");
      });
      const io = new IntersectionObserver((entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add("is-in");
          io.unobserve(entry.target);
        });
      }, { threshold: 0.12, rootMargin: "0px 0px -6% 0px" });
      revealEls.forEach((el) => io.observe(el));
    }
  }

  /* Number counters */
  const counters = $$("[data-count]");
  if (counters.length) {
    const finalText = (el) => {
      const target = parseFloat(el.getAttribute("data-count"));
      const decimals = parseInt(el.getAttribute("data-decimals") || "0", 10);
      return target.toFixed(decimals);
    };
    const animate = (el) => {
      const target = parseFloat(el.getAttribute("data-count"));
      const decimals = parseInt(el.getAttribute("data-decimals") || "0", 10);
      const duration = 950;
      const start = performance.now();
      const step = (now) => {
        const t = Math.min(1, (now - start) / duration);
        const eased = 1 - Math.pow(1 - t, 3);
        el.textContent = (target * eased).toFixed(decimals);
        if (t < 1) requestAnimationFrame(step);
        else el.textContent = target.toFixed(decimals);
      };
      requestAnimationFrame(step);
    };
    if (reduceMotion.matches || !("IntersectionObserver" in window)) {
      counters.forEach((el) => { el.textContent = finalText(el); });
    } else {
      const io = new IntersectionObserver((entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          io.unobserve(entry.target);
          animate(entry.target);
        });
      }, { threshold: 0.6 });
      counters.forEach((el) => io.observe(el));
    }
  }

  /* Hero gallery with dark/light toggle, auto-advance and progress */
  const galleryStage = $("#galleryStage");
  if (galleryStage) {
    const img = $("#galleryImage");
    const tabs = $$(".panel-tab", galleryStage.closest(".hero-visual") || document);
    const nameEl = $("#galleryName");
    const capEl = $("#galleryCaption");
    const countEl = $("#galleryCount");
    const progressWrap = $(".stage-progress");
    const progressBar = $("#galleryProgress");
    const themeBtns = $$("[data-gallery-theme]");
    const byId = Object.fromEntries(PANELS.map((p) => [p.id, p]));
    let current = "overview";
    let theme = "dark";
    let token = 0;
    let swapTimer = 0;
    let auto = !reduceMotion.matches;
    let hoverPaused = false;
    let elapsed = 0;
    let lastTime = 0;
    const DURATION = 5600;

    const paintTabs = () => {
      tabs.forEach((tab) => {
        const active = tab.getAttribute("data-panel") === current;
        tab.classList.toggle("is-active", active);
        tab.setAttribute("aria-selected", active ? "true" : "false");
        tab.tabIndex = active ? 0 : -1;
      });
    };
    const paintMeta = () => {
      const p = byId[current];
      if (!p) return;
      if (nameEl) nameEl.textContent = p.label;
      if (capEl) capEl.textContent = p.desc;
      if (countEl) countEl.textContent = String(PANELS.indexOf(p) + 1).padStart(2, "0") + " / " + String(PANELS.length).padStart(2, "0");
      if (img) img.alt = "Prism " + p.label + " panel in " + theme + " mode";
    };
    const loadImage = (fade) => {
      if (!img) return;
      const src = "screenshots-hi/" + current + "-" + theme + ".png";
      const mine = ++token;
      if (!fade || reduceMotion.matches) {
        img.classList.remove("is-swapping");
        img.src = src;
        return;
      }
      img.classList.add("is-swapping");
      window.clearTimeout(swapTimer);
      swapTimer = window.setTimeout(() => {
        const pre = new Image();
        pre.onload = () => {
          if (mine !== token) return;
          img.src = src;
          const done = () => { if (mine === token) img.classList.remove("is-swapping"); };
          if (img.decode) img.decode().then(done, done);
          else window.setTimeout(done, 40);
        };
        pre.onerror = () => { if (mine === token) img.classList.remove("is-swapping"); };
        pre.src = src;
      }, 130);
    };
    const stopAuto = () => {
      auto = false;
      if (progressWrap) progressWrap.classList.add("is-off");
    };
    const selectPanel = (id, user) => {
      if (!byId[id]) return;
      const changed = id !== current;
      current = id;
      paintTabs();
      paintMeta();
      if (user) {
        stopAuto();
        elapsed = 0;
      }
      if (changed || !img || !img.getAttribute("src")) loadImage(true);
    };

    tabs.forEach((tab) => {
      tab.addEventListener("click", () => selectPanel(tab.getAttribute("data-panel"), true));
      tab.addEventListener("keydown", (event) => {
        const idx = tabs.indexOf(tab);
        let next = -1;
        if (event.key === "ArrowRight" || event.key === "ArrowDown") next = (idx + 1) % tabs.length;
        else if (event.key === "ArrowLeft" || event.key === "ArrowUp") next = (idx - 1 + tabs.length) % tabs.length;
        else if (event.key === "Home") next = 0;
        else if (event.key === "End") next = tabs.length - 1;
        if (next < 0) return;
        event.preventDefault();
        tabs[next].focus();
        selectPanel(tabs[next].getAttribute("data-panel"), true);
      });
    });

    themeBtns.forEach((btn) => {
      btn.addEventListener("click", () => {
        const nextTheme = btn.getAttribute("data-gallery-theme");
        if (nextTheme === theme) return;
        theme = nextTheme;
        themeBtns.forEach((b) => {
          const on = b.getAttribute("data-gallery-theme") === theme;
          b.classList.toggle("is-active", on);
          b.setAttribute("aria-pressed", on ? "true" : "false");
        });
        galleryStage.setAttribute("data-theme", theme);
        stopAuto();
        loadImage(true);
        paintMeta();
      });
    });

    galleryStage.addEventListener("pointerenter", () => { hoverPaused = true; });
    galleryStage.addEventListener("pointerleave", () => { hoverPaused = false; lastTime = 0; });
    galleryStage.addEventListener("focusin", () => { hoverPaused = true; });
    galleryStage.addEventListener("focusout", () => { hoverPaused = false; lastTime = 0; });

    paintTabs();
    paintMeta();
    if (reduceMotion.matches) {
      stopAuto();
    } else {
      const frame = (now) => {
        if (auto && !hoverPaused && !document.hidden) {
          if (!lastTime) lastTime = now;
          elapsed += now - lastTime;
          lastTime = now;
          const frac = Math.min(1, elapsed / DURATION);
          if (progressBar) progressBar.style.transform = "scaleX(" + frac.toFixed(4) + ")";
          if (frac >= 1) {
            elapsed = 0;
            const idx = PANELS.findIndex((p) => p.id === current);
            selectPanel(PANELS[(idx + 1) % PANELS.length].id, false);
          }
        } else {
          lastTime = 0;
        }
        requestAnimationFrame(frame);
      };
      requestAnimationFrame(frame);
    }

    const preload = () => {
      let i = 0;
      const next = () => {
        if (i >= PANELS.length) return;
        const p = PANELS[i++];
        if (p.id !== current) { const pre = new Image(); pre.src = "screenshots-hi/" + p.id + "-" + theme + ".png"; }
        window.setTimeout(next, 140);
      };
      next();
    };
    if ("requestIdleCallback" in window) window.requestIdleCallback(preload, { timeout: 2500 });
    else window.setTimeout(preload, 1200);
  }

  /* Menu bar capsule + hover card live demo */
  const menubarDemos = $$(".js-menubar-demo");
  const hoverCards = $$(".js-hovercard-demo");
  if (menubarDemos.length || hoverCards.length) {
    const PRESETS = {
      "0": [
        { label: "CPU", key: "cpu", spark: true },
        { label: "MEM", key: "mem", spark: true }
      ],
      "1": [{ label: "CPU", key: "cpu", spark: true }],
      "2": [{ label: "MEM", key: "mem", spark: true }],
      "3": [
        { label: "CPU", key: "cpu", spark: true },
        { label: "MEM", key: "mem", spark: true },
        { label: "NET", stack: true }
      ],
      "4": [
        { label: "CPU", key: "cpu", spark: true },
        { label: "MEM", key: "mem", spark: true },
        { label: "SSD", key: "ssd" },
        { label: "NET", stack: true },
        { label: "TEMP", key: "temp" },
        { label: "GPU", key: "gpu" },
        { label: "BAT", key: "bat" },
        { label: "PWR", key: "pwr" }
      ]
    };
    const live = { cpu: 12, mem: 27, netDown: 2450, netUp: 318, ssd: 55, temp: 63, gpu: 18, bat: 84, pwr: 24.6 };
    const cpuHist = [0.24, 0.38, 0.3, 0.52, 0.44, 0.34, 0.62, 0.5, 0.42, 0.56];
    const memHist = [0.62, 0.64, 0.63, 0.66, 0.65, 0.67, 0.66, 0.68, 0.67, 0.68];

    const formatRate = (bytes) => {
      if (bytes >= 1048576) return (bytes / 1048576).toFixed(1) + " MB/s";
      if (bytes >= 1024) return Math.round(bytes / 1024) + " KB/s";
      return Math.round(bytes) + " B/s";
    };
    const valueText = (key) => {
      switch (key) {
        case "cpu": return Math.round(live.cpu) + "%";
        case "mem": return Math.round(live.mem) + "%";
        case "ssd": return live.ssd + "%";
        case "temp": return Math.round(live.temp) + "°";
        case "gpu": return Math.round(live.gpu) + "%";
        case "bat": return Math.round(live.bat) + "%";
        case "pwr": return live.pwr.toFixed(0) + "W";
        default: return "";
      }
    };

    const buildModule = (def, mod) => {
      const item = document.createElement("span");
      item.className = "mock-module";
      const values = [];
      if (def.spark) {
        const spark = document.createElement("span");
        spark.className = "mock-spark";
        const hist = def.key === "mem" ? memHist : cpuHist;
        hist.forEach((v) => {
          const bar = document.createElement("i");
          bar.style.setProperty("--v", v.toFixed(2));
          spark.appendChild(bar);
          values.push(bar);
        });
        item.appendChild(spark);
      }
      const label = document.createElement("span");
      label.className = "mock-label";
      label.textContent = def.label;
      item.appendChild(label);
      let valueEl = null, stackDown = null, stackUp = null;
      if (def.stack) {
        const stack = document.createElement("span");
        stack.className = "mock-stack";
        stackDown = document.createElement("span");
        stackUp = document.createElement("span");
        stackDown.textContent = "↓ " + formatRate(live.netDown);
        stackUp.textContent = "↑ " + formatRate(live.netUp);
        stack.append(stackDown, stackUp);
        item.appendChild(stack);
      } else {
        valueEl = document.createElement("span");
        valueEl.className = "mock-value";
        valueEl.textContent = valueText(def.key);
        item.appendChild(valueEl);
      }
      mod.refs.push({ def, valueEl, stackDown, stackUp, bars: values });
      return item;
    };

    const renderPreset = (demo, animate) => {
      const capsule = $(".mock-capsule", demo);
      if (!capsule) return;
      const defs = PRESETS[demo.getAttribute("data-preset") || "0"] || PRESETS["0"];
      const swap = () => {
        const mod = { refs: [] };
        const nodes = defs.map((def) => buildModule(def, mod));
        capsule.replaceChildren(...nodes);
        demo._prismRefs = mod.refs;
        capsule.classList.remove("is-swapping");
      };
      if (!animate || reduceMotion.matches) { swap(); return; }
      capsule.classList.add("is-swapping");
      window.setTimeout(swap, 120);
    };

    const paintHoverCards = () => {
      const user = Math.round(live.cpu * 0.76);
      const sys = Math.max(1, Math.round(live.cpu) - user);
      const pressure = clamp(26 + (live.mem - 27) * 1.4, 20, 42);
      const downText = formatRate(live.netDown);
      const upText = formatRate(live.netUp);
      const freq = (4.25 + (live.cpu - 6) * 0.012).toFixed(2);
      const load1 = (3.8 + live.cpu * 0.06).toFixed(2);
      const load5 = (4.0 + live.cpu * 0.04).toFixed(2);
      const load15 = (3.9 + live.cpu * 0.02).toFixed(2);
      hoverCards.forEach((card) => {
        const set = (key, text) => {
          const el = card.querySelector('[data-hc="' + key + '"]');
          if (el) el.textContent = text;
        };
        set("freq", freq);
        set("cpu-temp", String(Math.round(live.temp + 9)));
        set("user", user + "%");
        set("sys", sys + "%");
        set("pressure", Math.round(pressure) + "%");
        set("mem", Math.round(live.mem) + "%");
        set("down", downText);
        set("up", upText);
        set("gpu", Math.round(live.gpu) + "%");
        set("power", live.pwr.toFixed(1) + " W");
        set("load", load1 + " · " + load5 + " · " + load15);
        const spark = $(".hc-spark", card);
        if (spark) {
          Array.from(spark.children).forEach((bar, i) => {
            const v = cpuHist[(i + 2) % cpuHist.length];
            bar.style.setProperty("--v", clamp(v * (0.82 + (i % 3) * 0.08), 0.16, 0.96).toFixed(2));
          });
        }
        const pRing = $('[data-ring="pressure"]', card);
        const mRing = $('[data-ring="mem"]', card);
        if (pRing) pRing.style.strokeDasharray = Math.round(pressure) + " 100";
        if (mRing) mRing.style.strokeDasharray = Math.round(live.mem) + " 100";
      });
    };

    const tick = () => {
      live.cpu = clamp(live.cpu + rand(-2.4, 2.6), 6, 24);
      live.mem = clamp(live.mem + rand(-0.5, 0.5), 24.5, 29.5);
      live.netDown = clamp(live.netDown + rand(-850, 900), 400, 6400);
      live.netUp = clamp(live.netUp + rand(-150, 160), 60, 1800);
      live.temp = clamp(live.temp + rand(-1.2, 1.2), 58, 70);
      live.gpu = clamp(live.gpu + rand(-2, 2), 8, 32);
      live.pwr = clamp(live.pwr + rand(-1.9, 1.9), 16, 38);
      cpuHist.push(clamp(live.cpu / 28, 0.22, 0.92));
      cpuHist.shift();
      memHist.push(clamp(live.mem / 38, 0.56, 0.82));
      memHist.shift();
      menubarDemos.forEach((demo) => {
        const refs = demo._prismRefs || [];
        refs.forEach((ref) => {
          if (ref.valueEl) ref.valueEl.textContent = valueText(ref.def.key);
          if (ref.stackDown) ref.stackDown.textContent = "↓ " + formatRate(live.netDown);
          if (ref.stackUp) ref.stackUp.textContent = "↑ " + formatRate(live.netUp);
          if (ref.bars.length) {
            const hist = ref.def.key === "mem" ? memHist : cpuHist;
            ref.bars.forEach((bar, i) => bar.style.setProperty("--v", hist[i].toFixed(2)));
          }
        });
      });
      paintHoverCards();
    };

    menubarDemos.forEach((demo) => {
      const mock = $(".menubar-mock", demo);
      const presetBtns = $$("[data-preset]", demo);
      const themeBtns = $$("[data-theme]", demo);
      presetBtns.forEach((btn) => {
        btn.addEventListener("click", () => {
          const preset = btn.getAttribute("data-preset");
          demo.setAttribute("data-preset", preset);
          presetBtns.forEach((b) => {
            const on = b === btn;
            b.classList.toggle("is-active", on);
            b.setAttribute("aria-pressed", on ? "true" : "false");
          });
          renderPreset(demo, true);
        });
      });
      themeBtns.forEach((btn) => {
        btn.addEventListener("click", () => {
          const theme = btn.getAttribute("data-theme");
          if (mock) mock.setAttribute("data-theme", theme);
          themeBtns.forEach((b) => {
            const on = b === btn;
            b.classList.toggle("is-active", on);
            b.setAttribute("aria-pressed", on ? "true" : "false");
          });
        });
      });
      renderPreset(demo, false);
    });

    paintHoverCards();
    if (!reduceMotion.matches) {
      window.setInterval(() => {
        if (document.hidden) return;
        const visible = menubarDemos.concat(hoverCards).some((el) => {
          const r = el.getBoundingClientRect();
          return r.bottom > 0 && r.top < window.innerHeight;
        });
        if (visible) tick();
      }, 1650);
    }
  }

  /* Temperature category demo */
  const tempDemos = $$(".js-temp-demo");
  if (tempDemos.length) {
    const efficiency = [34, 35, 34, 33];
    const performance = [41, 43, 42, 44, 40, 45, 43, 42, 44, 41, 43, 42];
    const GROUPS = [
      {
        key: "cpu", title: "CPU", icon: "i-cpu", color: "cpu", ring: "#ff7a59",
        rows: efficiency.map((c, i) => ({ name: "CPU Efficiency Core " + (i + 1), c }))
          .concat(performance.map((c, i) => ({ name: "CPU Performance Core " + (i + 1), c })))
      },
      {
        key: "storage", title: "Storage", icon: "i-storage", color: "storage", ring: "#a08cff",
        rows: [{ name: "Apple SSD", c: 39 }, { name: "Samsung Portable SSD T5", c: 27 }]
      },
      { key: "gpu", title: "Graphics", icon: "i-gpu", color: "gpu", ring: "#ff7a9d", rows: [{ name: "Graphics", c: 48 }] },
      { key: "memory", title: "Memory", icon: "i-memory", color: "memory", ring: "#5bb3ff", rows: [{ name: "Memory", c: 41 }] },
      { key: "airflow", title: "Airflow", icon: "i-wind", color: "airflow", ring: "#5fe3bd", rows: [{ name: "Airflow", c: 36 }] },
      { key: "wifi", title: "Wi-Fi", icon: "i-wifi", color: "wifi", ring: "#5bb3ff", rows: [{ name: "Wi-Fi", c: 34 }] }
    ];
    let tempInstance = 0;
    const iconMarkup = (name, cls) =>
      '<svg class="icon ' + (cls || "") + '" aria-hidden="true"><use href="#' + name + '"></use></svg>';

    tempDemos.forEach((root) => {
      const list = $(".temp-list", root);
      if (!list) return;
      const instance = ++tempInstance;
      list.replaceChildren();
      GROUPS.forEach((group) => {
        const avg = group.rows.reduce((sum, row) => sum + row.c, 0) / group.rows.length;
        if (group.rows.length === 1) {
          const row = document.createElement("div");
          row.className = "temp-row temp-single";
          row.innerHTML =
            '<span class="temp-ico c-' + group.color + '">' + iconMarkup(group.icon) + "</span>" +
            '<span class="temp-name">' + group.rows[0].name + "</span>" +
            '<span class="temp-value">' + group.rows[0].c + "°</span>" +
            '<span class="temp-ring" style="--p:' + group.rows[0].c + ";--ring-c:" + group.ring + '" aria-hidden="true"></span>';
          list.appendChild(row);
          return;
        }
        const wrap = document.createElement("div");
        wrap.className = "temp-group";
        const btn = document.createElement("button");
        btn.type = "button";
        btn.className = "temp-row temp-header";
        btn.setAttribute("aria-expanded", "false");
        const rowsId = "temp-rows-" + instance + "-" + group.key;
        btn.setAttribute("aria-controls", rowsId);
        btn.innerHTML =
          iconMarkup("i-chevron", "temp-chev") +
          '<span class="temp-ico c-' + group.color + '">' + iconMarkup(group.icon) + "</span>" +
          '<span class="temp-name">' + group.title + "</span>" +
          '<span class="temp-count">' + group.rows.length + "</span>" +
          '<span class="temp-value">avg ' + Math.round(avg) + "°</span>" +
          '<span class="temp-ring" style="--p:' + avg.toFixed(1) + ";--ring-c:" + group.ring + '" aria-hidden="true"></span>';
        const rowsWrap = document.createElement("div");
        rowsWrap.className = "temp-rows";
        rowsWrap.id = rowsId;
        const inner = document.createElement("div");
        inner.className = "temp-rows-inner";
        group.rows.forEach((row) => {
          const child = document.createElement("div");
          child.className = "temp-row temp-child";
          child.innerHTML =
            '<span class="temp-name">' + row.name + "</span>" +
            '<span class="temp-value">' + row.c + "°</span>" +
            '<span class="temp-ring" style="--p:' + row.c + ";--ring-c:" + group.ring + '" aria-hidden="true"></span>';
          inner.appendChild(child);
        });
        rowsWrap.appendChild(inner);
        wrap.append(btn, rowsWrap);
        list.appendChild(wrap);
        btn.addEventListener("click", () => {
          const open = wrap.classList.toggle("is-open");
          btn.setAttribute("aria-expanded", open ? "true" : "false");
        });
      });
    });
  }

  /* Copy build command */
  const copyBtn = $("#copyBtn");
  const copyStatus = $("#copyStatus");
  if (copyBtn) {
    const label = $("[data-copy-label]", copyBtn);
    const original = label ? label.textContent : copyBtn.textContent;
    let timer = 0;
    const reset = () => {
      copyBtn.classList.remove("is-copied");
      if (label) label.textContent = original;
      else copyBtn.textContent = original;
      if (copyStatus) copyStatus.textContent = "";
    };
    const mark = (ok) => {
      if (!ok) return;
      copyBtn.classList.add("is-copied");
      if (label) label.textContent = "Copied";
      else copyBtn.textContent = "Copied";
      if (copyStatus) copyStatus.textContent = "Copied to clipboard";
      window.clearTimeout(timer);
      timer = window.setTimeout(reset, 1800);
    };
    const legacyCopy = (text) => {
      const ta = document.createElement("textarea");
      ta.value = text;
      ta.setAttribute("readonly", "");
      ta.style.position = "fixed";
      ta.style.opacity = "0";
      document.body.appendChild(ta);
      ta.select();
      let ok = false;
      try { ok = document.execCommand("copy"); } catch (err) { ok = false; }
      ta.remove();
      return ok;
    };
    copyBtn.addEventListener("click", () => {
      const target = $("#" + copyBtn.getAttribute("data-copy-target"));
      if (!target) return;
      const text = target.textContent || "";
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(() => mark(true), () => mark(legacyCopy(text)));
      } else {
        mark(legacyCopy(text));
      }
    });
  }

  /* Table of contents scrollspy on the feature tour */
  const toc = $(".toc");
  if (toc) {
    const links = $$('a[href^="#"]', toc);
    const sections = links.map((a) => document.getElementById(a.getAttribute("href").slice(1))).filter(Boolean);
    const activate = (id) => links.forEach((a) => a.classList.toggle("is-active", a.getAttribute("href") === "#" + id));
    if (sections.length && "IntersectionObserver" in window) {
      const io = new IntersectionObserver((entries) => {
        entries.forEach((entry) => { if (entry.isIntersecting) activate(entry.target.id); });
      }, { rootMargin: "-22% 0px -68% 0px", threshold: 0 });
      sections.forEach((s) => io.observe(s));
    }
    links.forEach((a) => a.addEventListener("click", () => activate(a.getAttribute("href").slice(1))));
    if (location.hash) activate(location.hash.slice(1));
  }
  /* Home film: switch between the real-UI cut and the 100% vector cut */
  const filmVideo = $("#filmVideo");
  if (filmVideo) {
    const filmSource = $("#filmSource");
    const filmNote = $("#filmNote");
    const cuts = {
      hybrid: {
        src: "assets/prism-film-hybrid.mp4",
        poster: "assets/prism-film-hybrid.jpg",
        note: "The real 1.7.4 app surfaces — panels, hover card, battery report, every page — with live vector motion: capsule, themes, fans, alerts and benchmark."
      },
      vector: {
        src: "assets/prism-film-vector.mp4",
        poster: "assets/prism-film-vector.jpg",
        note: "100% vector cut: every panel, chart, report and the app icon redrawn in vectors — only type, SF Symbols and cards stay live."
      }
    };
    $$("[data-film-cut]").forEach((btn) => {
      btn.addEventListener("click", () => {
        const cut = cuts[btn.getAttribute("data-film-cut")];
        if (!cut) return;
        $$("[data-film-cut]").forEach((b) => {
          const on = b === btn;
          b.classList.toggle("is-active", on);
          b.setAttribute("aria-pressed", on ? "true" : "false");
        });
        if (filmSource) filmSource.src = cut.src;
        filmVideo.poster = cut.poster;
        if (filmNote) filmNote.textContent = cut.note;
        filmVideo.load();
      });
    });
  }
})();
