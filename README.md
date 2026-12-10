# USD to BRL

US dollar to Brazilian real (USD-BRL) rate in the Omarchy bar.

![The USD to BRL rate next to the clock](preview.png)

- Updates every 60 seconds; click to refresh now
- Hover for the day's change, low, high and quote time
- Keeps the last value, dimmed, if a request fails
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
- Makes one HTTPS request per minute (per monitor) to
  `https://economia.awesomeapi.com.br/json/last/USD-BRL`.
  Data by [AwesomeAPI](https://docs.awesomeapi.com.br/api-de-moedas), a third-party
  service not affiliated with this plugin. Values are informational only.

## License

[MIT](LICENSE)
