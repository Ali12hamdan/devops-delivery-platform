// Display elapsed time from the server sample without refreshing or adding visits.
const dial = document.querySelector("time");
const start = performance.now();
const sample = Date.parse("1970-01-01T" + dial.textContent + "Z");
function tick() {
  const now = new Date(sample + performance.now() - start);
  dial.textContent = now.toISOString().slice(11, 19);
}
setInterval(tick, 1000);
