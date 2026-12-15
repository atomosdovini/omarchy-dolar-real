# USD to BRL

US dollar to Brazilian real (USD-BRL) rate in the Omarchy bar.

![The USD to BRL rate next to the clock](preview.png)

- Updates every hour; click it to refresh right away
- Hover for the day's change, low, high and quote time
- If AwesomeAPI refuses a request (for example its quota), shows the daily ECB reference rate instead and tries the live rate again every 15 minutes
- If both fail it keeps the last value, dimmed, and retries every 5 minutes
- No API key, no account, nothing to configure, no AI

## Install

```bash
omarchy plugin add https://github.com/atomosdovini/omarchy-dolar-real.git --enable
```

To place it right after the clock:

```bash
omarchy bar move io.github.atomosdovini.dolar-real --after omarchy.clock
```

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
- Makes one HTTPS request per hour (per monitor), plus one per click, to
  `https://economia.awesomeapi.com.br/json/last/USD-BRL`.
  Data by [AwesomeAPI](https://docs.awesomeapi.com.br/api-de-moedas), a third-party
  service not affiliated with this plugin.
- Only if that request fails, it also asks
  `https://api.frankfurter.dev/v1/latest?base=USD&symbols=BRL`
  ([Frankfurter](https://frankfurter.dev), European Central Bank reference rates).
- Replies are read through a 16 KiB cap. Values are informational only.

## License

[MIT](LICENSE)
