# whatwg-url

An independent implementation of WHATWG URL. Not affiliated with, endorsed by or certified by the WHATWG.

Use this package when you need to parse, resolve and serialize URLs following the WHATWG URL Standard's parser, or to encode and decode application/x-www-form-urlencoded text.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

Besides its own tests, this package is covered by the public test data of web-platform-tests.

## Install

- `.package(url: "https://github.com/rule-codes/whatwg-url", branch: "main")`
- `.product(name: "WHATWG URL", package: "whatwg-url")`
- `.product(name: "WHATWG URL Form Encoding", package: "whatwg-url")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `WHATWG URL` (library)
- `WHATWG URL Form Encoding` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### WHATWG_URL

- `WHATWG.URL` (struct)
- `WHATWG.URL.Domain` (struct)
- `WHATWG.URL.Domain.Error` (enum)
- `WHATWG.URL.Error` (enum)
- `WHATWG.URL.Host` (enum)
- `WHATWG.URL.Host.Context` (struct)
- `WHATWG.URL.Host.Context.Kind` (enum)
- `WHATWG.URL.Host.Error` (enum)
- `WHATWG.URL.Href` (struct)
- `WHATWG.URL.ParsingContext` (struct)
- `WHATWG.URL.Path` (enum)
- `WHATWG.URL.Path.Context` (struct)
- `WHATWG.URL.Path.Context.Kind` (enum)
- `WHATWG.URL.Path.Error` (enum)
- `WHATWG.URL.Reference` (struct)
- `WHATWG.URL.Scheme` (struct)
- `WHATWG.URL.Scheme.Error` (enum)
- `WHATWG.URL.Search` (enum)
- `WHATWG.URL.Search.Params` (struct)

### WHATWG_URL_Form_Encoding

- `WHATWG.Form_URL_Encoded` (enum)
- `WHATWG.Form_URL_Encoded.EncodedString` (struct)
- `WHATWG.Form_URL_Encoded.Pairs` (struct)
- `WHATWG.Form_URL_Encoded.PercentEncoding` (enum)
- `WHATWG.Form_URL_Encoded.PercentEncoding.Error` (enum)
- `WHATWG.Form_URL_Encoded.SpaceEncoding` (enum)

## Notice

The notices of third-party material are in [NOTICE.md](NOTICE.md).
