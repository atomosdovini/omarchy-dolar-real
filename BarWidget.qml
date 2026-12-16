import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Currency Ticker: one exchange rate in the Omarchy bar, the one you follow.
//
//   omarchy bar set io.github.atomosdovini.dolar-real pairs "USD-EUR,USD-BRL,BTC-USD"
//   omarchy bar set io.github.atomosdovini.dolar-real main  "USD-BRL"
//
// Click (or scroll) to switch the main pair among your list; hover to see all
// of them. Pairs are user configuration (shell.json), not code.
BarWidget {
  id: root
  moduleName: "io.github.atomosdovini.dolar-real"

  readonly property string defaultPairs: "USD-EUR,USD-GBP,USD-JPY,USD-BRL,BTC-USD"
  readonly property int maxPairs: 8
  readonly property color upColor: "#6fbf73"

  // Accepts "USD-EUR,USD-BRL" or a JSON array. Anything that is not a plain
  // BASE-QUOTE code pair is ignored, so a typo can never reach the URL.
  function parsePairs(raw) {
    var items = Array.isArray(raw) ? raw : String(raw).split(/[\s,]+/)
    var out = []
    for (var i = 0; i < items.length && out.length < maxPairs; i++) {
      var pair = String(items[i]).trim().toUpperCase()
      if (/^[A-Z0-9]{2,6}-[A-Z0-9]{2,6}$/.test(pair) && out.indexOf(pair) < 0) out.push(pair)
    }
    return out.length > 0 ? out : defaultPairs.split(",")
  }

  readonly property var pairs: parsePairs(setting("pairs", defaultPairs))
  readonly property string pairKey: pairs.join(",")

  // The pair on the bar: your last pick, else the `main` setting, else the first.
  readonly property string mainSetting: String(setting("main", "")).toUpperCase()
  property string selected: ""
  readonly property string current: pairs.indexOf(selected) >= 0 ? selected
    : (pairs.indexOf(mainSetting) >= 0 ? mainSetting : pairs[0])

  // pair ("USD-BRL") -> { bid, pct, low, high, reference, date }
  property var quotes: ({})
  property bool failed: false
  property bool queued: false
  property var updated: null

  readonly property var quote: quotes[current] || null
  readonly property bool anyReference: {
    for (var p in quotes) if (quotes[p].reference) return true
    return false
  }
  readonly property bool hasQuotes: Object.keys(quotes).length > 0
  readonly property bool trending: quote && !quote.reference && isFinite(quote.pct) && quote.pct !== 0
  readonly property bool rising: trending && quote.pct > 0

  function fmt(value) {
    var v = Number(value)
    if (!isFinite(v)) return "—"
    if (v >= 1000) return v.toFixed(0).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
    if (v >= 100) return v.toFixed(2)
    if (v >= 1) return v.toFixed(3)
    return v.toFixed(4)
  }

  function name(pair) { return pair.replace("-", "/") }

  function step(delta) {
    var next = pairs[(pairs.indexOf(current) + delta + pairs.length) % pairs.length]
    selected = next
    persist.restart()
  }

  function details() {
    if (!hasQuotes) return failed ? "Can't reach the rate services" : "Loading rates…"
    var lines = []
    for (var i = 0; i < pairs.length; i++) {
      var q = quotes[pairs[i]]
      var mark = pairs[i] === current ? "▸ " : "   "
      if (!q) { lines.push(mark + name(pairs[i]) + "  not available"); continue }
      if (q.reference) {
        lines.push(mark + name(pairs[i]) + "  " + fmt(q.bid) + "  (ECB, " + q.date + ")")
      } else {
        var pct = Number(q.pct)
        lines.push(mark + name(pairs[i]) + "  " + fmt(q.bid) + "  " + (pct >= 0 ? "▲ +" : "▼ ") + pct.toFixed(2) + "%"
          + "   low " + fmt(q.low) + " · high " + fmt(q.high))
      }
    }
    if (anyReference) lines.push("\nLive rates unavailable, showing ECB daily rates")
    else if (updated) lines.push("\nQuoted " + Qt.formatDateTime(updated, "MMM d, HH:mm"))
    lines.push(failed ? "Last update failed, retrying" : "Click: next pair · Scroll: switch · Middle click: refresh")
    return lines.join("\n")
  }

  function refresh() {
    if (fetch.running || fallback.running) { queued = true; return }
    fetch.running = true
  }

  function finish() {
    if (queued) { queued = false; refresh() }
  }

  onPairKeyChanged: {
    quotes = ({})
    refresh()
  }

  // Remember the pick in shell.json (once, after you stop switching). The id is
  // a constant and the pair has passed parsePairs, so nothing user-typed is run.
  Timer {
    id: persist
    interval: 800
    onTriggered: {
      if (root.bar && root.selected !== "" && root.selected !== root.mainSetting)
        root.bar.run("omarchy bar set " + root.moduleName + " main " + root.selected)
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Replies are small JSON documents. The 16 KiB cap bounds what the shell
  // buffers even if a server streams an endless or oversized body: `head`
  // closes the pipe, which stops curl, and a truncated body fails to parse.
  readonly property string capped: "curl -fsS --max-time 10 --max-filesize 16384 \"$1\" | head -c 16384"

  // Live rates, one request for all pairs. Cached for a minute server side.
  Process {
    id: fetch
    command: ["sh", "-c", root.capped, "sh", "https://economia.awesomeapi.com.br/json/last/" + root.pairKey]
    stdout: StdioCollector {
      id: output
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var reply = null, found = {}, count = 0
      try { reply = JSON.parse(output.text) } catch (e) {}
      if (reply) {
        for (var i = 0; i < root.pairs.length; i++) {
          var row = reply[root.pairs[i].replace("-", "")]
          if (row && isFinite(Number(row.bid))) {
            found[root.pairs[i]] = { bid: Number(row.bid), pct: Number(row.pctChange),
                                     low: Number(row.low), high: Number(row.high),
                                     reference: false }
            count++
          }
        }
      }
      if (count > 0) {
        root.failed = false
        root.quotes = found
        root.updated = new Date()
        root.finish()
      } else if (!fallback.running) {
        fallback.running = true
      }
    }
  }

  // Backup when AwesomeAPI refuses (for example its request quota): the ECB
  // reference rates from Frankfurter, updated once per working day. One
  // request covers every fiat pair by crossing the USD-based rates.
  Process {
    id: fallback
    command: ["sh", "-c", root.capped, "sh", "https://api.frankfurter.dev/v1/latest?base=USD"]
    stdout: StdioCollector {
      id: fallbackOutput
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var found = {}, count = 0
      try {
        var reply = JSON.parse(fallbackOutput.text)
        var rates = reply.rates
        rates.USD = 1
        for (var i = 0; i < root.pairs.length; i++) {
          var ends = root.pairs[i].split("-")
          var a = Number(rates[ends[0]]), b = Number(rates[ends[1]])
          if (isFinite(a) && a > 0 && isFinite(b) && b > 0) {
            found[root.pairs[i]] = { bid: b / a, date: String(reply.date), reference: true }
            count++
          }
        }
      } catch (e) {}
      // On error, keep the last values and just dim them.
      root.failed = count === 0
      if (count > 0) {
        root.quotes = found
        root.updated = new Date()
      }
      root.finish()
    }
  }

  // Hourly while live rates work; every 15 minutes while showing ECB rates
  // (to get back to live); every 5 minutes after a failure.
  Timer {
    interval: root.failed || !root.hasQuotes ? 300000 : (root.anyReference ? 900000 : 3600000)
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Horizontal bar: the styled row below is the label. Vertical bar: just the number.
    labelVisible: root.vertical
    text: root.quote ? root.fmt(root.quote.bid) : "—"
    fixedWidth: root.vertical ? -1 : Math.ceil(ticker.implicitWidth + root.scaledMargin * 2)
    fontSize: root.vertical ? Style.font.caption : Style.font.body
    dimmed: root.failed
    tooltipText: root.details()
    onPressed: function(b) {
      if (b === Qt.MiddleButton || b === Qt.RightButton) root.refresh()
      else root.step(1)
    }
    onWheelMoved: function(delta) { root.step(delta < 0 ? 1 : -1) }
  }

  readonly property real scaledMargin: Style.spaceReal(button.horizontalMargin)

  Row {
    id: ticker
    visible: !root.vertical
    anchors.centerIn: parent
    spacing: Style.spaceReal(7)
    opacity: root.failed ? 0.45 : 1

    Text {
      text: root.name(root.current)
      color: root.bar ? root.bar.barForeground : Commons.Color.foreground
      opacity: 0.6
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.caption
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      text: root.quote ? root.fmt(root.quote.bid) : "—"
      color: root.bar ? root.bar.barForeground : Commons.Color.foreground
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      visible: root.trending
      text: (root.rising ? "▲" : "▼") + " " + Math.abs(root.quote ? root.quote.pct : 0).toFixed(2) + "%"
      color: root.rising ? root.upColor : Commons.Color.urgent
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.caption
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
    }
    Text {
      visible: root.quote && root.quote.reference
      text: "ECB"
      color: root.bar ? root.bar.barForeground : Commons.Color.foreground
      opacity: 0.6
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.caption
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
