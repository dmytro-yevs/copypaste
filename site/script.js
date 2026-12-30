"use strict";

const byId = (id) => document.getElementById(id);
const all = (selector, root = document) => [...root.querySelectorAll(selector)];
const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
const clamp = (value, low, high) => Math.min(high, Math.max(low, value));

// Download: one panel per system, starting with the visitor's own.
const osTabs = all('.os [role="tab"]');
function pickSystem(tab) {
  for (const other of osTabs) {
    other.setAttribute("aria-selected", String(other === tab));
    other.tabIndex = other === tab ? 0 : -1;
    byId(other.getAttribute("aria-controls")).hidden = other !== tab;
  }
}
for (const tab of osTabs) {
  tab.addEventListener("click", () => pickSystem(tab));
  tab.addEventListener("keydown", (event) => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
    if (!step) return;
    const next = osTabs[(osTabs.indexOf(tab) + step + osTabs.length) % osTabs.length];
    pickSystem(next);
    next.focus();
  });
}
for (const link of all("[data-os]")) link.addEventListener("click", () => pickSystem(byId(link.dataset.os)));
const systems = [
  [/Android/, "Android", "android"],
  [/Windows/, "Windows", "windows"],
  [/Mac OS X(?!.*Mobile)/, "macOS", "macos", "apple"],
  [/Linux/, "Linux", "linux"],
];
const system = systems.find(([pattern]) => pattern.test(navigator.userAgent));
if (system) {
  const [, name, id, icon = id] = system;
  const button = document.querySelector("[data-download]");
  const files = all(".file", byId(`get-${id}`));
  pickSystem(byId(`os-${id}`));
  // One file means there is nothing to choose, so start the download.
  if (files.length === 1) button.href = files[0].href;
  button.querySelector("span").textContent = `Download for ${name}`;
  button.querySelector("use").setAttribute("href", `#i-${icon}`);
  if (id !== "macos") {
    const [control, shift] = byId("keys").children;
    control.textContent = "Ctrl";
    shift.textContent = "Shift";
  }
}

for (const button of all("[data-copy]")) {
  button.addEventListener("click", async () => {
    await navigator.clipboard.writeText(byId(button.dataset.copy).textContent);
    button.classList.add("done");
    setTimeout(() => button.classList.remove("done"), 1500);
  });
}

// The film lies back and stands up as the page scrolls to it.
const film = byId("film");
const screen = byId("screen");
if (!still) {
  const stand = () => {
    const top = screen.parentElement.getBoundingClientRect().top;
    screen.style.setProperty("--tilt", clamp((top - innerHeight * 0.12) / (innerHeight * 0.6), 0, 1).toFixed(3));
  };
  addEventListener("scroll", stand, { passive: true });
  addEventListener("resize", stand);
  stand();
}

const toggle = byId("film-toggle");
const showState = () => {
  toggle.classList.toggle("off", film.paused);
  toggle.setAttribute("aria-label", film.paused ? "Play the video" : "Pause the video");
};
film.addEventListener("play", showState);
film.addEventListener("pause", showState);
toggle.addEventListener("click", () => (film.paused ? film.play() : film.pause()));
byId("film-full").addEventListener("click", () => (film.requestFullscreen ?? film.webkitEnterFullscreen).call(film));
if (still) {
  film.removeAttribute("autoplay");
  film.pause();
}

const chapters = all("[data-at]").map((button) => ({ button, at: Number(button.dataset.at) }));
const filmEnd = 42.8; // the closing title follows the last chapter
for (const { button, at } of chapters) {
  button.addEventListener("click", () => {
    film.currentTime = at;
    film.play();
    screen.scrollIntoView({ block: "center", behavior: still ? "auto" : "smooth" });
  });
}
const paintChapters = () => {
  chapters.forEach(({ button, at }, index) => {
    const end = chapters[index + 1]?.at ?? filmEnd;
    button.style.setProperty("--done", clamp((film.currentTime - at) / (end - at), 0, 1).toFixed(3));
    button.setAttribute("aria-current", String(film.currentTime >= at && film.currentTime < end));
  });
  if (!film.paused) requestAnimationFrame(paintChapters);
};
film.addEventListener("play", paintChapters);
film.addEventListener("seeked", paintChapters);

// Scenes move only while they can be seen.
const watch = new IntersectionObserver((entries) => {
  for (const { target, isIntersecting } of entries) target.classList.toggle("playing", isIntersecting);
}, { threshold: 0.2 });
for (const tile of all(".bento .tile")) watch.observe(tile);

addEventListener("pointermove", (event) => {
  const tile = event.target.closest?.(".tile");
  if (!tile) return;
  const box = tile.getBoundingClientRect();
  tile.style.setProperty("--mx", `${event.clientX - box.left}px`);
  tile.style.setProperty("--my", `${event.clientY - box.top}px`);
});
for (const tile of all(".tile")) {
  tile.addEventListener("pointerleave", () => {
    tile.style.removeProperty("--mx");
    tile.style.removeProperty("--my");
  });
}

// Clips travel along the drawn routes.
const map = byId("map");
const dots = all(".dot");
const stops = all("li", map.parentElement);
const routes = all("path", map).map((path) => ({ path, length: path.getTotalLength() }));
let mapSeen = false;
const travel = (now) => {
  const scale = [map.clientWidth / 600, map.clientHeight / 240];
  routes.forEach(({ path, length }, index) => {
    const round = now / 2600 + index / 3;
    const step = round % 1;
    const eased = step < 0.5 ? 2 * step * step : 1 - (2 - 2 * step) ** 2 / 2;
    const point = path.getPointAtLength(length * (Math.floor(round) % 2 ? 1 - eased : eased));
    // The clip passes behind the card, which lights up while it is there.
    stops[index].classList.toggle("busy", point.x > 175 && point.x < 425);
    dots[index].style.transform = `translate(${point.x * scale[0]}px, ${point.y * scale[1]}px)`;
    dots[index].style.opacity = String(clamp(Math.min(step, 1 - step) * 8, 0, 1));
  });
  if (mapSeen) requestAnimationFrame(travel);
};
if (!still) {
  new IntersectionObserver(([entry]) => {
    mapSeen = entry.isIntersecting;
    if (mapSeen) requestAnimationFrame(travel);
  }).observe(map);
}

// Text settles from noise into its new value.
const signs = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghkmnpqrstuvwxyz0123456789+/=";
const sign = () => signs[Math.floor(Math.random() * signs.length)];
let settling = 0;
function settle(element, text) {
  cancelAnimationFrame(settling);
  if (still) {
    element.textContent = text;
    return;
  }
  const start = performance.now();
  const frame = (now) => {
    const done = Math.floor(((now - start) / 450) * text.length);
    element.textContent = text.slice(0, done) + [...text.slice(done, done + 14)].map(sign).join("");
    if (done < text.length) settling = requestAnimationFrame(frame);
  };
  settling = requestAnimationFrame(frame);
}

const link = byId("sample").textContent;
const transforms = {
  track: (text) => text.replace(/([?&])(utm_\w+|fbclid)=[^&]*/gi, "$1").replace(/&{2,}/g, "&").replace(/[?&]+$/, "").replace("?&", "?"),
  upper: (text) => text.toUpperCase(),
  base64: (text) => btoa(text),
};
const pipeline = [];
for (const button of all("[data-do]")) {
  button.addEventListener("click", () => {
    const step = button.dataset.do;
    const at = pipeline.indexOf(step);
    if (at < 0) pipeline.push(step);
    else pipeline.splice(at, 1);
    button.setAttribute("aria-pressed", String(at < 0));
    settle(byId("sample"), pipeline.reduce((text, name) => transforms[name](text), link));
  });
}

// Clips ride between the devices. The sealed belt is the same belt as the open
// one, seen only inside the server's zone, so each clip turns into ciphertext
// exactly where it crosses the edge.
const stream = byId("stream");
const [openBelt, sealedBelt] = all(".belt", stream);
const samples = [
  ["type", "Gate B24, boards 18:45"], ["link", "github.com/dmytro-yevs/copypaste"], ["palette", "#7170F5"],
  ["type", "Pick up oat milk and lemons"], ["map-pin", "221B Baker Street"], ["code", "git rebase --onto main"],
  ["type", "Running 5 minutes late"], ["key-round", "harbor-1200"], ["type", "Meeting moved to Thursday"],
];
const lanes = [{ way: 1, next: 0, clips: [], own: [] }, { way: -1, next: 4, clips: [], own: [] }];
const GAP = 28;

function makeClip(icon, text, className) {
  const clip = document.createElement("span");
  const glyph = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  const use = document.createElementNS("http://www.w3.org/2000/svg", "use");
  glyph.setAttribute("class", "icon");
  use.setAttribute("href", `#i-${icon}`);
  glyph.append(use);
  clip.className = className;
  clip.append(glyph, text);
  return clip;
}

function enter(lane, x) {
  const own = lane.own.shift();
  const [icon, text] = own ?? samples[lane.next++ % samples.length];
  const className = `${lane.way < 0 ? "back" : ""} ${own ? "own-clip" : ""}`;
  const open = makeClip(icon, text, className);
  const sealed = makeClip("lock-keyhole", Array.from({ length: 60 }, sign).join(""), className);
  openBelt.append(open);
  sealedBelt.append(sealed);
  const width = open.offsetWidth;
  sealed.style.width = `${width}px`;
  lane.clips.push({ open, sealed, width, x: x ?? -width });
}

// Positions count from the side a lane starts on.
function place(lane, room) {
  for (const { open, sealed, width, x } of lane.clips) {
    const left = lane.way > 0 ? x : room - x - width;
    open.style.transform = sealed.style.transform = `translateX(${left.toFixed(1)}px)`;
  }
}

function fillLane(lane, room) {
  let x = room - 40;
  while (x > 0) {
    enter(lane, 0);
    const clip = lane.clips.at(-1);
    clip.x = x - clip.width;
    x = clip.x - GAP;
  }
  place(lane, room);
}

let streamSeen = false;
let lastRide = 0;
function ride(now) {
  const room = openBelt.clientWidth;
  const step = Math.min(now - lastRide, 50) * 0.062;
  lastRide = now;
  for (const lane of lanes) {
    for (const clip of lane.clips) clip.x += step;
    if (lane.clips[0]?.x > room) {
      const { open, sealed } = lane.clips.shift();
      open.remove();
      sealed.remove();
    }
    if (!lane.clips.length || lane.clips.at(-1).x > GAP) enter(lane);
    place(lane, room);
  }
  if (streamSeen) requestAnimationFrame(ride);
}

document.fonts.ready.then(() => {
  for (const lane of lanes) fillLane(lane, openBelt.clientWidth);
  if (still) {
    byId("own").hidden = true;
    return;
  }
  new IntersectionObserver(([entry]) => {
    streamSeen = entry.isIntersecting;
    if (!streamSeen) return;
    lastRide = performance.now();
    requestAnimationFrame(ride);
  }).observe(stream);
});

byId("own").addEventListener("submit", (event) => {
  event.preventDefault();
  const input = event.target.querySelector("input");
  const text = input.value.trim();
  if (!text) return input.focus();
  lanes[0].own.push(["type", text]);
  input.value = "";
});
