// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//
// If you have dependencies that try to import CSS, esbuild will generate a separate `app.css` file.
// To load it, simply add a second `<link>` to your `root.html.heex` file.

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/wardrobe"
import topbar from "../vendor/topbar"

// Modal event handlers
window.addEventListener("phx:show-modal", (event) => {
  const dialog = event.target
  if (dialog instanceof HTMLDialogElement) {
    dialog.showModal()
  }
})

window.addEventListener("phx:hide-modal", (event) => {
  const dialog = event.target
  if (dialog instanceof HTMLDialogElement) {
    dialog.close()
  }
})

// Custom hooks
const Hooks = {
  PriceChart: {
    mounted() {
      this.renderChart()
    },
    updated() {
      this.renderChart()
    },
    renderChart() {
      const snapshots = JSON.parse(this.el.dataset.snapshots || "[]")
      if (snapshots.length === 0) {
        this.el.innerHTML = '<div class="flex items-center justify-center h-full text-base-content/50">No price history yet</div>'
        return
      }

      const container = this.el
      container.innerHTML = ""

      const canvas = document.createElement("canvas")
      container.appendChild(canvas)

      const labels = snapshots.map(s => {
        const date = new Date(s.date)
        return date.toLocaleDateString("en-US", { month: "short", day: "numeric" })
      })

      const prices = snapshots.map(s => s.price ? s.price / 100 : null)

      if (window.Chart) {
        new window.Chart(canvas, {
          type: "line",
          data: {
            labels: labels,
            datasets: [{
              label: "Price",
              data: prices,
              borderColor: "hsl(var(--p))",
              backgroundColor: "hsla(var(--p) / 0.1)",
              fill: true,
              tension: 0.3,
              pointRadius: 3,
              pointHoverRadius: 5,
            }]
          },
          options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
              legend: { display: false },
              tooltip: {
                callbacks: {
                  label: (ctx) => `$${ctx.raw?.toFixed(2) || "N/A"}`
                }
              }
            },
            scales: {
              y: {
                beginAtZero: false,
                ticks: {
                  callback: (value) => `$${value}`
                }
              }
            }
          }
        })
      } else {
        container.innerHTML = `
          <div class="p-4 text-sm">
            <div class="font-semibold mb-2">Price History</div>
            ${snapshots.slice(-5).map(s => `<div>${s.price_formatted} - ${new Date(s.date).toLocaleDateString()}</div>`).join("")}
          </div>
        `
      }
    }
  }
}

// Handle chart updates from LiveView
window.addEventListener("phx:update-chart", (event) => {
  const chartEl = document.getElementById("price-chart")
  if (chartEl && chartEl._lv_hook) {
    chartEl.dataset.snapshots = JSON.stringify(event.detail.snapshots)
    chartEl._lv_hook.renderChart()
  }
})

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks, ...Hooks},
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

// The lines below enable quality of life phoenix_live_reload
// development features:
//
//     1. stream server logs to the browser console
//     2. click on elements to jump to their definitions in your code editor
//
if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    // Enable server log streaming to client.
    // Disable with reloader.disableServerLogs()
    reloader.enableServerLogs()

    // Open configured PLUG_EDITOR at file:line of the clicked element's HEEx component
    //
    //   * click with "c" key pressed to open at caller location
    //   * click with "d" key pressed to open at function component definition location
    let keyDown
    window.addEventListener("keydown", e => keyDown = e.key)
    window.addEventListener("keyup", _e => keyDown = null)
    window.addEventListener("click", e => {
      if(keyDown === "c"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtCaller(e.target)
      } else if(keyDown === "d"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtDef(e.target)
      }
    }, true)

    window.liveReloader = reloader
  })
}

