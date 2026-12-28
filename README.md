# Desearch Ruby SDK

Ruby client for the [Desearch Search API](https://www.desearch.ai/docs/guide/apis/search-api?utm_source=github&utm_medium=referral&utm_campaign=2026-12-desearch-ruby). The gem requires Ruby 3.4 or later.

## Build and install

Run from the repository root.

```sh
gem build desearch.gemspec
gem install --local --no-document ./desearch-0.1.0.gem
ruby -rdesearch -e 'puts Desearch::VERSION'
```

## Search

Set `DESEARCH_API_KEY` in your environment using your [Desearch API key](https://www.desearch.ai/docs/guide/introduction/api-keys?utm_source=github&utm_medium=referral&utm_campaign=2026-12-desearch-ruby). Keep the key on your server. Search requests are billed according to [Desearch pricing](https://www.desearch.ai/pricing?utm_source=github&utm_medium=referral&utm_campaign=2026-12-desearch-ruby).

```sh
ruby -rdesearch <<'RUBY'
client = Desearch::Client.new
response = client.search(
  "RubyGems guide to building a Ruby gem",
  count: 10,
  include_domains: ["guides.rubygems.org"]
)
response.fetch("results").each do |result|
  puts result.fetch("title"), result.fetch("url")
end
RUBY
```

`search` returns the response as a hash with string keys, including `results` and the billing fields. See the [endpoint reference](https://www.desearch.ai/docs/api-reference/post-search?utm_source=github&utm_medium=referral&utm_campaign=2026-12-desearch-ruby) for all search options and response fields.

`Desearch::HTTPError#status` reports the HTTP status when the API rejects a request. The client raises `Desearch::NetworkError` for transport failures and `Desearch::ResponseError` for unreadable or invalid search results.

## Tests

```sh
ruby -Ilib test/desearch_test.rb
```

## Support

Use [Desearch support](https://www.desearch.ai/contact?utm_source=github&utm_medium=referral&utm_campaign=2026-12-desearch-ruby) to report a problem. Include the gem and Ruby versions and the HTTP status if available.

## License

MIT. See [LICENSE](LICENSE).
