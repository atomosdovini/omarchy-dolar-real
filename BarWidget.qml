import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.atomosdovini.dolar-real"

  property var quote: null
  property bool failed: false

  function money(value) {
    return "R$ " + Number(value).toFixed(2)
  }

  function refresh() {
    if (!fetch.running && !fallback.running) fetch.running = true
  }

  function details() {
    if (!quote) return failed ? "Can't reach AwesomeAPI" : "Loading rate…"
    if (quote.reference)
      return "US dollar: " + money(quote.bid) + " (daily reference rate)"
        + "\nECB rate of " + quote.date
        + "\nAwesomeAPI is unavailable, retrying"
    var pct = Number(quote.pctChange)
    return "US dollar: " + money(quote.bid) + " (" + (pct >= 0 ? "+" : "") + pct.toFixed(2) + "% today)"
      + "\nLow " + money(quote.low) + " · High " + money(quote.high)
      + "\nQuoted " + Qt.formatDateTime(new Date(Number(quote.timestamp) * 1000), "MMM d, HH:mm")
      + (failed ? "\nLast update failed, retrying" : "\nClick to refresh")
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Replies are tiny JSON documents. The 16 KiB cap bounds what the shell
  // buffers even if a server streams an endless or oversized body: `head`
  // closes the pipe, which stops curl, and a truncated body fails to parse.
  readonly property string capped: "curl -fsS --max-time 10 --max-filesize 16384 \"$1\" | head -c 16384"

  // Live rate. Cached for a minute server side and rate limited per IP.
  Process {
    id: fetch
    command: ["sh", "-c", root.capped, "sh", "https://economia.awesomeapi.com.br/json/last/USD-BRL"]
    stdout: StdioCollector {
      id: output
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var data = null
      try { data = JSON.parse(output.text).USDBRL } catch (e) {}
      if (data && isFinite(Number(data.bid))) {
        root.failed = false
        root.quote = data
      } else if (!fallback.running) {
        fallback.running = true
      }
    }
  }

  // Backup when AwesomeAPI refuses (for example its request quota): the
  // ECB reference rate from Frankfurter, which is updated once per working day.
  Process {
    id: fallback
    command: ["sh", "-c", root.capped, "sh", "https://api.frankfurter.dev/v1/latest?base=USD&symbols=BRL"]
    stdout: StdioCollector {
      id: fallbackOutput
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var rate = NaN, date = ""
      try {
        var reply = JSON.parse(fallbackOutput.text)
        rate = Number(reply.rates.BRL)
        date = String(reply.date)
      } catch (e) {}
      // On error, keep the last value and just dim it.
      root.failed = !(isFinite(rate) && rate > 0)
      if (!root.failed) root.quote = { bid: rate, date: date, reference: true }
    }
  }

  // Hourly while the live rate works; every 15 minutes while showing the
  // reference rate (to get back to live); every 5 minutes after a failure.
  // A click refreshes right away.
  Timer {
    interval: root.failed || !root.quote ? 300000 : (root.quote.reference ? 900000 : 3600000)
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // A vertical bar is narrow: show only the number.
    text: {
      var value = root.quote ? root.money(root.quote.bid) : "R$ —"
      return root.vertical ? value.slice(3) : "US$ " + value
    }
    fontSize: root.vertical ? Style.font.caption : Style.font.body
    dimmed: root.failed
    tooltipText: root.details()
    onPressed: function(b) { root.refresh() }
  }
}
