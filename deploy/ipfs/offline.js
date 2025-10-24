const options = {timeStyle: "medium", hourCycle: "h23"};
const moscow = new Intl.DateTimeFormat("en-GB", {...options, timeZone: "Europe/Moscow"});
const local = new Intl.DateTimeFormat("en-GB", options);

function render() {
  const now = new Date();
  document.querySelector("time").textContent = moscow.format(now);
  document.getElementById("local").textContent = "Local time · " + local.format(now);
}

render();
setInterval(render, 1000);
