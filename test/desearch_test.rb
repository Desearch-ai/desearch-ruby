# frozen_string_literal: true

require "desearch"
require "minitest/autorun"
require "minitest/mock"
require "pp"
require "securerandom"

class DesearchTest < Minitest::Test
  FakeResponse = Struct.new(:code, :body)

  class FakeHTTP
    attr_accessor :use_ssl, :verify_mode, :open_timeout, :read_timeout, :write_timeout, :max_retries
    attr_reader :requests

    def initialize(response)
      @response = response
      @requests = []
    end

    def start
      yield self
    end

    def request(request)
      @requests << request
      raise @response if @response.is_a?(Exception)

      @response
    end
  end

  def setup
    @canary = SecureRandom.hex(24)
    @client = Desearch::Client.new(api_key: @canary)
  end

  def test_search_sends_documented_request_and_preserves_the_response
    payload = {
      "results" => [
        { "title" => "RubyGems Guides", "url" => "https://guides.rubygems.org/",
          "highlights" => ["A guide to publishing gems."] }
      ],
      "summary" => nil,
      "meta" => { "mode" => "fast" },
      "cost_usd" => 0.002, "usage_count" => 1, "service" => "search", "currency" => "USD"
    }

    with_http(FakeResponse.new("200", JSON.generate(payload))) do |http|
      actual = @client.search(
        "Gém package", mode: "fast", count: 15, start_date: "2026-01-01",
        end_date: "2026-09-17", highlights: false, page_text: true, summary: false,
        include_domains: ["guides.rubygems.org"], exclude_domains: ["example.com"]
      )

      assert_equal payload, actual
      assert_equal 1, http.requests.length
      request = http.requests.first
      assert_equal "POST", request.method
      assert_equal "/search", request.path
      assert request["Authorization"] == @canary, "Expected raw authorization"
      assert_equal "application/json", request["Content-Type"]
      assert_equal "application/json", request["Accept"]
      assert_equal({
        "query" => "Gém package", "mode" => "fast", "count" => 15,
        "start_date" => "2026-01-01", "end_date" => "2026-09-17",
        "highlights" => false, "page_text" => true, "summary" => false,
        "include_domains" => ["guides.rubygems.org"], "exclude_domains" => ["example.com"]
      }, JSON.parse(request.body))
      assert_equal true, http.use_ssl
      assert_equal OpenSSL::SSL::VERIFY_PEER, http.verify_mode
      assert_equal [5, 30, 10, 0], [http.open_timeout, http.read_timeout, http.write_timeout, http.max_retries]
    end
  end

  def test_unset_options_are_omitted_and_empty_result_lists_are_accepted
    with_http(FakeResponse.new("200", '{"results":[]}')) do |http|
      assert_empty @client.search("Ruby").fetch("results")
      assert_equal({ "query" => "Ruby" }, JSON.parse(http.requests.first.body))
    end
  end

  def test_missing_or_malformed_keys_fail_without_echoing_the_key
    ["", " ", nil, "#{@canary}\n", "#{@canary}🙂"].each do |key|
      error = assert_raises(ArgumentError) { Desearch::Client.new(api_key: key) }
      assert_redacted(error)
    end

    refute @client.inspect.include?(@canary), "Client inspection leaked the API key"
    refute PP.pp(@client, +"").include?(@canary), "Pretty-print leaked the API key"
  end

  def test_invalid_queries_fail_before_http
    Net::HTTP.stub(:new, ->(*) { flunk "Invalid arguments must be rejected before starting HTTP" }) do
      [nil, 2, "", "a" * 2001, "\xFF"].each do |query|
        assert_raises(ArgumentError) { @client.search(query) }
      end
      assert_raises(ArgumentError) { @client.search("Ruby", unsupported: true) }
    end
  end

  def test_http_failures_expose_only_the_status_and_make_one_request
    [302, 400, 401, 403, 422, 429, 500, 503].each do |status|
      with_http(FakeResponse.new(status.to_s, "Server echoed #{@canary}")) do |http|
        error = assert_raises(Desearch::HTTPError) { @client.search("Ruby") }
        assert_equal status, error.status
        assert_equal 1, http.requests.length
        assert_redacted(error)
      end
    end
  end

  def test_malformed_json_and_invalid_result_lists_are_redacted
    ["not JSON #{@canary}", "[]", '{"results":{}}', '{"results":[{"title":"Missing URL"}]}'].each do |body|
      with_http(FakeResponse.new("200", body)) do
        error = assert_raises(Desearch::ResponseError) { @client.search("Ruby") }
        assert_redacted(error)
      end
    end
  end

  def test_transport_failures_are_redacted
    [SocketError, Errno::ECONNREFUSED, Net::OpenTimeout, Net::ReadTimeout, EOFError,
     OpenSSL::SSL::SSLError, Net::HTTPBadResponse].each do |failure|
      with_http(failure.new(@canary)) do |http|
        error = assert_raises(Desearch::NetworkError) { @client.search("Ruby") }
        assert_equal 1, http.requests.length
        assert_redacted(error)
      end
    end
  end

  private

  def assert_redacted(error)
    assert_nil error.cause
    refute error.full_message(highlight: false).include?(@canary), "Exception leaked the API key"
  end

  def with_http(response)
    fake = FakeHTTP.new(response)
    constructor = lambda do |host, port, proxy|
      assert_equal "api.desearch.ai", host
      assert_equal 443, port
      assert_nil proxy
      fake
    end

    Net::HTTP.stub(:new, constructor) { yield fake }
  end
end
