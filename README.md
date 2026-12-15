# Currency Ticker

The exchange rate you keep checking, always in your Omarchy bar. Dollar, euro,
yen, pound, real, bitcoin and more: pick one pair and follow it at a glance.

![USD/BRL 5.766 up 0.49% next to the clock](preview.png)

- **One rate, front and center:** `USD/BRL 5.766 ▲ 0.49%`, green when it is up
  today, red when it is down.
- **Keep a short list** of pairs and switch the one on the bar with a click or
  the mouse wheel. Hover to see all of them with their day's low and high.
- Refreshed hourly (middle click to refresh now). No API key, no account, no AI.
- If the live service refuses a request (for example its quota), it falls back
  to the daily ECB reference rates, marked `ECB`, so the bar is never empty.

## Install

```bash
omarchy plugin add https://github.com/atomosdovini/omarchy-dolar-real.git --enable
```

Place it right after the clock:

```bash
omarchy bar move io.github.atomosdovini.dolar-real --after omarchy.clock
```

## Choose your currency

Pairs are `BASE-QUOTE` currency codes: `USD-BRL` is how many reais one dollar
costs. Set your list (up to 8) and the one to show first:

```bash
omarchy bar set io.github.atomosdovini.dolar-real pairs "USD-BRL,EUR-USD,BTC-USD"
omarchy bar set io.github.atomosdovini.dolar-real main "USD-BRL"
```

Without any setting it shows `USD/EUR` and lets you switch to `USD/GBP`,
`USD/JPY`, `USD/BRL` and `BTC/USD`. Your pick is remembered. The settings live in
`~/.config/omarchy/shell.json` and apply within a few seconds, no restart.

| Mouse | Action |
|---|---|
| Click | next pair |
| Scroll | previous / next pair |
| Middle or right click | refresh now |

| Live rates (AwesomeAPI) | Fallback (ECB reference) |
|---|---|
| Any pair [AwesomeAPI](https://docs.awesomeapi.com.br/api-de-moedas) lists, including crypto such as `BTC-USD` | Fiat pairs among the ~30 currencies the ECB publishes (`EUR`, `USD`, `GBP`, `JPY`, `BRL`, `CAD`, `INR`, ...), crossed through USD |

A pair a source does not know is shown as `—`.

## Update

```bash
omarchy plugin update io.github.atomosdovini.dolar-real
```

## Remove

```bash
omarchy plugin remove io.github.atomosdovini.dolar-real
```

## Dependencies and network

- Requires Omarchy 4 (omarchy-shell) and `curl`.
- Makes one HTTPS request per hour (per monitor), plus one per refresh, to
  `https://economia.awesomeapi.com.br/json/last/<your pairs>` (one request covers
  all your pairs). Data by
  [AwesomeAPI](https://docs.awesomeapi.com.br/api-de-moedas), a third-party
  service not affiliated with this plugin.
- Only if that request fails, it also asks
  `https://api.frankfurter.dev/v1/latest?base=USD`
  ([Frankfurter](https://frankfurter.dev), European Central Bank reference rates).
- Choosing a pair runs `omarchy bar set` to remember it in your own
  `shell.json`. Pair codes are checked (letters and digits only) before they reach
  a URL or a command, and replies are read through a 16 KiB cap.
- Values are informational only, not financial advice.

## License

[MIT](LICENSE)
