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
    return "R$ " + Number(value).toFixed(2).replace(".", ",")
  }

  function refresh() {
    if (!fetch.running) fetch.running = true
  }

  function details() {
    if (!quote) return failed ? "Sem conexão com a AwesomeAPI" : "Carregando cotação…"
    var pct = Number(quote.pctChange)
    return "Dólar: " + money(quote.bid) + " (" + (pct >= 0 ? "+" : "") + pct.toFixed(2).replace(".", ",") + "% hoje)"
      + "\nMín " + money(quote.low) + " · Máx " + money(quote.high)
      + "\nCotação de " + Qt.formatDateTime(new Date(Number(quote.timestamp) * 1000), "dd/MM HH:mm")
      + (failed ? "\nFalha na última atualização" : "")
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: fetch
    command: ["curl", "-fsS", "--max-time", "10", "https://economia.awesomeapi.com.br/json/last/USD-BRL"]
    stdout: StdioCollector {
      id: output
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var data = null
      if (exitCode === 0) {
        try { data = JSON.parse(output.text).USDBRL } catch (e) {}
      }
      // Em caso de erro mantém o último valor, só esmaecido.
      root.failed = !(data && isFinite(Number(data.bid)))
      if (!root.failed) root.quote = data
    }
  }

  Timer {
    interval: 60000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Barra vertical é estreita: mostra só o número.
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
